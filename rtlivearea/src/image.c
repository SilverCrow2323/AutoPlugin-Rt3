// An app's icon (icon0.png), read, made smaller and cut to a shape, as an 8-bit PNG for the home screen
// or a GIM for Settings. One worker thread uses it, in a block of memory taken only when it is needed.
#include "rla.h"

typedef struct In { const uint8_t *p, *end; uint32_t bits; int have; bool bad; bool (*more)(struct In *); } In;
typedef struct { uint16_t count[16], sym[288]; } Tree;

static uint32_t be32(const uint8_t *p) { return (uint32_t)p[0] << 24 | (uint32_t)p[1] << 16 | (uint32_t)p[2] << 8 | p[3]; }
static int bits(In *in, int n) {
	while (in->have < n) {
		if (in->p >= in->end && !(in->more && in->more(in))) { in->bad = true; return 0; }
		in->bits |= (uint32_t)*in->p++ << in->have;
		in->have += 8;
	}
	int v = (int)(in->bits & ((1u << n) - 1));
	in->bits >>= n;
	in->have -= n;
	return v;
}
static void tree(Tree *t, const uint8_t *len, int n) {
	uint16_t at[16];
	for (int i = 0; i < 16; i++) t->count[i] = 0;
	for (int i = 0; i < n; i++) t->count[len[i]]++;
	t->count[0] = 0;
	at[0] = at[1] = 0;
	for (int i = 1; i < 15; i++) at[i + 1] = (uint16_t)(at[i] + t->count[i]);
	for (int i = 0; i < n; i++) if (len[i]) t->sym[at[len[i]]++] = (uint16_t)i;
}
static int symbol(In *in, const Tree *t) {
	int code = 0, first = 0, index = 0;
	for (int len = 1; len < 16; len++) {
		code |= bits(in, 1);
		int count = t->count[len];
		if (code - count < first) return t->sym[index + code - first];
		index += count;
		first = (first + count) << 1;
		code <<= 1;
		if (in->bad) return -1;
	}
	in->bad = true;
	return -1;
}
// What comes out goes to give(), one byte at a time; what is copied is looked up in the last 32 KB of it, kept by its owner
static uint8_t *back_window;
static uint32_t back_mask, back_out;
static const uint16_t LEN[29] = {3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31, 35, 43, 51, 59, 67, 83, 99, 115, 131, 163, 195, 227, 258};
static const uint8_t LEN_MORE[29] = {0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 0};
static const uint16_t FAR[30] = {1, 2, 3, 4, 5, 7, 9, 13, 17, 25, 33, 49, 65, 97, 129, 193, 257, 385, 513, 769, 1025, 1537, 2049, 3073, 4097, 6145, 8193, 12289, 16385, 24577};
static const uint8_t ORDER[19] = {16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15};
static bool unpack(In *in, bool (*give)(uint8_t)) {
	static Tree codes, fars;
	int last;
	do {
		last = bits(in, 1);
		int kind = bits(in, 2);
		uint8_t len[320];
		if (kind == 0) {
			bits(in, in->have & 7);
			int count = bits(in, 16);
			bits(in, 16);
			while (count-- && !in->bad) if (!give((uint8_t)bits(in, 8))) return false;
			continue;
		}
		if (kind == 3) return false;
		if (kind == 1) {
			for (int i = 0; i < 288; i++) len[i] = i < 144 ? 8 : i < 256 ? 9 : i < 280 ? 7 : 8;
			tree(&codes, len, 288);
			for (int i = 0; i < 30; i++) len[i] = 5;
			tree(&fars, len, 30);
		} else {
			int nl = bits(in, 5) + 257, nd = bits(in, 5) + 1, nc = bits(in, 4) + 4, i = 0;
			if (nl > 286 || nd > 30) return false;
			for (; i < 19; i++) len[ORDER[i]] = i < nc ? (uint8_t)bits(in, 3) : 0;
			tree(&codes, len, 19);
			for (i = 0; i < nl + nd;) {
				int s = symbol(in, &codes), again, value = 0;
				if (s < 0) return false;
				if (s < 16) { len[i++] = (uint8_t)s; continue; }
				if (s == 16) { if (!i) return false; value = len[i - 1]; again = 3 + bits(in, 2); }
				else again = s == 17 ? 3 + bits(in, 3) : 11 + bits(in, 7);
				if (i + again > nl + nd) return false;
				while (again--) len[i++] = (uint8_t)value;
			}
			tree(&codes, len, nl);
			tree(&fars, len + nl, nd);
		}
		for (;;) {
			int s = symbol(in, &codes);
			if (s < 0 || in->bad) return false;
			if (s == 256) break;
			if (s < 256) { if (!give((uint8_t)s)) return false; continue; }
			if ((s -= 257) >= 29) return false;
			int count = LEN[s] + bits(in, LEN_MORE[s]), d = symbol(in, &fars);
			if (d < 0 || d >= 30) return false;
			uint32_t far = FAR[d] + (uint32_t)bits(in, d < 4 ? 0 : d / 2 - 1);
			if (in->bad || far > back_out) return false;
			for (; count; count--) if (!give(back_window[(back_out - far) & back_mask])) return false;
		}
	} while (!last && !in->bad);
	return !in->bad;
}
static int back_most;
static bool give_all(uint8_t v) { if ((int)back_out >= back_most) return false; back_window[back_out++] = v; return true; }
static int inflate(const uint8_t *src, int size, uint8_t *out, int most) {
	In in = {src, src + size, 0, 0, false, 0};
	back_window = out; back_mask = 0xFFFFFFFFu; back_out = 0; back_most = most;
	return unpack(&in, give_all) ? (int)back_out : -1;
}

