/* err.h - BSD's err(3) family, in bsdrt.c */
#ifndef _BSD_ERR_H
#define _BSD_ERR_H
void err(int, const char *, ...) __attribute__((__noreturn__));
void errx(int, const char *, ...) __attribute__((__noreturn__));
void warn(const char *, ...);
void warnx(const char *, ...);
#endif
