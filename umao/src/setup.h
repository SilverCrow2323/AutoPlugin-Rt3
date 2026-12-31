#ifndef SETUP_H
#define SETUP_H
enum { S_OK, S_ALREADY, S_NOCONFIG = -1, S_STRANGE = -2, S_BACKUP = -3, S_PLUGIN = -4, S_WRITE = -5, S_RESTORED = -6, S_BATTERY = -7 };
#define PLUGIN_SRC "ux0:app/SPDWUMA01/umabridge.skprx"
#define PLUGIN_DST "ur0:tai/umabridge.skprx"
int setup_installed(void); /* is it in the config that taiHEN reads? */
/* What came of the last game started from the app, read from what the plugin wrote after it */
enum { W_NONE, W_SHARED, W_HALF /* only its eboot */, W_BUSY /* an error */, W_GONE, W_UX0 /* no marker */, W_UNSEEN /* the plugin is on and saw nothing */, W_DEAD /* it never wrote that it is on */ };
#define LOG_FILE "ur0:data/umadiver/log-2.txt"
#define LAST_FILE "ur0:data/umadiver/last.txt"
void setup_started(const char *id);              /* just before the launch */
int setup_what(char id[12], char *lines, int size); /* and the last lines of the log */
int setup_told(int now);                         /* has the person been told already? now: yes, write it */
int setup_way(void);
int setup_way_set(int w);
int setup_alive(void);                           /* did the plugin write that it is on? */
int setup_proved(void);
void setup_works(const char *id); /* the person says that the game really started */    /* did a game already start from uma0 with it? */
int setup_old(void);       /* is the one that is there from another version of the app? */
int setup_update(void);    /* the new one in its place: the config does not change */
int setup_install(void);   /* there is no function that removes it */
char *config_add(const char *old, int n, int *len, int *already); /* the same text with one line more; 0 if it is not a config */
#endif
