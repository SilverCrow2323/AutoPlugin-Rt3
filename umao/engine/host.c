/* The engine on a PC: folders in $ROOT; a line on its input is one turn, "." says that it is over. For the tests. GPL-3.0 */
#include "engine.h"
void host_root(const char *);
unsigned plat_up(void) { return getenv("UP") ? atoi(getenv("UP")) : 600; }
int main(void) { host_root(getenv("ROOT")); engine_hello(); puts("."); fflush(stdout); for (int c; (c = getchar()) != EOF;) if (c == '\n') { engine_turn(); puts("."); fflush(stdout); } return 0; }