typedef struct { int w, h, type, depth, row; const uint8_t *px; uint8_t pal[256][4]; } Picture;

static bool open_png(uint8_t *work, int size, Picture *p) {
	static const uint8_t SIGN[8] = {0x89, 'P', 'N', 'G', 13, 10, 26, 10};
	for (int i = 0; i < 8; i++) if (size < 57 || work[i] != SIGN[i]) return false;
	p->w = (int)be32(work + 16); p->h = (int)be32(work + 20); p->depth = work[24]; p->type = work[25];
	int parts = p->type == 6 ? 4 : p->type == 2 ? 3 : p->type == 4 ? 2 : p->type == 3 || p->type == 0 ? 1 : 0;
	if (p->w < 8 || p->h < 8 || p->w > ICON_SIDE || p->h > ICON_SIDE || !parts || work[28] || p->depth > 8 || (p->depth != 8 && p->type != 3 && p->type != 0)) return false;
	for (int i = 0; i < 256; i++) { p->pal[i][0] = p->pal[i][1] = p->pal[i][2] = 0; p->pal[i][3] = 255; }
	int data = 0, at = 8; // the pieces of the picture, one after the other at the start of work
	while (at + 12 <= size) {
		uint32_t len = be32(work + at), kind = be32(work + at + 4);
		const uint8_t *d = work + at + 8;
		if (len > (uint32_t)(size - at - 12)) return false;
		if (kind == 0x504C5445) for (uint32_t i = 0; i < len / 3 && i < 256; i++) for (int k = 0; k < 3; k++) p->pal[i][k] = d[i * 3 + k];
		if (kind == 0x74524E53 && p->type == 3) for (uint32_t i = 0; i < len && i < 256; i++) p->pal[i][3] = d[i];
		at += 12 + (int)len;
		if (kind == 0x49444154) for (uint32_t i = 0; i < len; i++) work[data++] = d[i];
		if (kind == 0x49454E44) break;
	}
	uint8_t *raw = work + 96 * 1024;
	p->row = (p->w * parts * p->depth + 7) / 8;
	int step = parts * p->depth / 8, want = (p->row + 1) * p->h;
	if (!step) step = 1;
	if (data < 7 || inflate(work + 2, data - 2, raw, want) != want) return false;
	for (int y = 0; y < p->h; y++) {
		uint8_t *r = raw + y * (p->row + 1), *line = r + 1, *up = y ? line - p->row - 1 : 0;
		for (int x = 0; x < p->row; x++) {
			int a = x >= step ? line[x - step] : 0, b = up ? up[x] : 0, c = up && x >= step ? up[x - step] : 0, add = 0;
			if (*r == 1) add = a;
			else if (*r == 2) add = b;
			else if (*r == 3) add = (a + b) / 2;
			else if (*r == 4) {
				int q = a + b - c, pa = q > a ? q - a : a - q, pb = q > b ? q - b : b - q, pc = q > c ? q - c : c - q;
				add = pa <= pb && pa <= pc ? a : pb <= pc ? b : c;
			} else if (*r) return false;
			line[x] = (uint8_t)(line[x] + add);
		}
	}
	p->px = raw;
	return true;
}
static void pixel(const Picture *p, int x, int y, int *c) {
	const uint8_t *line = p->px + y * (p->row + 1) + 1;
	if (p->type == 3) {
		int i = p->depth == 8 ? line[x] : line[x * p->depth / 8] >> (8 - p->depth - x * p->depth % 8) & ((1 << p->depth) - 1);
		for (int k = 0; k < 4; k++) c[k] = p->pal[i][k];
	} else if (p->type == 0 || p->type == 4) { // greys
		int i = p->type == 4 ? line[x * 2] : p->depth == 8 ? line[x] : (line[x * p->depth / 8] >> (8 - p->depth - x * p->depth % 8) & ((1 << p->depth) - 1)) * 255 / ((1 << p->depth) - 1);
		c[0] = c[1] = c[2] = i;
		c[3] = p->type == 4 ? line[x * 2 + 1] : 255;
	} else {
		int n = p->type == 6 ? 4 : 3;
		for (int k = 0; k < 4; k++) c[k] = k < n ? line[x * n + k] : 255;
	}
}

