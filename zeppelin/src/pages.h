// Tai Zeppelin - lists, memories, options, conflicts and the file manager. Part of ui.c. MIT licence.
#pragma once
typedef struct { const char *text, *value, *help; uint32_t c, vc; } Row;
typedef struct { unsigned b; int s; } Key;

// ---- one list for all the pages. Left and right go a page at a time, L and R to the first and to the last
static const char *key_word(unsigned b) { return b == (B_UP | B_DOWN) ? "Up Down" : b == B_X ? "X" : b == B_O ? "O" : b == B_SQUARE ? "□" : b == B_TRI ? "Triangle" : b == B_L ? "L" : b == B_R ? "R" : "< >"; }
static int help_rows = 3;                                       // lines kept for the words under the list
static void rows_draw(const char *title, int n, int sel, int top, int seen, void (*get)(int, Row *), const Key *keys, int count) {
	char b[32];
	Row now = { 0 };
	put_int(b, put(b, put_int(b, 0, sizeof b, n ? sel + 1 : 0), sizeof b, " / "), sizeof b, n);
	if (tui) {
		text_head(b);
		put_text(1, 1, title, T_HIGH, 94);
		if (!n) put_text(2, 4, t(S_EMPTY), T_DIM, 0);
		for (int i = top, r = 3; i < n && i < top + seen; i++, r++) {
			Row x = { 0 };
			get(i, &x);
			if (i == sel) { put_row(0, r, 96, RGB(16, 74, 50)); put_text(0, r, "▶", T_HIGH, 0); }
			put_text(2, r, x.text, x.c ? x.c : i == sel ? T_HIGH : T_TEXT, x.value ? 60 : 92);
			if (x.value) put_right(95, r, x.value, x.vc ? x.vc : T_DIM, 30);
		}
		if (n) get(sel, &now);                                  // last: the rows share the place where they write
		if (now.help) wrap(&mono, TX(2), TY(23 - help_rows), now.help, T_TEXT, 920, help_rows);
		for (int i = 0, c = 1; i < count; i++) c = text_key(c, key_word(keys[i].b), keys[i].s);
	} else {
		head(b);
		say(&mid, 24, 88, title, C_CYAN, 900);
		if (!n) say(&mid, 40, 140, t(S_EMPTY), C_DIM, 0);
		for (int i = top, y = 122; i < n && i < top + seen; i++, y += 31) {
			Row x = { 0 };
			get(i, &x);
			if (i == sel) { box(16, y, W - 40, 30, C_SEL); box(16, y, 4, 30, C_CYAN); }
			say(&mid, 34, y + 1, x.text, x.c ? x.c : C_TEXT, x.value ? 600 : 870);
			if (x.value) say_right(&small, W - 32, y + 5, x.value, x.vc ? x.vc : C_DIM, 270);
		}
		scroll_mark(122, seen * 31, top, seen, n);
		if (n) get(sel, &now);
		if (now.help) { int y = 498 - help_rows * 22; box(16, y - 4, W - 32, 1, C_LINE); wrap(&small, 24, y, now.help, C_TEXT, 912, help_rows); }
		foot();
		for (int i = 0, x = 20; i < count; i++) x = keys[i].b == (B_LEFT | B_RIGHT) ? key(icon(x, 510, B_LEFT), B_RIGHT, keys[i].s) : keys[i].b == (B_UP | B_DOWN) ? key(icon(x, 510, B_UP), B_DOWN, keys[i].s) : key(x, (int)keys[i].b, keys[i].s);
	}
	plat_show();
}
// The button that was pressed among those of `keys`; *sel is the row
static unsigned rows_page(const char *title, int n, int *sel, void (*get)(int, Row *), const Key *keys, int count) {
	const int seen = tui ? 20 - help_rows : (372 - help_rows * 22) / 31;
	unsigned mine = 0;
	int top;
	for (int i = 0; i < count; i++) mine |= keys[i].b == (B_LEFT | B_RIGHT) ? 0 : keys[i].b;
	if (*sel >= n) *sel = n ? n - 1 : 0;
	top = *sel - seen / 2;
	for (;;) {
		if (top > n - seen) top = n - seen;
		if (top < 0) top = 0;
		if (*sel < top) top = *sel;
		if (*sel >= top + seen) top = *sel - seen + 1;
		rows_draw(title, n, *sel, top, seen, get, keys, count);
		unsigned p;
		while (!(p = press())) ;
		if (p & mine) return p & mine;
		for (int i = 0; i < count; i++) if (keys[i].b == (B_LEFT | B_RIGHT) && p & (B_LEFT | B_RIGHT | B_X)) return p & (B_LEFT | B_RIGHT | B_X);  // X changes it too
		if (!n) continue;
		if (p & B_UP) *sel = *sel ? *sel - 1 : n - 1;
		else if (p & B_DOWN) *sel = *sel < n - 1 ? *sel + 1 : 0;
		else if (p & B_LEFT) *sel = *sel > seen ? *sel - seen : 0;
		else if (p & B_RIGHT) *sel = *sel + seen < n ? *sel + seen : n - 1;
		else if (p & B_L) *sel = 0;
		else if (p & B_R) *sel = n - 1;
	}
}

