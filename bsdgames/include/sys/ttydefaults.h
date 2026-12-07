/* sys/ttydefaults.h - AMIX has none; CTRL() is what the games want */
#ifndef CTRL
#define CTRL(x)	((x) & 037)
#endif
#ifndef OXTABS
#define OXTABS	XTABS
#endif