// How much of a point is inside: x, y from -1 to 1, soft: the width of the edge
static float inside(int shape, float x, float y, float soft) {
	float ax = x < 0 ? -x : x, ay = y < 0 ? -y : y, d = 1;
	if (shape == SHAPE_CIRCLE || (shape == SHAPE_ROUND && ax > 0.66f && ay > 0.66f)) {
		float r = shape == SHAPE_CIRCLE ? 1.0f : 0.34f, dx = ax - (1 - r), dy = ay - (1 - r), q = dx * dx + dy * dy;
		d = (r * r - q) / (2 * r); // near the edge, the distance from it
	} else if (shape == SHAPE_HEX) { // a point above and one below
		float side = 0.9f - ax, slope = (1.0f - ay - ax * 0.5556f) * 0.874f;
		d = side < slope ? side : slope;
	} else if (shape == SHAPE_CUT) { // two corners out of four
		float q = x * y > 0 ? 2 : (1.40f - ax - ay) * 0.707f;
		if (q < d) d = q;
	}
	d = d / soft + 0.5f;
	return d < 0 ? 0 : d > 1 ? 1 : d;
}

// side x side points of 8 bits, and their 256 colours: the last eight are the soft edge and nothing
#define COLOURS 248
static void cut(const Picture *p, int side, int shape, uint8_t *out, uint8_t pal[256][4]) {
	int used = 0;
	static uint8_t last[4];
	int last_index = -1;
	for (int i = 0; i < 256; i++) for (int k = 0; k < 4; k++) pal[i][k] = k == 3 ? 255 : 0;
	for (int i = COLOURS; i < 256; i++) { pal[i][0] = 24; pal[i][1] = 26; pal[i][2] = 32; pal[i][3] = (uint8_t)((255 - i) * 32); }
	unsigned rim[4] = {0, 0, 0, 0}; // the colour of the soft edge: what is there, on the whole
	for (int y = 0; y < side; y++) for (int x = 0; x < side; x++) {
		int c[4], sum[4] = {0, 0, 0, 0}, n = 0;
		int x0 = x * p->w / side, x1 = ((x + 1) * p->w - 1) / side, y0 = y * p->h / side, y1 = ((y + 1) * p->h - 1) / side;
		for (int sy = y0; sy <= y1; sy++) for (int sx = x0; sx <= x1; sx++, n++) {
			pixel(p, sx, sy, c);
			static const int UNDER[3] = {28, 30, 36}; // icons that aren't square lie on a dark tile
			for (int k = 0; k < 3; k++) sum[k] += (c[k] * c[3] + UNDER[k] * (255 - c[3])) / 255;
		}
		float in = inside(shape, ((float)x + 0.5f) * 2 / (float)side - 1, ((float)y + 0.5f) * 2 / (float)side - 1, 2.0f / (float)side);
		uint8_t *o = out + y * side + x;
		if (in > 0 && in < 0.95f) { for (int k = 0; k < 3; k++) rim[k] += (unsigned)(sum[k] / n); rim[3]++; }
		if (in < 0.95f) { *o = (uint8_t)(255 - (int)(in * 7.99f)); continue; }
		uint8_t q[4];
		for (int k = 0; k < 3; k++) q[k] = (uint8_t)(sum[k] / n);
		if (last_index >= 0 && q[0] == last[0] && q[1] == last[1] && q[2] == last[2]) { *o = (uint8_t)last_index; continue; }
		// The nearest colour so far, or a new one while there is room: closer and closer ones have to do as it fills up
		int best = 0, least = 1 << 30;
		for (int i = 0; i < used; i++) {
			int dr = q[0] - pal[i][0], dg = q[1] - pal[i][1], db = q[2] - pal[i][2], d = 3 * dr * dr + 6 * dg * dg + db * db;
			if (d < least) { least = d; best = i; if (d < 20) break; }
		}
		int allowed = used < 96 ? 60 : used < 160 ? 240 : used < 210 ? 900 : 2400;
		if (least > allowed && used < COLOURS) {
			best = used++;
			for (int k = 0; k < 3; k++) pal[best][k] = q[k];
		}
		for (int k = 0; k < 3; k++) last[k] = q[k];
		last_index = best;
		*o = (uint8_t)best;
	}
	if (rim[3]) for (int i = COLOURS; i < 256; i++) for (int k = 0; k < 3; k++) pal[i][k] = (uint8_t)(rim[k] / rim[3]);
}