// ---- plugins that fight each other: the certain ones in red, those that may disturb in amber
static uint8_t pair[32][3];
static char line_text[PATH_LEN * 2 + 8], line_value[64], long_text[900];
static const char *title_of(const char *path) { const char *k = known(file_of(path), K_TITLE); return *k ? k : file_of(path); }
static void clash_row(int i, Row *r) {
	const Line *a = &cfg.line[pair[i][0]], *b = &cfg.line[pair[i][1]];
	int twice = str_same(file_of(a->path), file_of(b->path));
	Pair p;
	r->c = r->vc = pair[i][2] ? C_RED : C_AMBER;
	put(line_text, put(line_text, put(line_text, 0, sizeof line_text, file_of(a->path)), sizeof line_text, "   x   "), sizeof line_text, twice ? t(S_TWICE) : file_of(b->path));
	r->text = line_text;
	r->value = t(pair[i][2] ? S_SURELY : S_POSSIBLE);
	int n = put(long_text, 0, sizeof long_text, title_of(a->path));
	if (!twice) n = put(long_text, put(long_text, n, sizeof long_text, " x "), sizeof long_text, title_of(b->path));
	n = put(long_text, n, sizeof long_text, ". ");
	int from = n;
	for (int k = 0; !twice && pair_get(k, &p); k++) if (p.a && ((str_same(p.a, file_of(a->path)) && str_same(p.b, file_of(b->path))) || (str_same(p.b, file_of(a->path)) && str_same(p.a, file_of(b->path))))) { n = put(long_text, n, sizeof long_text, p.why); break; }
	if (n == from) put(long_text, n, sizeof long_text, t(twice ? S_W_TWICE : S_CLASH_D));
	r->help = long_text;
}
static int plugin_off(Line *l) {
	if (is_core(l->path)) { tell(t(S_LOCKED), C_AMBER); return 0; }
	l->on = 0;
	if (config_save() == 0) { tell(t(S_SAVED), C_CYAN); return 1; }
	l->on = l->was;
	tell(t(S_FAILED), C_RED);
	return 0;
}
static void clash_page(void) {
	static const Key keys[] = { { B_X, S_K_OFFTHIS }, { B_O, S_K_BACK } };
	int sel = 0;
	for (;;) {
		int n = clashes(pair, 32);
		if (!n) { tell(t(S_ALLOK), C_CYAN); return; }
		if (rows_page(t(S_CLASH_T), n, &sel, clash_row, keys, 2) & B_O) return;
		// which of the two
		int k = 1;
		Line *a = &cfg.line[pair[sel][0]], *b = &cfg.line[pair[sel][1]];
		if (!str_same(file_of(a->path), file_of(b->path))) k = pick(t(S_K_OFFTHIS), file_of(a->path), file_of(b->path), NULL, NULL);
		if (k >= 0) plugin_off(k ? b : a);
	}
}

// ---- what is wrong, one by one: under the list why it happened and what the repair does
static void issue_row(int i, Row *r) {
	static char what[96];
	const Issue *x = &issue[i];
	r->c = x->kind <= I_SUSPECT || x->kind == I_CLASH || x->kind == I_BROKEN || x->kind == I_BYTES ? x->kind == I_SUSPECT ? C_AMBER : C_RED : C_AMBER;
	int n = put(line_text, 0, sizeof line_text, x->kind < I_SUSPECT || x->kind == I_CLASH ? file_of(x->file) : x->file);
	if (x->section[0]) put(line_text, put(line_text, n, sizeof line_text, "   *"), sizeof line_text, x->section);
	r->text = line_text;
	issue_text(what, sizeof what, x);
	r->value = what; r->vc = r->c;
	issue_why(long_text, sizeof long_text, x);
	r->help = long_text;
}
static void after_save(void) {                                  // what was written counts from the next start
	if (!restart_for || leaving) return;
	if (ask(t(S_APPLY_Q))) { plat_off(1); leaving = 1; }
}
static void fixed_say(int n) {
	char b[64];
	if (n < 0) { tell(t(S_FAILED), C_RED); return; }
	with_number(b, sizeof b, t(S_FIXED), n);
	tell(b, n ? C_CYAN : C_AMBER);
	if (n) after_save();
}
static void fix_all(void) { if (ask(t(S_FIX_Q))) fixed_say(issue_repair(-1)); }
static void issues_page(void) {
	static const Key keys[] = { { B_X, S_K_FIX }, { B_SQUARE, S_K_FIXALL }, { B_O, S_K_BACK } };
	int sel = 0;
	while (!leaving) {
		issues_read();
		if (!issues) { tell(t(S_ALLOK), C_CYAN); return; }
		help_rows = tui ? 6 : 7;
		unsigned p = rows_page(t(S_ISSUES_T), issues, &sel, issue_row, keys, 3);
		help_rows = 3;
		if (p & B_O) return;
		if (p & B_SQUARE) { fix_all(); continue; }
		if (issue[sel].kind == I_CLASH) {
			static char a[72], b[48];
			copy(a, issue[sel].file, sizeof a); copy(b, issue[sel].more, sizeof b);
			int k = pick(t(S_K_OFFTHIS), file_of(a), b, NULL, NULL);
			for (int i = 0; k >= 0 && i < cfg.n; i++) if (cfg.line[i].on && str_same(file_of(cfg.line[i].path), k ? b : file_of(a))) { plugin_off(&cfg.line[i]); break; }
		} else fixed_say(issue_repair(sel));
	}
}

