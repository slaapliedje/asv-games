/* bsdrt.c - what AMIX's libc lacks for the BSD games */
#include <string.h>
#include <stdarg.h>
#include <errno.h>
#include <stdio.h>
#include <stdlib.h>

static const char *progname = "bsdgames";
extern const char *getprogname(void);

static void vwarnc(int e, const char *fmt, va_list ap)
{
	fprintf(stderr, "%s: ", getprogname());
	if (fmt) vfprintf(stderr, fmt, ap);
	if (e >= 0) fprintf(stderr, "%s%s", fmt ? ": " : "", strerror(e));
	fputc('\n', stderr);
}
void warn(const char *fmt, ...) { va_list ap; int e = errno; va_start(ap, fmt); vwarnc(e, fmt, ap); va_end(ap); }
void warnx(const char *fmt, ...) { va_list ap; va_start(ap, fmt); vwarnc(-1, fmt, ap); va_end(ap); }
void err(int r, const char *fmt, ...) { va_list ap; int e = errno; va_start(ap, fmt); vwarnc(e, fmt, ap); va_end(ap); exit(r); }
void errx(int r, const char *fmt, ...) { va_list ap; va_start(ap, fmt); vwarnc(-1, fmt, ap); va_end(ap); exit(r); }

#include <fcntl.h>
#include <poll.h>
struct timespec { long tv_sec; long tv_nsec; };
int nanosleep(const struct timespec *t, struct timespec *rem)
{
	poll(0, 0, (int)(t->tv_sec * 1000 + t->tv_nsec / 1000000));
	if (rem) rem->tv_sec = rem->tv_nsec = 0;
	return 0;
}
#define LOCK_SH 1
#define LOCK_EX 2
#define LOCK_NB 4
#define LOCK_UN 8
int flock(int fd, int op)	/* whole-file fcntl locks */
{
	struct flock l;
	l.l_whence = 0; l.l_start = 0; l.l_len = 0;
	l.l_type = (op & LOCK_UN) ? F_UNLCK : (op & LOCK_EX) ? F_WRLCK : F_RDLCK;
	return fcntl(fd, (op & LOCK_NB) ? F_SETLK : F_SETLKW, &l);
}

#include <ctype.h>
#include <stdint.h>
#include <unistd.h>
#include <sys/types.h>
#include <sys/wait.h>
extern char *__progname;	/* progname_NAME.o, one per program */
const char *getprogname(void) { return __progname; }
/* random()/srandom() as glibc's (TYPE_3: x[i] = x[i-3] + x[i-31]), so the
 * same seed gives the same numbers as on Linux: adventure's data.c is
 * encrypted at build time against that sequence. */
long random(void);
static unsigned long rtab[34], *rf = &rtab[3], *rr = &rtab[0];
static int rseeded;
void srandom(unsigned seed)
{
	long w; int i;
	unsigned long *t = rtab;
	if (seed == 0) seed = 1;
	t[0] = seed;
	for (i = 1; i < 31; i++) {	/* 16807 * t[i-1] % 2147483647, Schrage */
		long hi = (long)t[i - 1] / 127773, lo = (long)t[i - 1] % 127773;
		w = 16807 * lo - 2836 * hi;
		if (w < 0) w += 2147483647;
		t[i] = w;
	}
	rf = &rtab[3]; rr = &rtab[0]; rseeded = 1;
	for (i = 0; i < 310; i++) (void)random();
}
long random(void)
{
	unsigned long r;
	if (!rseeded) srandom(1);
	*rf += *rr;
	r = (*rf >> 1) & 0x7fffffff;
	if (++rf >= &rtab[31]) { rf = rtab; ++rr; }
	else if (++rr >= &rtab[31]) rr = rtab;
	return (long)r;
}
int setregid(gid_t r, gid_t e)	/* the games use it to drop setgid */
{
	if (e != (gid_t)-1) return setgid(e);
	if (r != (gid_t)-1) return setgid(r);
	return 0;
}
int usleep(unsigned long us) { poll(0, 0, (int)(us / 1000)); return 0; }
uintmax_t strtoumax(const char *s, char **e, int b) { return strtoul(s, e, b); }
unsigned long ntohl(unsigned long x) { return x; }
unsigned long htonl(unsigned long x) { return x; }
int strcasecmp(const char *a, const char *b)
{
	int c, d;
	do { c = tolower((unsigned char)*a++); d = tolower((unsigned char)*b++); } while (c && c == d);
	return c - d;
}
int strncasecmp(const char *a, const char *b, size_t n)
{
	int c = 0, d = 0;
	while (n-- > 0) { c = tolower((unsigned char)*a++); d = tolower((unsigned char)*b++); if (!c || c != d) break; }
	return c - d;
}
char *rindex(const char *s, int c) { return strrchr(s, c); }
char *index(const char *s, int c) { return strchr(s, c); }
#undef isblank
int isblank(int c) { return c == ' ' || c == '\t'; }
double __floatundidf(unsigned long long u) { return (double)(unsigned long)(u >> 32) * 4294967296.0 + (double)(unsigned long)u; }
int yywrap(void) { return 1; }
pid_t wait3(int *st, int opt, void *ru) { return waitpid((pid_t)-1, st, opt); }