static uint8_t *put32(uint8_t *o, uint32_t v) { o[0] = (uint8_t)(v >> 24); o[1] = (uint8_t)(v >> 16); o[2] = (uint8_t)(v >> 8); o[3] = (uint8_t)v; return o + 4; }
static uint8_t *piece(uint8_t *start, uint32_t len) { // its body is there: size before it, sum after it
	put32(start, len);
	static const uint32_t table[16] = {0, 0x1DB71064, 0x3B6E20C8, 0x26D930AC, 0x76DC4190, 0x6B6B51F4, 0x4DB26158, 0x5005713C, 0xEDB88320, 0xF00F9344, 0xD6D6A3E8, 0xCB61B38C,
		0x9B64C2B0, 0x86D3D2D4, 0xA00AE278, 0xBDBDF21C}; // four bits at a time: 80 KB in a frame would be felt otherwise
	uint32_t c = 0xFFFFFFFFu;
	for (uint32_t i = 0; i < len + 4; i++) {
		c ^= start[4 + i];
		c = c >> 4 ^ table[c & 15];
		c = c >> 4 ^ table[c & 15];
	}
	return put32(start + 8 + len, ~c);
}
static uint8_t *kind(uint8_t *o, const char *name) { for (int i = 0; i < 4; i++) o[4 + i] = (uint8_t)name[i]; return o + 8; }