// ---- everything that is known about one plugin
static int info_row(int y, const char *s, uint32_t c) {
	if (!s || !*s) return y;
	return tui ? wrap(&mono, TX(2), y, s, c, 920, 6) + 11 : wrap(&small, 40, y, s, c, 880, 6) + 9;
}
static void info_page(const char *path) {
	static char b[220];
	const char *file = file_of(path), *k;
	const Entry *e = last_result(path);
	const int bad = e && (entry_bad(e) || !e->ended);
	if (tui) text_head(file); else head(file);
	int y = tui ? TY(2) : 96, n;
	k = known(file, K_TITLE);
	if (!tui) { say(&mid, 24, y, *k ? k : file, C_CYAN, 900); y += 34; } else { put_text(1, 1, *k ? k : file, T_HIGH, 94); y = TY(3); }
	k = known(file, K_TEXT);
	y = info_row(y, *k ? k : t(known("taizeppelin.skprx", K_TITLE)[0] ? S_UNKNOWN : S_NOKNOW), C_TEXT);
	n = put(b, 0, sizeof b, path);
	for (int i = 0; i < cfg.n; i++) if (str_same(cfg.line[i].path, path)) n = put(b, put(b, put(b, n, sizeof b, "   *"), sizeof b, cfg.line[i].section), sizeof b, cfg.line[i].on ? " ON" : " OFF");
	y = info_row(y, b, C_DIM);
	k = known(file, K_NEEDS);
	if (*k) { put(b, put(b, 0, sizeof b, "+ "), sizeof b, k); y = info_row(y, b, C_AMBER); }
	if (e) {
		n = put(b, 0, sizeof b, e->hour);
		if (n) n = put(b, n, sizeof b, "   ");
		entry_text(b + n, (int)sizeof b - n, e);
		y = info_row(y, b, bad ? C_RED : C_GREEN);
	}
	if (bad) { cause(long_text, sizeof long_text, path, e); y = info_row(y, long_text, C_AMBER); }
	int c = clashes(pair, 32);
	for (int i = 0; i < c && y < 440; i++) {
		const char *f = file_of(cfg.line[pair[i][0]].path), *g = file_of(cfg.line[pair[i][1]].path);
		if (!str_same(f, file) && !str_same(g, file)) continue;
		put(b, put(b, put(b, put(b, 0, sizeof b, "x  "), sizeof b, str_same(f, file) ? g : f), sizeof b, "   "), sizeof b, t(pair[i][2] ? S_SURELY : S_POSSIBLE));
		y = info_row(y, b, pair[i][2] ? C_RED : C_AMBER);
	}
	if (tui) text_key(1, "O", S_K_BACK); else { foot(); key(20, B_O, S_K_BACK); }
	plat_show();
	while (!(press() & (B_O | B_X))) ;
}

// ---- memories
enum { MM_UX0, MM_KEEP, MM_SD, MM_USB, MM_COUNT = MM_USB + 4 };
static const uint8_t USB_WHICH[4] = { UX0_SD, UX0_CARD, UX0_USB, 5 };
static void mem_row(int i, Row *r) {
	static const char *const NAMES[4] = { "SD2Vita", "Sony", "PSVSD / USB", "ur0:" };
	r->text = i == MM_UX0 ? t(S_UX0) : i == MM_KEEP ? t(S_KEEPUX) : i == MM_SD ? t(S_SDCHECK) : line_text;
	if (i >= MM_USB) put(line_text, put(line_text, put(line_text, 0, sizeof line_text, t(S_USB)), sizeof line_text, " "), sizeof line_text, NAMES[i - MM_USB]);
	if (i == MM_UX0) { r->value = t(S_U0 + ux0_choice); r->vc = ux0_choice ? C_MAGENTA : 0; }
	if (i == MM_KEEP) { int on = opt.ux0 && opt.ux0 == ux0_choice; r->value = on ? "ON" : "OFF"; r->vc = on ? C_GREEN : C_RED; }
	r->help = t(i == MM_UX0 ? S_UX0_D : i == MM_KEEP ? S_KEEPUX_D : i == MM_SD ? S_SDCHECK_D : S_USB_D);
}
static void sd_check(void) {
	static uint8_t s[512], again[512];
	int k = plat_sector(s, 0) < 0 ? SD_NONE : sd_judge(s);
	if (k == SD_DIRTY) {
		if (!ask(t(S_SD_DIRTY))) return;
		s[106] &= (uint8_t)~2;                                  // the only byte that changes; it is not in the checksum
		int ok = plat_sector(s, 1) >= 0 && plat_sector(again, 0) >= 0 && sd_judge(again) == SD_GOOD;
		tell(t(ok ? S_DONE : S_FERR), ok ? C_CYAN : C_RED);
		return;
	}
	notice(t(k == SD_NONE ? S_SD_NONE : k == SD_GOOD ? S_SD_GOOD : k == SD_PART ? S_SD_PART : S_SD_OTHER), k == SD_GOOD ? C_CYAN : C_AMBER);
}
static void mem_page(void) {
	static const Key keys[] = { { B_X, S_K_OK }, { B_LEFT | B_RIGHT, S_K_CHANGE }, { B_O, S_K_BACK } };
	int sel = 0;
	for (;;) {
		unsigned p = rows_page(t(S_MEM), MM_COUNT, &sel, mem_row, keys, 3);
		if (p & B_O) return;
		if (sel == MM_UX0) {
			int keep = opt.ux0 && opt.ux0 == ux0_choice;
			ux0_choice = (ux0_choice + (p & B_LEFT ? UX0_COUNT - 1 : 1)) % UX0_COUNT;
			if (keep) { opt.ux0 = ux0_choice; settings_write(); }
		} else if (sel == MM_KEEP) {
			opt.ux0 = opt.ux0 && opt.ux0 == ux0_choice ? 0 : ux0_choice;
			settings_write();
		} else if (!(p & B_X)) continue;
		else if (sel == MM_SD) sd_check();
		else if (plat_usb(USB_WHICH[sel - MM_USB], 1) < 0) tell(t(S_NOTHERE), C_RED);
		else {
			window(t(S_USB_ON), C_CYAN);
			while (!(press() & B_O)) ;
			plat_usb(USB_WHICH[sel - MM_USB], 0);
		}
	}
}

