#ifndef IMG_H
#define IMG_H
unsigned char *img_load(const unsigned char *data, int n, int *w, int *h); /* RGBA */
void img_cover(unsigned char *d, int dw, int dh, const unsigned char *s, int sw, int sh, int dim); /* fills, cuts what is left; dim 0..256 */
void img_fit(unsigned char *d, int dw, int dh, int x, int y, int w, int h, const unsigned char *s, int sw, int sh); /* whole, in the middle */
unsigned char *img_png8(const unsigned char *rgba, int w, int h, int *n); /* 256 colours: the LiveArea takes nothing else */
#endif
