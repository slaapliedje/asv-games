/* bsdfix.h - forced ahead of every BSD games source, after ../common/nhfix.h:
 * what AMIX's SVR4.0 headers and libc lack for them (the calls in bsdrt.c). */
#ifndef BSDFIX_H
#define BSDFIX_H
#include <sys/cdefs.h>
#include <string.h>
#include <signal.h>
#include <fcntl.h>
#include <limits.h>
#include <stdint.h>
#include <termios.h>
#include <sys/uio.h>
#include <sys/ttydefaults.h>
#include <sys/endian.h>
#define BIG_ENDIAN	4321
#define LITTLE_ENDIAN	1234
#define BYTE_ORDER	BIG_ENDIAN
/* SVR4.0 has neither nanosleep nor flock (bsdrt.c) */
struct timespec { long tv_sec; long tv_nsec; };
int nanosleep(const struct timespec *, struct timespec *);
#define LOCK_SH 1
#define LOCK_EX 2
#define LOCK_NB 4
#define LOCK_UN 8
int flock(int, int);
int readv(int, const struct iovec *, int);
long random(void);
void srandom(unsigned);
int setregid(gid_t, gid_t);
int usleep(unsigned long);
int strcasecmp(const char *, const char *);
int strncasecmp(const char *, const char *, size_t);
unsigned long ntohl(unsigned long);
unsigned long htonl(unsigned long);
int isblank(int);
struct timeval;
int gettimeofday(struct timeval *, void *);
pid_t wait3(int *, int, void *);
uintmax_t strtoumax(const char *, char **, int);
int writev(int, const struct iovec *, int);
typedef unsigned char u_int8_t;
typedef unsigned short u_int16_t;
typedef unsigned int u_int32_t;
typedef unsigned long long u_int64_t;
#ifndef TRUE
#define TRUE 1
#define FALSE 0
#endif
#define INFTIM (-1)
#ifndef LINE_MAX
#define LINE_MAX 2048
#endif
/* hack has its own getdate(); SVR4's <time.h> declares one */
#define getdate bsd_getdate
typedef void (*sig_t)(int);
char *fgetln(FILE *, size_t *);
size_t strlcpy(char *, const char *, size_t);
const char *getprogname(void);
int getloadavg(double[], int);
#endif