static int write_png(const uint8_t *px, int w, int h, uint8_t pal[256][4], uint8_t *png) {
	static const uint8_t SIGN[8] = {0x89, 'P', 'N', 'G', 13, 10, 26, 10};
	uint8_t *o = png;
	for (int i = 0; i < 8; i++) *o++ = SIGN[i];
	uint8_t *b = kind(o, "IHDR");
	b = put32(put32(b, (uint32_t)w), (uint32_t)h);
	*b++ = 8; *b++ = 3; *b++ = 0; *b++ = 0; *b++ = 0;
	o = piece(o, 13);
	b = kind(o, "PLTE");
	for (int i = 0; i < 256; i++) for (int k = 0; k < 3; k++) *b++ = pal[i][k];
	o = piece(o, 768);
	b = kind(o, "tRNS");
	for (int i = 0; i < 256; i++) *b++ = pal[i][3];
	o = piece(o, 256);
	b = kind(o, "IDAT");
	uint8_t *start = b;
	uint32_t raw = (uint32_t)((w + 1) * h), s1 = 1, s2 = 0;
	*b++ = 0x78; *b++ = 0x01; *b++ = 1; // one piece, as it is
	*b++ = (uint8_t)raw; *b++ = (uint8_t)(raw >> 8); *b++ = (uint8_t)~raw; *b++ = (uint8_t)(~raw >> 8);
	for (int y = 0; y < h; y++) for (int x = -1; x < w; x++) {
		*b = x < 0 ? 0 : px[y * w + x];
		s1 = (s1 + *b++) % 65521;
		s2 = (s2 + s1) % 65521;
	}
	b = put32(b, s2 << 16 | s1);
	o = piece(o, (uint32_t)(b - start));
	kind(o, "IEND");
	o = piece(o, 0);
	return (int)(o - png);
}
int image_plain(const uint8_t *px, int w, int h, uint8_t *png) {
	static const uint8_t SIGN[8] = {0x89, 'P', 'N', 'G', 13, 10, 26, 10};
	uint32_t left = (uint32_t)((w * 4 + 1) * h), room = 0, s1 = 1, s2 = 0;
	uint8_t *o = png;
	for (int i = 0; i < 8; i++) *o++ = SIGN[i];
	uint8_t *b = put32(put32(kind(o, "IHDR"), (uint32_t)w), (uint32_t)h);
	*b++ = 8; *b++ = 6; *b++ = 0; *b++ = 0; *b++ = 0;
	o = piece(o, 13);
	b = kind(o, "IDAT");
	uint8_t *start = b;
	*b++ = 0x78; *b++ = 0x01;
	for (int y = 0; y < h; y++) for (int x = -1; x < w * 4; x++) {
		if (!room) { // pieces of 65535 at most, as they are
			room = left > 65535 ? 65535 : left;
			left -= room;
			*b++ = !left; *b++ = (uint8_t)room; *b++ = (uint8_t)(room >> 8); *b++ = (uint8_t)~room; *b++ = (uint8_t)(~room >> 8);
		}
		room--;
		*b = x < 0 ? 0 : *px++;
		if ((s1 += *b++) >= 65521) s1 -= 65521;
		if ((s2 += s1) >= 65521) s2 -= 65521;
	}
	b = put32(b, s2 << 16 | s1);
	o = piece(o, (uint32_t)(b - start));
	kind(o, "IEND");
	return (int)(piece(o, 0) - png);
}
int image_tile(uint8_t *work, int file, int shape, uint8_t *png) {
	static uint8_t pal[256][4];
	Picture p;
	if (!open_png(work, file, &p)) return 0;
	int side = shape == SHAPE_SQUARE ? TILE_SIDE : ROUND_SIDE;
	cut(&p, side, shape, work, pal); // the file isn't needed any more
	return write_png(work, side, side, pal, png);
}
int image_panel(int w, int h, float r, const uint8_t colour[4], uint8_t *png) {
	static uint8_t pal[256][4], px[TILE_SIDE * TILE_SIDE];
	if (w * h > TILE_SIDE * TILE_SIDE) return 0;
	for (int i = 0; i < 256; i++) for (int k = 0; k < 4; k++) pal[i][k] = k < 3 ? colour[k] : (uint8_t)(i > 15 ? 0 : colour[3] * i / 15);
	for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) {
		float dx = (float)x + 0.5f - (float)w / 2, dy = (float)y + 0.5f - (float)h / 2;
		dx = (dx < 0 ? -dx : dx) - ((float)w / 2 - r); dy = (dy < 0 ? -dy : dy) - ((float)h / 2 - r);
		float in = 1;
		if (dx > 0 && dy > 0) in = (r * r - dx * dx - dy * dy) / (2 * r) + 0.5f;
		px[y * w + x] = (uint8_t)(in <= 0 ? 0 : in >= 1 ? 15 : (int)(in * 15));
	}
	return write_png(px, w, h, pal, png);
}

