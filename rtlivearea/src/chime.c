// The sound each style starts with: written here as notes and worked out while it plays, so there is no file and no
// memory for it. All of our own.
#include "rla.h"
typedef struct { float at, hz, length, gain, bright; } Note; // seconds; bright: how much of the overtones
#define NOTES 9
static const Note SONGS[STYLE_COUNT][NOTES] = {
	[STYLE_ANDROID] = {{0.05f, 523.25f, 0.5f, 0.30f, 0.3f}, {0.20f, 659.26f, 0.5f, 0.30f, 0.3f}, {0.35f, 783.99f, 0.5f, 0.30f, 0.3f}, {0.55f, 1046.5f, 1.4f, 0.34f, 0.25f}, {0.55f, 261.63f, 1.6f, 0.22f, 0.1f}},
	[STYLE_FLIX] = {{0.05f, 73.42f, 1.0f, 0.55f, 0.7f}, {0.45f, 110.0f, 2.0f, 0.42f, 0.8f}, {0.45f, 146.83f, 2.0f, 0.30f, 0.7f}, {0.50f, 220.0f, 1.8f, 0.20f, 0.5f}, {0.60f, 369.99f, 1.6f, 0.12f, 0.4f}},
	[STYLE_BBN] = {{0.00f, 146.83f, 2.6f, 0.26f, 0.2f}, {0.15f, 220.0f, 2.4f, 0.22f, 0.2f}, {0.40f, 587.33f, 1.6f, 0.16f, 0.15f}, {0.65f, 739.99f, 1.6f, 0.15f, 0.15f}, {0.90f, 880.0f, 1.6f, 0.14f, 0.15f}, {1.20f, 1174.7f, 1.5f, 0.13f, 0.1f}},
	[STYLE_OSD] = {{0.00f, 55.0f, 2.8f, 0.40f, 0.3f}, {0.10f, 82.41f, 2.7f, 0.26f, 0.3f}, {0.50f, 246.94f, 2.0f, 0.16f, 0.1f}, {0.80f, 329.63f, 1.9f, 0.15f, 0.1f}, {1.15f, 493.88f, 1.7f, 0.13f, 0.08f}, {1.50f, 987.77f, 1.4f, 0.08f, 0.05f}, {1.62f, 1318.5f, 1.3f, 0.06f, 0.05f}},
};
static float sine(float turns) { // 0 to 1 is once round
	turns -= (float)(int)turns;
	return fsin(turns * 6.2831853f);
}
// frames of 16 bits, left and right, from frame `at` of the sound. False when it is over
bool chime(int style, uint32_t at, int16_t *out, int frames) {
	if (style < 0 || style >= STYLE_COUNT || !SONGS[style][0].length) return false;
	if (at >= CHIME_FRAMES) return false;
	for (int i = 0; i < frames; i++) {
		float t = (float)(at + (uint32_t)i) / 48000.0f, l = 0, r = 0;
		for (int k = 0; k < NOTES && SONGS[style][k].length; k++) {
			const Note *n = &SONGS[style][k];
			float u = t - n->at;
			if (u < 0 || u > n->length) continue;
			float in = u < 0.03f ? u / 0.03f : 1, left = 1 - u / n->length, a = in * left * left * n->gain, p = u * n->hz;
			float v = sine(p) + n->bright * (0.5f * sine(p * 2) + 0.25f * left * sine(p * 3) + 0.12f * left * sine(p * 5));
			float side = (float)(k % 3 - 1) * 0.3f; // a little to one side each
			l += v * a * (1 - side);
			r += v * a * (1 + side);
		}
		float end = (float)(CHIME_FRAMES - 1) / 48000.0f - t, fade = end < 0 ? 0 : end < 0.2f ? end / 0.2f : 1;
		l *= fade * 0.6f; r *= fade * 0.6f;
		l = l > 1 ? 1 : l < -1 ? -1 : l;
		r = r > 1 ? 1 : r < -1 ? -1 : r;
		out[2 * i] = (int16_t)(l * 32000);
		out[2 * i + 1] = (int16_t)(r * 32000);
	}
	return true;
}
