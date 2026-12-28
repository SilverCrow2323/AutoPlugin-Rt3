// Adds the pictures of Sony's apps to a copy of the file Settings has its icons in, for their page there.
// How the file is made, and that Settings can be handed a copy, is Tweaks Reborn's work (badmanwazzy37,
// MIT: rco.c). The file on vs0: is only read.
//
// An RCO (version 0x110) begins with eight pairs of offset and size, from 0x08: the tree, id strings, id
// numbers, strings, characters, styles, whole numbers, decimals, and the files at 0x48. An element of the
// tree: name, attributes, parent, before, after, first child, last child, then 16 bytes for each attribute:
// name, type, two values. A picture is a GIM packed with zlib.
#include "rla.h"

#define TEX_SYSTEM 0x7D17AB35u // name_hash("tex_system"): ours are made after it
#define HEAD 28
#define ATTRIBUTE 16
#define PACKED (GIM_FILE / 8 * 9 + 64) // at most

static uint32_t rol(uint32_t v, int n) { return v << n | v >> (32 - n); }
uint32_t name_hash(const char *s) { // SHA-1 of less than 56 letters
	uint8_t b[64] = {0};
	uint32_t w[80], h[5] = {0x67452301, 0xEFCDAB89, 0x98BADCFE, 0x10325476, 0xC3D2E1F0}, a[5];
	int n = 0;
	for (; s[n] && n < 55; n++) b[n] = (uint8_t)s[n];
	b[n] = 0x80;
	b[62] = (uint8_t)(n * 8 >> 8);
	b[63] = (uint8_t)(n * 8);
	for (int i = 0; i < 80; i++) w[i] = i < 16 ? (uint32_t)b[i * 4] << 24 | (uint32_t)b[i * 4 + 1] << 16 | (uint32_t)b[i * 4 + 2] << 8 | b[i * 4 + 3] : rol(w[i - 3] ^ w[i - 8] ^ w[i - 14] ^ w[i - 16], 1);
	for (int i = 0; i < 5; i++) a[i] = h[i];
	for (int i = 0; i < 80; i++) {
		uint32_t f = i < 20 ? ((a[1] & a[2]) | (~a[1] & a[3])) + 0x5A827999 : i < 40 ? (a[1] ^ a[2] ^ a[3]) + 0x6ED9EBA1 :
			i < 60 ? ((a[1] & a[2]) | (a[1] & a[3]) | (a[2] & a[3])) + 0x8F1BBCDC : (a[1] ^ a[2] ^ a[3]) + 0xCA62C1D6;
		uint32_t t = rol(a[0], 5) + f + a[4] + w[i];
		a[4] = a[3]; a[3] = a[2]; a[2] = rol(a[1], 30); a[1] = a[0]; a[0] = t;
	}
	return h[0] + a[0];
}

static uint32_t get(const uint8_t *b, int o) { return b[o] | (uint32_t)b[o + 1] << 8 | (uint32_t)b[o + 2] << 16 | (uint32_t)b[o + 3] << 24; }
static void put(uint8_t *b, int o, uint32_t v) { for (int i = 0; i < 4; i++) b[o + i] = (uint8_t)(v >> i * 8); }
static int even(int v) { return (v + 15) & ~15; }
static void copy(uint8_t *to, const uint8_t *from, int n) { for (int i = 0; i < n; i++) to[i] = from[i]; }

static int element(const uint8_t *r, uint32_t id) {
	int o = (int)get(r, 0x18), n = (int)get(r, 0x1C);
	for (int i = 0; i + 8 <= n; i += 8) if (get(r, o + i + 4) == id) return (int)get(r, o + i);
	return -1;
}
static void texture_name(const char *id, char *out) {
	const char *s = "tex_rla_";
	while (*s) *out++ = *s++;
	while (*id) *out++ = *id++;
	*out = 0;
}

// zlib, with the codes the format gives by itself and repeats of what is just before or in the line above: small pictures
// of few colours become 1 or 2 KB, as in the files Sony and Tweaks Reborn make
static struct { uint8_t *o; uint32_t bits; int n; } z;
static void bits(uint32_t v, int n) { z.bits |= v << z.n; z.n += n; while (z.n >= 8) { *z.o++ = (uint8_t)z.bits; z.bits >>= 8; z.n -= 8; } }
static void code(uint32_t v, int n) { uint32_t r = 0; for (int i = 0; i < n; i++) r |= (v >> i & 1) << (n - 1 - i); bits(r, n); } // these go in with the first bit first
static void symbol(int s) { if (s < 144) code(0x30 + (uint32_t)s, 8); else if (s < 256) code(0x190 + (uint32_t)s - 144, 9); else if (s < 280) code((uint32_t)s - 256, 7); else code(0xC0 + (uint32_t)s - 280, 8); }
int rco_pack(const uint8_t *in, int size, uint8_t *out) {
	static const uint16_t FROM[29] = {3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31, 35, 43, 51, 59, 67, 83, 99, 115, 131, 163, 195, 227, 258};
	static const uint8_t MORE[29] = {0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 0};
	static const struct { uint8_t back, code, more, rest; } BACK[3] = {{1, 0, 0, 0}, {4, 3, 0, 0}, {GIM_SIDE, 12, 5, GIM_SIDE - 65}};
	uint32_t s1 = 1, s2 = 0;
	z.o = out; z.bits = 0; z.n = 0;
	*z.o++ = 0x78; *z.o++ = 0xDA;
	bits(3, 3); // the last piece, the format's own codes
	for (int i = 0; i < size;) {
		int best = 0, way = 0;
		for (int k = 0; k < 3; k++) {
			int n = 0;
			while (i >= BACK[k].back && n < 258 && i + n < size && in[i + n] == in[i + n - BACK[k].back]) n++;
			if (n > best) { best = n; way = k; }
		}
		if (best < 3) { symbol(in[i++]); continue; }
		int l = 28;
		while (FROM[l] > best) l--;
		symbol(257 + l);
		bits((uint32_t)(best - FROM[l]), MORE[l]);
		code(BACK[way].code, 5);
		bits(BACK[way].rest, BACK[way].more);
		i += best;
	}
	symbol(256);
	if (z.n) bits(0, 8 - z.n);
	for (int k = 0; k < size; k++) { s1 = (s1 + in[k]) % 65521; s2 = (s2 + s1) % 65521; }
	*z.o++ = (uint8_t)(s2 >> 8); *z.o++ = (uint8_t)s2; *z.o++ = (uint8_t)(s1 >> 8); *z.o++ = (uint8_t)s1;
	return (int)(z.o - out);
}

