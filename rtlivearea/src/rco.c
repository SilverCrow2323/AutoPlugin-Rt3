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
#define PACKED (GIM_FILE + 11)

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
	if (size + count * (each + 8 + PACKED + 16) + 512 > most) return -6;

	copy(out, in, tree + tree_size);
	int at = tree + tree_size, before = last, first_file = even(files);
	for (int i = 0; i < count; i++) {
		int here = at - tree;
		copy(out + at, in + tree + model, each);
		put(out, at + 8, (uint32_t)parent);
		put(out, at + 12, (uint32_t)before);
		put(out, at + 16, 0xFFFFFFFFu);
		for (int a = 0; a < attributes; a++) {
			int o = at + HEAD + a * ATTRIBUTE, type = (int)get(out, o + 4);
			if (type == 1) put(out, o + 8, GIM_FILE);
			else if (type == 8) { put(out, o + 8, (uint32_t)(first_file + i * even(PACKED))); put(out, o + 12, PACKED); }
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
			uint8_t *z = out + at, *raw = z + 7;
			if (!gim(apps[i].id, raw)) for (int k = 0; k < GIM_FILE; k++) raw[k] = 0;
			z[0] = 0x78; z[1] = 0x01; z[2] = 1; // zlib, one piece, as it is
			z[3] = (uint8_t)GIM_FILE; z[4] = (uint8_t)(GIM_FILE >> 8); z[5] = (uint8_t)~GIM_FILE; z[6] = (uint8_t)(~GIM_FILE >> 8);
			uint32_t s1 = 1, s2 = 0;
			for (int k = 0; k < GIM_FILE; k++) { s1 = (s1 + raw[k]) % 65521; s2 = (s2 + s1) % 65521; }
			raw[GIM_FILE] = (uint8_t)(s2 >> 8); raw[GIM_FILE + 1] = (uint8_t)s2; raw[GIM_FILE + 2] = (uint8_t)(s1 >> 8); raw[GIM_FILE + 3] = (uint8_t)s1;
			at += PACKED;
		}
		put(out, s, (uint32_t)start);
		put(out, s + 4, (uint32_t)(at - start));
		while (at % 16) out[at++] = 0;
	}
	put(out, 0x0C, (uint32_t)new_tree);
	return at;
}
