/* termcap.h - the termcap calls of AMIX's curses library */
#ifndef _BSD_TERMCAP_H
#define _BSD_TERMCAP_H
extern char PC, *BC, *UP;
extern short ospeed;
int tgetent(char *, const char *);
int tgetflag(const char *);
int tgetnum(const char *);
char *tgetstr(const char *, char **);
char *tgoto(char *, int, int);
int tputs(const char *, int, int (*)(int));
#endif