// ---- options
static void opt_row(int i, Row *r) {
	r->text = t(i == 0 ? S_KEY_GFX : i == 1 ? S_KEY_TUI : i == 2 ? S_WAIT : S_AUTOFIX);
	r->help = t(i < 2 ? S_KEY_D : i == 2 ? S_WAIT_D : S_AUTOFIX_D);
	r->value = line_value;
	if (i == 3) { r->value = opt.fix ? "ON" : "OFF"; r->vc = opt.fix ? C_GREEN : C_RED; return; }
	if (i < 2) {
		unsigned k = i ? opt.text : opt.graphic;
		keys_name(k, line_value, sizeof line_value, 1);
		if (!k) r->value = "OFF";
		r->vc = k ? C_GREEN : C_RED;
	} else if (opt.wait) put(line_value, put_int(line_value, 0, sizeof line_value, opt.wait), sizeof line_value, " s"); else r->value = t(S_NEVER);
}
static void opt_page(void) {
	static const Key keys[] = { { B_LEFT | B_RIGHT, S_K_CHANGE }, { B_O, S_K_BACK } };
	static const uint8_t WAITS[] = { 0, 10, 20, 30, 60 };
	int sel = 0;
	for (;;) {
		unsigned p = rows_page(t(S_OPT), 4, &sel, opt_row, keys, 2);
		int way = p & B_LEFT ? -1 : 1, at = 0;
		if (p & B_O) return;
		if (sel == 0) opt.graphic = keys_next(opt.graphic, opt.text, way);
		else if (sel == 1) opt.text = keys_next(opt.text, opt.graphic, way);
		else if (sel == 3) opt.fix = !opt.fix;
		else {
			for (int i = 0; i < 5; i++) if (WAITS[i] == opt.wait) at = i;
			opt.wait = WAITS[(at + way + 5) % 5];
		}
		if (settings_write() < 0) tell(t(S_FERR), C_RED);
	}
}

