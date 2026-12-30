// SQLite: on the console the one inside order.suprx, on a PC the system's
#pragma once
#include <sqlite3.h>
int sql_ready(void);                          // sql.c: 0, or why not
int sql_open(const char *path, sqlite3 **db); // to read and write
void sql_end(void);
