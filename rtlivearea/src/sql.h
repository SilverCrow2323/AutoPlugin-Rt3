// The part of SQLite in use. On the Vita it is Sony's own module (SceSqlite), and vitasdk has no header for it.
#pragma once
#ifndef __vita__
#include <sqlite3.h>
#else
typedef long long sqlite3_int64;
typedef struct sqlite3 sqlite3;
typedef struct sqlite3_stmt sqlite3_stmt;
typedef struct { const struct Methods *pMethods; } sqlite3_file;
typedef struct Methods {
	int iVersion;
	int (*xClose)(sqlite3_file *);
	int (*xRead)(sqlite3_file *, void *, int, sqlite3_int64);
	int (*xWrite)(sqlite3_file *, const void *, int, sqlite3_int64);
	int (*xTruncate)(sqlite3_file *, sqlite3_int64);
	int (*xSync)(sqlite3_file *, int);
	int (*xFileSize)(sqlite3_file *, sqlite3_int64 *);
	int (*xLock)(sqlite3_file *, int);
	int (*xUnlock)(sqlite3_file *, int);
	int (*xCheckReservedLock)(sqlite3_file *, int *);
	int (*xFileControl)(sqlite3_file *, int, void *);
	int (*xSectorSize)(sqlite3_file *);
	int (*xDeviceCharacteristics)(sqlite3_file *);
} sqlite3_io_methods;
typedef struct sqlite3_vfs {
	int iVersion, szOsFile, mxPathname;
	struct sqlite3_vfs *pNext;
	const char *zName;
	void *pAppData;
	int (*xOpen)(struct sqlite3_vfs *, const char *, sqlite3_file *, int, int *);
	int (*xDelete)(struct sqlite3_vfs *, const char *, int);
	int (*xAccess)(struct sqlite3_vfs *, const char *, int, int *);
	int (*xFullPathname)(struct sqlite3_vfs *, const char *, int, char *);
	void *xDl[4];
	int (*xRandomness)(struct sqlite3_vfs *, int, char *);
	int (*xSleep)(struct sqlite3_vfs *, int);
	int (*xCurrentTime)(struct sqlite3_vfs *, double *);
	int (*xGetLastError)(struct sqlite3_vfs *, int, char *);
} sqlite3_vfs;
#define SQLITE_OK 0
#define SQLITE_NOTFOUND 12
#define SQLITE_CANTOPEN 14
#define SQLITE_ROW 100
#define SQLITE_DONE 101
#define SQLITE_IOERR_READ 266
#define SQLITE_IOERR_SHORT_READ 522
#define SQLITE_IOERR_WRITE 778
#define SQLITE_IOERR_FSYNC 1034
#define SQLITE_IOERR_TRUNCATE 1546
#define SQLITE_IOERR_FSTAT 1802
#define SQLITE_OPEN_READWRITE 2
int sqlite3_open_v2(const char *, sqlite3 **, int, const char *);
int sqlite3_close(sqlite3 *);
int sqlite3_exec(sqlite3 *, const char *, int (*)(void *, int, char **, char **), void *, char **);
int sqlite3_prepare_v2(sqlite3 *, const char *, int, sqlite3_stmt **, const char **);
int sqlite3_step(sqlite3_stmt *);
int sqlite3_reset(sqlite3_stmt *);
int sqlite3_finalize(sqlite3_stmt *);
int sqlite3_bind_int64(sqlite3_stmt *, int, sqlite3_int64);
int sqlite3_column_int(sqlite3_stmt *, int);
sqlite3_int64 sqlite3_column_int64(sqlite3_stmt *, int);
const unsigned char *sqlite3_column_text(sqlite3_stmt *, int);
sqlite3_int64 sqlite3_last_insert_rowid(sqlite3 *);
int sqlite3_vfs_register(sqlite3_vfs *, int);
#endif
int sql_ready(void);                          // sql.c: 0, or why not
int sql_open(const char *path, sqlite3 **db); // to read and write