int image_light(uint8_t *png) { // a soft round light
	static uint8_t pal[256][4], px[48 * 48];
	for (int i = 0; i < 256; i++) { pal[i][0] = pal[i][1] = pal[i][2] = 255; pal[i][3] = (uint8_t)i; }
	for (int y = 0; y < 48; y++) for (int x = 0; x < 48; x++) {
		float dx = ((float)x - 23.5f) / 24, dy = ((float)y - 23.5f) / 24, d = 1 - dx * dx - dy * dy;
		px[y * 48 + x] = (uint8_t)(d <= 0 ? 0 : d * d * 255);
	}
	return write_png(px, 48, 48, pal, png);
}
int image_glyph(int glyph, const uint8_t c[3], uint8_t *png) {
	static uint8_t pal[256][4], px[32 * 32];
	for (int i = 0; i < 256; i++) for (int k = 0; k < 4; k++) pal[i][k] = k < 3 ? c[k] : (uint8_t)(i > 15 ? 0 : 17 * i);
	for (int i = 0; i < 32 * 32; i++) px[i] = i & 1 ? GLYPHS[glyph][i / 2] & 15 : GLYPHS[glyph][i / 2] >> 4;
	return write_png(px, 32, 32, pal, png);
}

// The kind of picture Settings has its icons in, as Tweaks Reborn (badmanwazzy37, MIT) found out
static void gim_head(uint8_t *gim) {
	static const struct { uint16_t at; uint32_t v; } HEAD[] = {{0, 0x2E47494D}, {4, 0x312E3030}, {8, 0x505350}, {0x10, 2}, {0x14, 0x1DC0}, {0x18, 0x10}, {0x1C, 0x10},
		{0x20, 3}, {0x24, 0x1DB0}, {0x28, 0x10}, {0x2C, 0x10}, {0x30, 4}, {0x34, 0x1950}, {0x38, 0x1950}, {0x3C, 0x10}, {0x40, 0x30}, {0x44, 5}, {0x48, 0x500050},
		{0x4C, 0x100008}, {0x50, 0x20001}, {0x58, 0x30}, {0x5C, 0x40}, {0x60, 0x1940}, {0x68, 0x10001}, {0x6C, 0x10003}, {0x70, 0x40},
		{0x1980, 5}, {0x1984, 0x450}, {0x1988, 0x450}, {0x198C, 0x10}, {0x1990, 0x30}, {0x1994, 3}, {0x1998, 0x10100}, {0x199C, 0x100020}, {0x19A0, 0x20001},
		{0x19A8, 0x30}, {0x19AC, 0x40}, {0x19B0, 0x440}, {0x19B8, 0x10002}, {0x19BC, 0x10003}, {0x19C0, 0x40}};
	for (int i = 0; i < GIM_FILE; i++) gim[i] = 0;
	for (unsigned i = 0; i < sizeof HEAD / sizeof *HEAD; i++) for (int k = 0; k < 4; k++) gim[HEAD[i].at + k] = (uint8_t)(HEAD[i].v >> k * 8);
}
int image_gim(uint8_t *work, int file, uint8_t *gim) {
	Picture p;
	if (!open_png(work, file, &p)) return 0;
	gim_head(gim);
	cut(&p, GIM_SIDE, SHAPE_ROUND, gim + 0x80, (uint8_t (*)[4])(gim + 0x19D0));
	return GIM_FILE;
}
int image_symbol(int glyph, uint8_t r, uint8_t g, uint8_t b, uint8_t *gim) { // white on a tile of that colour
	uint8_t (*pal)[4] = (uint8_t (*)[4])(gim + 0x19D0), base[3] = {r, g, b};
	gim_head(gim);
	for (int i = 0; i < 256; i++) for (int k = 0; k < 4; k++) { // 0 to 63: more and more white; 64 to 79: the soft edge
		int w = i < 64 ? i * 255 / 63 : 0;
		pal[i][k] = (uint8_t)(k < 3 ? (base[k] * (255 - w) + 255 * w) / 255 : i < 64 ? 255 : i < 80 ? (i - 64) * 17 : 0);
	}
	for (int y = 0; y < GIM_SIDE; y++) for (int x = 0; x < GIM_SIDE; x++) {
		float in = inside(SHAPE_ROUND, ((float)x + 0.5f) * 2 / GIM_SIDE - 1, ((float)y + 0.5f) * 2 / GIM_SIDE - 1, 2.0f / GIM_SIDE);
		float gx = ((float)x + 0.5f - GIM_SIDE / 2) / 1.75f + 15.5f, gy = ((float)y + 0.5f - GIM_SIDE / 2) / 1.75f + 15.5f, v = 0;
		if (gx >= 0 && gy >= 0 && gx < 31 && gy < 31) {
			int ix = (int)gx, iy = (int)gy;
			float fx = gx - (float)ix, fy = gy - (float)iy;
			for (int k = 0; k < 4; k++) {
				int at = (iy + k / 2) * 32 + ix + k % 2, q = at & 1 ? GLYPHS[glyph][at / 2] & 15 : GLYPHS[glyph][at / 2] >> 4;
				v += (float)q * (k % 2 ? fx : 1 - fx) * (k / 2 ? fy : 1 - fy);
			}
		}
		gim[0x80 + y * GIM_SIDE + x] = (uint8_t)(in >= 0.97f ? (int)(v * 63 / 15) : 64 + (int)(in * 15));
	}
	return GIM_FILE;
}

