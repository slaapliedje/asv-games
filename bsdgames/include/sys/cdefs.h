/* sys/cdefs.h - the BSD macros the games use; AMIX has no such header */
#ifndef _BSD_SYS_CDEFS_H
#define _BSD_SYS_CDEFS_H
#define __RCSID(arg)	static const char rcsid[] __attribute__((__unused__)) = arg
#define __COPYRIGHT(arg) static const char copyright[] __attribute__((__unused__)) = arg
#define __dead		__attribute__((__noreturn__))
#define __P(x)		x
#define __BEGIN_DECLS
#define __END_DECLS
#define __attribute_format_arg__(x)
#endif
