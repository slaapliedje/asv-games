/* sys/endian.h - the 68030 is big-endian: big-endian conversions are no-ops */
#ifndef _BSD_SYS_ENDIAN_H
#define _BSD_SYS_ENDIAN_H
#include <sys/types.h>
#define be16toh(x)	((u_int16_t)(x))
#define htobe16(x)	((u_int16_t)(x))
#define be32toh(x)	((u_int32_t)(x))
#define htobe32(x)	((u_int32_t)(x))
#define be64toh(x)	((u_int64_t)(x))
#define htobe64(x)	((u_int64_t)(x))
/* in-place forms, for data files kept big-endian */
#define BE16TOH(x)	((void)0)
#define BE32TOH(x)	((void)0)
#define BE64TOH(x)	((void)0)
#define HTOBE16(x)	((void)0)
#define HTOBE32(x)	((void)0)
#define HTOBE64(x)	((void)0)
#endif
