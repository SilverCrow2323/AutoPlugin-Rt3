// The words, in the languages of the console. One that is missing is said in English
#pragma once
#ifdef __cplusplus
extern "C" {
#endif
#define WORDS(X) \
	X(ALL) X(ALL_HINT) X(DATA_HINT) X(TAI_HINT) X(SYSTEM) X(SYSTEM_HINT) X(ABOUT) \
	X(E_LOAD) X(E_FILES) \
	X(UX0) X(UR0) X(UMA0) X(IMC0) X(XMC0) X(GRW0) X(GRO0) X(DATA) X(TAI) X(PICTURES) X(MUSIC) X(PSP) X(LOCKED) \
	X(FREE_OF) X(EMPTY) X(TOO_MANY) \
	X(OPEN) X(MARK) X(UNMARK) X(MARK_ALL) X(MARK_NONE) X(COPY) X(MOVE) X(PASTE) X(DELETE) X(RENAME) X(NEW_FOLDER) X(DETAILS) X(SORT) X(CLOSE) X(MORE) \
	X(BY_NAME) X(BY_DATE) X(BY_SIZE) X(BY_KIND) \
	X(MARKED) X(READY_COPY) X(READY_MOVE) \
	X(ASK_DELETE) X(ASK_DELICATE) X(YES_DELETE) X(CANCEL) X(OK) X(STOP) \
	X(DOING_COPY) X(DOING_MOVE) X(DOING_DELETE) X(COUNTING) \
	X(NAME) X(IN) X(SIZE) X(CHANGED) X(HOLDS) \
	X(R_FAILED) X(R_STOPPED) X(R_INSIDE) X(R_ROOM) X(R_LONG) X(R_SYSTEM) X(R_VITAL) X(R_NAME) X(R_TAKEN) \
	X(NOT_TEXT) X(NOT_HERE) X(CUT_TEXT)
#define X(w) W_##w,
enum { WORDS(X) W_COUNT };
#undef X
enum { ENGLISH, ITALIAN, FRENCH, SPANISH, GERMAN, PORTUGUESE, LANGUAGES };
const char *word(int what, int language);
int words_for(int console);             // which of ours, for the console's own number
const char *entry_name(int console);    // "File Explorer", in each of the console's languages
#ifdef __cplusplus
}
#endif