// ---- a large picture, in little memory ----
// The file is read 8 KB at a time, unpacked through a window of 32 KB, and each of its lines is added to the
// small picture as soon as it is whole.
#define PIECE 8192
#define WIDE_MOST 1024
static struct {
	ReadAt read; void *file; uint32_t at, left; // of this piece of the picture in the file
	uint8_t *piece, *line, *before;
	uint32_t *sum; // of the small line that is being made
	int x, y, small, w, h, row, step; bool bad;
	const uint8_t *colour; uint32_t *to; Picture p;
} wide;
static bool more_of(In *in) {
	while (!wide.left) { // the next piece of the picture; what is between two is a sum of 4 bytes and 8 of head
		uint8_t head[8];
		wide.at += 4;
		if (wide.read(wide.file, wide.at, head, 8) != 8 || be32(head + 4) != 0x49444154) return false;
		wide.left = be32(head);
		wide.at += 8;
	}
	int n = wide.read(wide.file, wide.at, wide.piece, wide.left < PIECE ? (int)wide.left : PIECE);
	if (n <= 0) return false;
	wide.at += (uint32_t)n;
	wide.left -= (uint32_t)n;
	in->p = wide.piece;
	in->end = wide.piece + n;
	return true;
}
static void small_line(void) {
	int y = wide.small, w = wide.w;
	float fy = (float)(wide.h - 1 - y) / ((float)wide.h * 0.45f);
	fy = fy > 1 ? 1 : fy;
	for (int x = 0; x < w; x++) {
		uint32_t n = wide.sum[x * 4 + 3] ? wide.sum[x * 4 + 3] : 1;
		float fx = (float)x / ((float)w * 0.5f), k = (fx > 1 ? 1 : fx) * fy;
		k = k * k * (3 - 2 * k);
		int v[3];
		for (int i = 0; i < 3; i++) v[i] = (int)((float)(wide.sum[x * 4 + i] / n) * k + (float)wide.colour[i] * (1 - k));
		wide.to[y * w + x] = (uint32_t)v[0] | (uint32_t)v[1] << 8 | (uint32_t)v[2] << 16 | 0xFF000000u;
	}
	for (int i = 0; i < w * 4; i++) wide.sum[i] = 0;
	wide.small++;
}
static void whole_line(void) {
	uint8_t *line = wide.line + 1, *up = wide.before + 1;
	int kind = wide.line[0];
	for (int x = 0; x < wide.row; x++) {
		int a = x >= wide.step ? line[x - wide.step] : 0, b = wide.y ? up[x] : 0, c = wide.y && x >= wide.step ? up[x - wide.step] : 0, add = 0;
		if (kind == 1) add = a;
		else if (kind == 2) add = b;
		else if (kind == 3) add = (a + b) / 2;
		else if (kind == 4) {
			int q = a + b - c, pa = q > a ? q - a : a - q, pb = q > b ? q - b : b - q, pc = q > c ? q - c : c - q;
			add = pa <= pb && pa <= pc ? a : pb <= pc ? b : c;
		} else if (kind) wide.bad = true;
		line[x] = (uint8_t)(line[x] + add);
	}
	int to = wide.y * wide.h / wide.p.h;
	while (wide.small < to) small_line();
	wide.p.px = wide.line;
	for (int x = 0; x < wide.p.w; x++) {
		int c[4];
		pixel(&wide.p, x, 0, c);
		uint32_t *sum = wide.sum + x * wide.w / wide.p.w * 4;
		for (int k = 0; k < 3; k++) sum[k] += (uint32_t)(c[k] * c[3] / 255);
		sum[3]++;
	}
	uint8_t *t = wide.line; wide.line = wide.before; wide.before = t;
	wide.y++;
	wide.x = 0;
}
static bool give(uint8_t v) {
	back_window[back_out++ & 32767] = v;
	if (wide.y >= wide.p.h) return !wide.bad;
	wide.line[wide.x++] = v;
	if (wide.x > wide.row) whole_line();
	return !wide.bad;
}
int image_wide(ReadAt read, void *file, uint8_t *work, int w, int h, const uint8_t colour[3], uint32_t *out) {
	Picture *p = &wide.p;
	uint8_t *head = work; // the start of the file: size, colours
	uint32_t at = 8;
	for (unsigned i = 0; i < sizeof wide; i++) ((uint8_t *)&wide)[i] = 0;
	if (read(file, 0, head, 33) != 33 || be32(head) != 0x89504E47 || be32(head + 12) != 0x49484452) return 0;
	p->w = (int)be32(head + 16); p->h = (int)be32(head + 20); p->depth = head[24]; p->type = head[25];
	int parts = p->type == 6 ? 4 : p->type == 2 ? 3 : p->type == 4 ? 2 : p->type == 3 || p->type == 0 ? 1 : 0;
	if (p->w < 64 || p->h < 36 || p->w > WIDE_MOST || p->h > WIDE_MOST || !parts || head[28] || p->depth > 8 || (p->depth != 8 && p->type != 3 && p->type != 0) || w > p->w * 4) return 0;
	for (int i = 0; i < 256; i++) { p->pal[i][0] = p->pal[i][1] = p->pal[i][2] = 0; p->pal[i][3] = 255; }
	for (int i = 0; i < 64; i++) {
		if (read(file, at, head, 8) != 8) return 0;
		uint32_t len = be32(head), kind = be32(head + 4);
		if (kind == 0x49444154) { wide.left = len; at += 8; break; }
		if (kind == 0x49454E44 || len > 0x1000000) return 0;
		if ((kind == 0x504C5445 && len <= 768) || (kind == 0x74524E53 && p->type == 3 && len <= 256)) {
			if (read(file, at + 8, head, (int)len) != (int)len) return 0;
			for (uint32_t k = 0; k < len; k++) if (kind == 0x504C5445) p->pal[k / 3][k % 3] = head[k]; else p->pal[k][3] = head[k];
		}
		at += 12 + len;
	}
	if (!wide.left) return 0;
	wide.read = read; wide.file = file; wide.at = at;
	back_window = work; back_mask = 32767; back_out = 0; wide.piece = work + 32768; wide.line = wide.piece + PIECE; wide.before = wide.line + WIDE_MOST * 4 + 8;
	wide.sum = (uint32_t *)(wide.before + WIDE_MOST * 4 + 8);
	wide.colour = colour; wide.to = out; wide.w = w; wide.h = h;
	wide.row = (p->w * parts * p->depth + 7) / 8;
	wide.step = parts * p->depth / 8 ? parts * p->depth / 8 : 1;
	for (int i = 0; i < w * 4; i++) wide.sum[i] = 0;
	In in = {0, 0, 0, 0, false, more_of};
	bits(&in, 8); bits(&in, 8);
	if (!unpack(&in, give) || wide.y < p->h) return 0;
	while (wide.small < h) small_line();
	return 1;
}