int rco_add(const uint8_t *in, int size, uint8_t *out, int most, const AppId *apps, int count, bool (*gim)(const char *id, uint8_t *out)) {
	if (size < 0x50 || in[0] != 'R' || in[1] != 'C' || in[2] != 'O' || in[3] != 'F' || get(in, 4) != 0x110 || count < 1) return -1;
	for (int s = 0x08; s <= 0x48; s += 8) if (get(in, s) > (uint32_t)size || get(in, s + 4) > (uint32_t)size - get(in, s)) return -2;
	int tree = (int)get(in, 0x08), tree_size = (int)get(in, 0x0C), model = element(in, TEX_SYSTEM);
	if (model < 0 || model + HEAD > tree_size) return -3;
	int attributes = (int)get(in, tree + model + 4), each = HEAD + attributes * ATTRIBUTE, parent = (int)get(in, tree + model + 8);
	if (attributes < 1 || attributes > 12 || model + each > tree_size || parent < 0 || parent + HEAD > tree_size) return -4;
	int last = (int)get(in, tree + parent + 24);
	if (last + each != tree_size) return -5; // the pictures aren't at the end of the tree: not a file we know
	int ids = (int)get(in, 0x1C), files = (int)get(in, 0x4C);
	static uint8_t raw[GIM_FILE], packed[PACKED];
	static int long_[RCO_MOST], start_[RCO_MOST];
	if (count > RCO_MOST) return -7;
	int room = size + 512, place = even(files);
	for (int i = 0; i < count; i++) { // how long each is comes first in the file, so they are made twice
		if (!gim(apps[i].id, raw)) return -8;
		long_[i] = rco_pack(raw, GIM_FILE, packed);
		start_[i] = place;
		place = even(place + long_[i]);
		room += each + 8 + long_[i] + 16;
	}
	if (room > most) return -6;

	copy(out, in, tree + tree_size);
	int at = tree + tree_size, before = last;
	for (int i = 0; i < count; i++) {
		int here = at - tree;
		copy(out + at, in + tree + model, each);
		put(out, at + 8, (uint32_t)parent);
		put(out, at + 12, (uint32_t)before);
		put(out, at + 16, 0xFFFFFFFFu);
		for (int a = 0; a < attributes; a++) {
			int o = at + HEAD + a * ATTRIBUTE, type = (int)get(out, o + 4);
			if (type == 1) put(out, o + 8, GIM_FILE);
			else if (type == 8) { put(out, o + 8, (uint32_t)start_[i]); put(out, o + 12, (uint32_t)long_[i]); }
			else if (type == 11) put(out, o + 8, (uint32_t)(ids + i * 8));
		}
		put(out, tree + before + 16, (uint32_t)here);
		before = here;
		at += each;
	}
	int new_tree = at - tree;
	put(out, tree + parent + 24, (uint32_t)before);
	while (at % 16) out[at++] = 0;
	for (int s = 0x10; s <= 0x48; s += 8) {
		int o = (int)get(in, s), n = (int)get(in, s + 4), start = at;
		copy(out + at, in + o, n);
		at += n;
		for (int i = 0; s == 0x18 && i < count; i++, at += 8) {
			char name[24];
			texture_name(apps[i].id, name);
			put(out, at, (uint32_t)(tree_size + i * each));
			put(out, at + 4, name_hash(name));
		}
		for (int i = 0; s == 0x48 && i < count; i++) {
			while ((at - start) % 16) out[at++] = 0;
			if (!gim(apps[i].id, raw) || rco_pack(raw, GIM_FILE, packed) != long_[i]) return -9;
			copy(out + at, packed, long_[i]);
			at += long_[i];
		}
		put(out, s, (uint32_t)start);
		put(out, s + 4, (uint32_t)(at - start));
		while (at % 16) out[at++] = 0;
	}
	put(out, 0x0C, (uint32_t)new_tree);
	return at;
}