// ---- file manager
#define ITEMS_MAX 500
#define DEEP 7
#define DEEP_ITEMS 64
static Item *item, *tree;                                       // the folder on screen; those being copied, one inside the other
static int items, held_move;
static char here[256], from[360];                               // the folder that is open; what waits to be put somewhere
static const char *const ROOTS[] = { "ux0:", "ur0:", "uma0:", "imc0:", "xmc0:", "grw0:" };
static int path_join(char *out, int max, const char *dir, const char *name) {
	int n = put(out, 0, max, dir);
	if (n && out[n - 1] != ':' && out[n - 1] != '/') n = put(out, n, max, "/");
	n = put(out, n, max, name);
	return n < max - 1;
}
static int item_after(const Item *a, const Item *b) {
	if (a->dir != b->dir) return b->dir;
	const char *p = a->name, *q = b->name;
	for (;; p++, q++) {
		int x = *p >= 'A' && *p <= 'Z' ? *p + 32 : (uint8_t)*p, y = *q >= 'A' && *q <= 'Z' ? *q + 32 : (uint8_t)*q;
		if (x != y) return x > y;
		if (!x) return 0;
	}
}
static void folder_open(void) {
	items = 0;
	if (!here[0]) {
		for (unsigned i = 0; i < sizeof ROOTS / sizeof *ROOTS; i++) if (io_exists(ROOTS[i])) { copy(item[items].name, ROOTS[i], sizeof ((Item *)0)->name); item[items].dir = 1; item[items++].size = 0; }
		return;
	}
	int n = io_list(here, item, ITEMS_MAX);
	items = n < 0 ? 0 : n;
	for (int gap = items / 2; gap; gap /= 2) for (int i = gap; i < items; i++) {
		static Item x;
		x = item[i];
		int j = i;
		for (; j >= gap && item_after(&item[j - gap], &x); j -= gap) item[j] = item[j - gap];
		item[j] = x;
	}
}
static void size_text(char *out, int max, int64_t v) {
	static const char *const U[] = { " B", " KB", " MB", " GB" };
	int u = 0;
	while (v >= 10240 && u < 3) v >>= 10, u++;
	put(out, put_int(out, 0, max, (int)v), max, U[u]);
}
static void file_row(int i, Row *r) {
	r->text = item[i].name;
	r->c = item[i].dir ? tui ? T_HIGH : C_CYAN : 0;
	if (item[i].dir) r->value = here[0] ? "/" : NULL;
	else { size_text(line_value, sizeof line_value, item[i].size); r->value = line_value; }
}
// Without these the Vita has no plugins, or does not start
static int file_kept(const char *path) {
	static const char *const KEPT[] = { "ur0:tai", "ur0:tai/taihen.skprx", "ur0:tai/henkaku.skprx", "ur0:tai/henkaku.suprx", "ur0:tai/boot_config.txt", "ur0:tai/" SELF, "ur0:shell", "ur0:user", "ur0:appmeta", "ux0:app", "ux0:appmeta", "ux0:user" };
	for (unsigned i = 0; i < sizeof KEPT / sizeof *KEPT; i++) if (str_same(path, KEPT[i])) return 1;
	return path[str_len(path) - 1] == ':';
}
// deep: folders inside folders. The list of each one is read again after every entry, so one Item is enough
static int tree_delete(const char *path, int deep) {
	static char p[8][360];
	static Item one;
	if (io_size(path) != -1) return io_remove(path);
	if (deep >= 7) return -1;
	while (io_list(path, &one, 1) > 0) {
		if (!path_join(p[deep], sizeof *p, path, one.name) || tree_delete(p[deep], deep + 1) < 0) return -1;
		plat_delay(1);
	}
	return io_rmdir(path);
}
static int inside(const char *dir, const char *path) {
	int i = 0;
	for (; dir[i]; i++) if (dir[i] != path[i] && !(dir[i] >= 'A' && dir[i] <= 'Z' && dir[i] + 32 == path[i]) && !(path[i] >= 'A' && path[i] <= 'Z' && path[i] + 32 == dir[i])) return 0;
	return !path[i] || path[i] == '/';
}
static int tree_copy(const char *a, const char *b, int deep) {
	static char p[8][360], q[8][360];
	if (io_size(a) != -1) return io_copy(a, b);
	if (deep >= DEEP) return -1;
	Item *list = tree + deep * DEEP_ITEMS;
	int n = io_list(a, list, DEEP_ITEMS);
	if (n < 0 || n >= DEEP_ITEMS || (io_mkdir(b) < 0 && io_size(b) != -1)) return -1;      // a folder with more is work for a PC
	for (int i = 0; i < n; i++) {
		if (!path_join(p[deep], sizeof *p, a, list[i].name) || !path_join(q[deep], sizeof *q, b, list[i].name)) return -1;
		if (tree_copy(p[deep], q[deep], deep + 1) < 0) return -1;
		plat_delay(1);
	}
	return 0;
}
static void paste(void) {
	static char to[360];
	if (!from[0] || !path_join(to, sizeof to, here, file_of(from))) return;
	if (str_same(from, to)) { from[0] = 0; return; }
	if (inside(from, to)) { tell(t(S_FERR), C_RED); return; }
	if (io_exists(to)) {
		if (file_kept(to)) { tell(t(S_LOCKED), C_AMBER); return; }
		if (!ask(t(S_OVER_Q))) return;
	}
	window(t(S_WORKING), C_CYAN);
	int same = 1, ok;
	for (int i = 0; i == 0 || from[i - 1] != ':'; i++) same &= from[i] == to[i];
	if (held_move && same) {
		if (io_exists(to) && tree_delete(to, 0) < 0) ok = 0;
		else ok = io_rename(from, to) >= 0;
	} else {
		ok = tree_copy(from, to, 0) >= 0;
		if (ok && held_move) ok = tree_delete(from, 0) >= 0;    // only once all of it is on the other side
	}
	if (ok && held_move) from[0] = 0;
	tell(t(ok ? S_DONE : S_FERR), ok ? C_CYAN : C_RED);
}
// Letters with the pad: 1 when there is a name. The last two keys move the cursor
static int keyboard(const char *title, char *name, int max) {
	static const char *const ROWS[2][5] = { { "1234567890", "qwertyuiop", "asdfghjkl-", "zxcvbnm._ ", ":/*#,;~%<>" }, { "()[]+=!@#$", "QWERTYUIOP", "ASDFGHJKL-", "ZXCVBNM._ ", ":/*&'\"?|<>" } };
	int row = 1, col = 0, big_ = 0, at = str_len(name);
	const unsigned moves = again;
	again = B_L | B_X;
	for (;;) {
		char b[3] = { 0 };
		int n = str_len(name), from = 0;
		const Font *f = tui ? &mono : &mid;
		static char left[160];
		// the piece around the cursor
		for (;;) { int k = 0; for (int i = from; i < at && k < 159; i++) left[k++] = name[i]; left[k] = 0; if (width(f, left) <= 840) break; from++; while ((name[from] & 0xC0) == 0x80) from++; }
		if (tui) {
			text_head(NULL_TEXT);
			put_text(1, 1, title, T_HIGH, 94);
			say(&mono, TX(1), TY(3), name + from, T_TEXT, 930);
			put_text(1 + width(&mono, left) / 10, 4, "^", C_AMBER, 0);
		} else {
			head(NULL_TEXT);
			say(&mid, 24, 90, title, C_CYAN, 900);
			frame_box(20, 122, 920, 42, C_PANEL, C_CYAN);
			say(&mid, 36, 128, name + from, C_TEXT, 890);
			box(36 + width(&mid, left), 130, 2, 26, C_AMBER);
		}
		for (int r = 0; r < 5; r++) for (int c = 0; c < 10; c++) {
			const int on = r == row && c == col, arrow = r == 4 && c > 7;
			b[0] = ROWS[big_][r][c]; b[1] = 0;
			if (tui) {
				if (on) put_row(8 + c * 5, 7 + r * 2, 4, RGB(16, 110, 70));
				put_text(9 + c * 5, 7 + r * 2, arrow ? c == 8 ? "<-" : "->" : b[0] == ' ' ? "sp" : b, arrow ? C_AMBER : T_TEXT, 0);
				continue;
			}
			int kx = 130 + c * 71, ky = 178 + r * 62;
			frame_box(kx, ky, 64, 54, on ? C_SEL : C_PANEL, on ? C_CYAN : C_LINE);
			if (arrow) icon(kx + 20, ky + 15, c == 8 ? B_LEFT : B_RIGHT);
			else if (b[0] == ' ') box(kx + 18, ky + 36, 28, 3, C_TEXT); else say(&mid, kx + 32 - width(&mid, b) / 2, ky + 12, b, C_TEXT, 0);
		}
		if (tui) text_key(text_key(text_key(text_key(text_key(1, "X", S_K_LETTER), "□", S_K_CASE), "L", S_K_ERASE), "R", S_K_OK), "O", S_K_BACK);
		else { foot(); key(key(key(key(key(20, B_X, S_K_LETTER), B_SQUARE, S_K_CASE), B_L, S_K_ERASE), B_R, S_K_OK), B_O, S_K_BACK); }
		plat_show();
		unsigned p;
		while (!(p = press())) ;
		if (p & B_O) { again = moves; return 0; }
		if (p & B_UP) row = (row + 4) % 5;
		if (p & B_DOWN) row = (row + 1) % 5;
		if (p & B_LEFT) col = (col + 9) % 10;
		if (p & B_RIGHT) col = (col + 1) % 10;
		if (p & B_SQUARE) big_ = !big_;
		if (p & B_X && row == 4 && col > 7) {
			if (col == 8 && at) do at--; while (at && (name[at] & 0xC0) == 0x80);
			if (col == 9 && at < n) do at++; while ((name[at] & 0xC0) == 0x80);
		} else if (p & B_X && n < max - 1) { for (int i = n; i >= at; i--) name[i + 1] = name[i]; name[at++] = ROWS[big_][row][col]; }
		if (p & B_L && at) { int z = at; do at--; while (at && (name[at] & 0xC0) == 0x80); for (int i = z; i <= n; i++) name[at + i - z] = name[i]; }
		if (p & (B_R | B_START)) {
			n = str_len(name);
			while (n && name[n - 1] == ' ') name[--n] = 0;
			if (at > n) at = n;
			if (n && !(name[0] == '.' && (!name[1] || (name[1] == '.' && !name[2])))) { again = moves; return 1; }
		}
	}
}
// A text, as long as it is up to 64 KB
static void text_page(const char *path) {
	static int start[4000];
	const int cols = tui ? 94 : 92, seen = tui ? 20 : 18;
	char *const text = text2;                                   // the one that anybody may write on
	int n = io_read(path, text, TEXT_MAX - 1), lines = 0, top = 0;
	if (n < 0) { tell(t(S_FERR), C_RED); return; }
	text[n] = 0;
	for (int i = 0; i < n; i++) if (!text[i]) { tell(t(S_NOTEXT), C_AMBER); return; }
	for (int i = 0; i <= n && lines < 4000;) {
		int c = 0;
		start[lines++] = i;
		while (i < n && text[i] != '\n' && c < cols) { i++; while (i < n && (text[i] & 0xC0) == 0x80) i++; c++; }
		if (i >= n) break;
		if (text[i] == '\n') i++;
	}
	for (;;) {
		static char row[400];
		if (tui) { text_head(file_of(path)); }
		else { head(file_of(path)); }
		for (int r = 0; r < seen && top + r < lines; r++) {
			int a = start[top + r], b = top + r + 1 < lines ? start[top + r + 1] : n, k = 0;
			for (; a < b && k < 399; a++) if (text[a] == '\t') row[k++] = ' '; else if (text[a] != '\n' && text[a] != '\r') row[k++] = text[a];
			row[k] = 0;
			if (tui) put_text(1, 2 + r, row, T_TEXT, 0); else say(&mono, 20, 92 + r * 22, row, C_TEXT, 920);
		}
		if (tui) text_key(text_key(1, "< >", S_K_PAGE), "O", S_K_BACK);
		else { scroll_mark(92, seen * 22, top, seen, lines); foot(); key(key(icon(20, 510, B_LEFT), B_RIGHT, S_K_PAGE), B_O, S_K_BACK); }
		plat_show();
		unsigned p;
		while (!(p = press())) ;
		if (p & B_O) break;
		if (p & B_UP) top--;
		if (p & B_DOWN) top++;
		if (p & B_LEFT) top -= seen;
		if (p & B_RIGHT) top += seen;
		if (p & B_L) top = 0;
		if (p & B_R) top = lines;
		if (top > lines - seen) top = lines - seen;
		if (top < 0) top = 0;
	}
}
// ---- the editor: a text up to 60 KB, line by line. config.txt is written as taiHEN can read it, and in boot_config.txt
// the lines of the system are locked
enum { T_PLAIN, T_CONFIG, T_BOOT };
#define EDIT_MAX 60000
#define LONG_LINE 250
static char *doc;
static int doc_n, doc_kind;
static int line_locked(int i) {
	static char s[PATH_LEN];
	if (doc_kind != T_BOOT) return 0;
	int e, a = doc_at(doc, doc_n, i, &e);
	while (a < e && (doc[a] == ' ' || doc[a] == '\t')) a++;
	return a < e && doc[a] != '#' && !boot_line(doc, doc_n, i, s);
}
static void doc_row(int i, Row *r) {
	static char s[LONG_LINE + 8], path[LONG_LINE + 8];
	doc_get(doc, doc_n, i, s, sizeof s);
	const char *p = s, *k;
	int off = 0;
	for (int c = 0; s[c]; c++) if ((uint8_t)s[c] < 32) s[c] = ' ';
	while (*p == ' ' || *p == '#') off |= *p++ == '#';
	r->text = s;
	if (doc_kind == T_PLAIN) { if (width(tui ? &mono : &mid, s) > 860) r->help = s; return; }
	r->c = off ? tui ? T_DIM : C_DIM : *p == '*' ? C_MAGENTA : line_locked(i) ? C_AMBER : 0;
	if (line_locked(i)) { r->help = t(S_BOOTLOCK); return; }
	copy(path, p, sizeof path);
	for (int c = str_len(path); c && path[c - 1] == ' ';) path[--c] = 0;
	const char *file = file_of(path);
	k = known(file, K_TEXT);
	if (*k) { put(long_text, put(long_text, put(long_text, 0, sizeof long_text, known(file, K_TITLE)), sizeof long_text, ". "), sizeof long_text, k); r->help = long_text; }
}
static int doc_write(const char *path) {                        // 1 written
	if (doc_kind == T_BOOT) {
		if (!ask(t(S_BOOT_Q))) return 0;
		if (boot_save(doc, doc_n) < 0) { tell(t(S_FERR), C_RED); return 0; }
		return 1;
	}
	if (doc_kind == T_CONFIG) {
		int n = doc_n;
		if (!fresh) return 0;
		for (int i = 0; i < n; i++) fresh[i] = doc[i];
		int done = config_clean(&n);
		if (config_store(n) < 0) { tell(t(S_FAILED), C_RED); return 0; }
		restart_for = 1;
		config_again();
		if (done) { char b[64]; with_number(b, sizeof b, t(S_FIXED), done); tell(b, C_AMBER); }
		return 1;
	}
	if (safe_write(path, DIR "edited.bak", doc, doc_n) < 0) { tell(t(S_FERR), C_RED); return 0; }
	tell(t(S_DONE), C_CYAN);
	return 1;
}
// A line of boot_config.txt that was written by hand: "- load", a tab and a file that is there
static int boot_word(char *s, int max) {
	static char path[PATH_LEN];
	const char *p = s;
	while (*p == ' ') p++;
	if (!*p || *p == '#') return 1;
	if (boot_line(s, str_len(s), 0, path) != 1) {               // only the path is fine too
		static char whole[PATH_LEN + 8];
		if (str_len(p) >= PATH_LEN - 1) return 0;
		put(whole, put(whole, 0, sizeof whole, "- load\t"), sizeof whole, p);
		if (boot_line(whole, str_len(whole), 0, path) != 1) return 0;
	}
	if (!io_exists(path)) return 0;
	put(s, put(s, 0, max, "- load\t"), max, path);
	return 1;
}
void edit_page(const char *path) {
	static const Key keys[] = { { B_X, S_K_EDIT }, { B_SQUARE, S_K_HASH }, { B_TRI, S_K_MORE }, { B_O, S_K_BACK } };
	static const Key moving[] = { { B_UP | B_DOWN, S_K_MOVE }, { B_X, S_K_PUT } };
	static char s[LONG_LINE + 8], name[360];
	int sel = 0, dirty = 0, grab = 0, max = EDIT_MAX + 3000;
	const int64_t size = io_size(path);
	copy(name, path, sizeof name);
	doc_kind = str_same(path, cfg.file) ? T_CONFIG : str_same(path, BOOT_FILE) ? T_BOOT : T_PLAIN;
	if (size < 0) { tell(t(S_NOTHERE), C_RED); return; }
	if (size > EDIT_MAX || !(doc = plat_memory(1, max))) { text_page(path); return; }
	doc_n = io_read(path, doc, EDIT_MAX);
	for (int i = 0; i < doc_n && doc_kind != T_CONFIG; i++) if (!doc[i]) { plat_memory(1, 0); tell(t(S_NOTEXT), C_AMBER); return; }
	if (doc_n != size) { plat_memory(1, 0); tell(t(S_FERR), C_RED); return; }
	for (;;) {
		static char title[380];
		int n = doc_lines(doc, doc_n);
		put(title, put(title, 0, sizeof title, name), sizeof title, dirty ? "  *" : "");
		unsigned p = grab ? rows_page(title, n, &sel, doc_row, moving, 2) : rows_page(title, n, &sel, doc_row, keys, 4);
		if (grab) {
			if (p & B_UP && sel && !line_locked(sel - 1)) { doc_swap(doc, doc_n, --sel); dirty = 1; }
			else if (p & B_DOWN && sel < n - 1 && !line_locked(sel + 1)) { doc_swap(doc, doc_n, sel++); dirty = 1; }
			else if (p & B_X) grab = 0;
			continue;
		}
		if (p & B_O) {
			if (dirty) {
				int k = pick(t(S_SAVE_Q), t(S_SAVEIT), t(S_NOSAVE), t(S_STAY), NULL);
				if (k < 0 || k == 2 || (k == 0 && !doc_write(name))) continue;
			}
			break;
		}
		const int locked = n && line_locked(sel);
		int what = p & B_X ? 0 : -1;
		if (p & B_TRI) {
			static const uint8_t DO[2][5] = { { 1, 2, 3, 4, 0 }, { 1, 4, 0, 0, 0 } };
			int k = locked || !n ? pick(name, t(S_ADD), t(S_SAVEIT), NULL, NULL) : pick(name, t(S_ADD), t(S_K_MOVE), t(S_DELETE), t(S_SAVEIT));
			what = k < 0 ? -1 : DO[locked || !n][k];
		}
		if (what < 0 && !(p & B_SQUARE)) continue;
		if (locked && what != 1 && what != 4) { tell(t(S_BOOTLOCK), C_AMBER); continue; }
		if (p & B_SQUARE) { if (n && doc_toggle(doc, &doc_n, max, sel) == 0) dirty = 1; }
		else if (what == 0 || what == 1) {
			int e = 0, a = what || !n ? 0 : doc_at(doc, doc_n, sel, &e);
			if (e - a > LONG_LINE) { tell(t(S_FERR), C_AMBER); continue; }        // the keyboard would cut it
			s[0] = 0;
			if (!what && n) doc_get(doc, doc_n, sel, s, sizeof s);
			else if (doc_kind != T_PLAIN) copy(s, "ur0:tai/", sizeof s);
			for (int i = 0; s[i]; i++) if (s[i] == '\t') s[i] = ' ';
			if (!keyboard(name, s, sizeof s)) continue;
			if (doc_kind == T_BOOT && !boot_word(s, sizeof s)) { tell(t(S_BOOTONLY), C_AMBER); continue; }
			if (what == 1 || !n) { if (doc_insert(doc, &doc_n, max, n ? ++sel : 0, s) < 0) continue; }
			else if (doc_set(doc, &doc_n, max, sel, s) < 0) continue;
			dirty = 1;
		} else if (what == 2) grab = 1;
		else if (what == 3) { doc_get(doc, doc_n, sel, s, sizeof s); if (ask(t(S_DEL_Q))) { doc_delete(doc, &doc_n, sel); dirty = 1; } }
		else if (what == 4 && dirty && doc_write(name)) {
			dirty = 0;
			if (doc_kind == T_CONFIG) doc_n = io_read(name, doc, EDIT_MAX);
		}
	}
	plat_memory(1, 0);
	doc = NULL;
	after_save();
}
// A plugin that is in a folder goes into config.txt, at the end of the section that is chosen
static void to_config(const char *path) {
	const int len = str_len(path), kernel = len > 6 && str_same(path + len - 6, ".skprx");
	int k = 0, n = fresh ? io_read(cfg.file, fresh, TEXT_MAX) : 0, at = -1, all;
	static char s[40];
	for (int i = 0; i < cfg.n; i++) if (cfg.line[i].on && str_same(cfg.line[i].path, path)) { tell(t(S_ALREADY), C_AMBER); return; }
	for (int i = 0; i < len; i++) if (path[i] == ' ' || len >= PATH_LEN) { tell(t(S_FERR), C_RED); return; }
	if (n <= 0 || n >= TEXT_MAX) return;
	if (!kernel && (k = pick(t(S_WHERE), "*main", "*ALL", "*NPXS10015", NULL)) < 0) return;
	const char *where = kernel ? "*KERNEL" : k == 0 ? "*main" : k == 1 ? "*ALL" : "*NPXS10015";
	all = doc_lines(fresh, n);
	int in = 0;
	for (int i = 0; i < all; i++) {
		doc_get(fresh, n, i, s, sizeof s);
		for (int c = str_len(s); c && (s[c - 1] == ' ' || s[c - 1] == '\t'); ) s[--c] = 0;
		if (s[0] == '*') { if (at >= 0) break; in = str_same(s, where); }
		if (in && s[0] && s[0] != '#') at = i;
	}
	if (at < 0 && (doc_insert(fresh, &n, TEXT_MAX - 1, all, where) < 0)) return;
	if (doc_insert(fresh, &n, TEXT_MAX - 1, at < 0 ? doc_lines(fresh, n) : at + 1, path) < 0 || config_store(n) < 0) { tell(t(S_FAILED), C_RED); return; }
	restart_for = 1;
	config_again();
	tell(t(S_SAVED), C_CYAN);
}
static void file_actions(int sel) {
	static char path[360], to[360], name[100];
	int what = -1;
	const int real = here[0] && sel < items;
	if (!real) { if (here[0] && from[0]) paste(); return; }
	if (!path_join(path, sizeof path, here, item[sel].name)) return;
	const int len = str_len(path), plugin = !item[sel].dir && len > 6 && (str_same(path + len - 6, ".skprx") || str_same(path + len - 6, ".suprx"));
	what = pick_of(item[sel].name, (const char *const []){ t(S_COPY), t(S_MOVE), t(S_RENAME), t(S_DELETE), t(plugin ? S_TOCFG : S_K_EDIT), t(S_INFO) }, item[sel].dir ? 4 : plugin ? 6 : 5);
	if (what < 0) return;
	if (what == 4) { if (plugin) to_config(path); else edit_page(path); return; }
	if (what == 5) { info_page(path); return; }
	if (what && file_kept(path)) { tell(t(S_LOCKED), C_AMBER); return; }
	if (what < 2) { copy(from, path, sizeof from); held_move = what; return; }
	if (what == 2) {
		copy(name, item[sel].name, sizeof name);
		if (!keyboard(t(S_RENAME), name, sizeof name) || !path_join(to, sizeof to, here, name) || str_same(path, to)) return;
		int ok = !io_exists(to) && io_rename(path, to) >= 0;
		tell(t(ok ? S_DONE : S_FERR), ok ? C_CYAN : C_RED);
		return;
	}
	static char q[240];
	put(q, put(q, put(q, 0, sizeof q, t(S_DEL_Q)), sizeof q, " "), sizeof q, item[sel].name);
	if (!ask(q)) return;
	window(t(S_WORKING), C_CYAN);
	int ok = tree_delete(path, 0) >= 0;
	tell(t(ok ? S_DONE : S_DELERR), ok ? C_CYAN : C_RED);
}
void files_page(void) {
	static char name[100], path[360];
	int sel = 0, deep = 0;
	static short was[24];
	here[0] = from[0] = 0;
	item = plat_memory(0, (ITEMS_MAX + DEEP * DEEP_ITEMS) * (int)sizeof *item);
	if (!item) { tell(t(S_FERR), C_RED); return; }
	tree = item + ITEMS_MAX;
	folder_open();
	for (;;) {
		static char title[360];
		Key keys[5];
		int k = 0;
		keys[k++] = (Key){ B_X, S_K_OPEN };
		if (here[0]) keys[k++] = (Key){ B_TRI, S_K_DO }, keys[k++] = (Key){ B_SQUARE, from[0] ? S_PASTE : S_FOLDER };
		keys[k++] = (Key){ B_O, S_K_BACK };
		int n = put(title, 0, sizeof title, here[0] ? here : t(S_FILES));
		if (from[0]) put(title, put(title, put(title, n, sizeof title, "      "), sizeof title, t(held_move ? S_MOVE : S_COPY)), sizeof title, ": "), n = str_len(title), put(title, n, sizeof title, file_of(from));
		unsigned p = rows_page(title, items, &sel, file_row, keys, k);
		if (p & B_O) {
			if (from[0]) { from[0] = 0; continue; }
			if (!here[0]) { plat_memory(0, 0); config_again(); return; }
			int i = str_len(here);
			while (i && here[i - 1] != '/' && here[i - 1] != ':') i--;
			if (i && here[i - 1] == ':') i = here[i] ? i : 0;            // ux0:data -> ux0:, ux0: -> the memories
			else if (i) i--;
			here[i] = 0;
			folder_open();
			sel = deep ? was[--deep] : 0;
		} else if (p & B_X && sel < items) {
			if (item[sel].dir) {
				if (deep < 24) was[deep++] = (short)sel;
				if (here[0]) { if (!path_join(path, 250, here, item[sel].name)) continue; copy(here, path, sizeof here); } else copy(here, item[sel].name, sizeof here);
				sel = 0;
				folder_open();
			} else if (path_join(path, sizeof path, here, item[sel].name)) text_page(path);
		} else if (p & B_TRI) { file_actions(sel); folder_open(); }
		else if (p & B_SQUARE) {
			if (from[0]) paste();
			else {
				name[0] = 0;
				if (keyboard(t(S_FOLDER), name, sizeof name) && path_join(path, sizeof path, here, name) && io_mkdir(path) < 0) tell(t(S_FERR), C_RED);
			}
			folder_open();
		}
	}
}
