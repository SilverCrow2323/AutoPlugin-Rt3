#include "drive.h"
#include <assert.h>
#include <stdio.h>
#include <string.h>
static void t(const char *a, const char *b, int u) { char o[64]; int used, n = name_plain(a, o, 64, &used); if (strcmp(o, b) || used != u || n != (int)strlen(b)) { printf("%s -> %s, not %s\n", a, o, b); assert(0); } }
int main(void) {
  t("eboot.bin", "EBOOT.BIN", 9); t("Media/x", "MEDIA", 5); t("", "", 0); t("/a", "", 0); t("日本語かな.dat", "日本語かな.DAT", 19); t("ａｂｚ", "ＡＢＺ", 9);
  t("été÷ß", "ÉTÉ÷ß", 9); t("ÿ", "Ÿ", 2); t("ăĺž", "ĂĹŽ", 6); t("ĂĹŽ", "ĂĹŽ", 6); t("αςώ", "ΑΣΏ", 6); t("яё", "ЯЁ", 4); t("a\xff\x80z", "A\xff\x80Z", 4); t("a\xe3", "A\xe3", 2); t("a\xe3\x81", "A\xe3\x81", 3);
  char o[4]; int u; assert(name_plain("abcdef", o, 4, &u) == 6 && !strcmp(o, "ABC") && u == 6);
  assert(name_number("M1", 2) == 1 && name_number("m123", 4) == 123 && name_number("M", 1) < 0 && name_number("Mx", 2) < 0 && name_number("APP", 3) < 0 && name_number("M1234567890", 11) < 0);
  puts("names ok"); }
