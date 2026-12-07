#!/bin/bash
# luabc.sh - nhdat with NetHack's Lua scripts precompiled to bytecode for the
# 68030 (build/nhdat).  NetHack otherwise parses each level script from source
# every time it makes a level, which is most of the cost on a TT.
#
# Lua writes bytecode in the byte order of the machine that runs luac, so a
# host luac is built from NetHack's own Lua with its dump code changed to
# write big-endian: multi-byte values are ints, Instructions, lua_Integers and
# lua_Numbers (all the same sizes on x86-64 Linux as on AMIX).  The header's
# test values (LUAC_INT, LUAC_INST, LUAC_NUM) are written the same way, so the
# 68030's loader refuses the file if anything here is wrong.
set -e
here=$(cd "$(dirname "$0")" && pwd)
src=$here/../upstream/nethack
b=$here/../build/luabc
rm -rf "$b"; mkdir -p "$b/lua" "$b/dat"
cp "$src"/nhlua/lua/src/*.[ch] "$b/lua/"
python3 - "$b/lua/ldump.c" <<'EOF'
import sys
p = sys.argv[1]; s = open(p).read()
def sub(old, new):
    global s
    assert s.count(old) == 1, old
    s = s.replace(old, new)
# every multi-byte value goes through dumpVector: swap each element
sub('#define dumpVector(D,v,n)\tdumpBlock(D,v,(n)*sizeof((v)[0]))',
    '#define dumpVector(D,v,n)\tdumpSwapped(D,v,(n),sizeof((v)[0]))')
sub('static void dumpAlign (DumpState *D, unsigned align) {', r'''/* big-endian dump for a 68030 (luabc.sh) */
static void dumpSwapped (DumpState *D, const void *b, size_t n, size_t sz) {
  const unsigned char *p = (const unsigned char *) b;
  unsigned char t[16];
  size_t i, k;
  if (sz == 1) { dumpBlock(D, b, n); return; }
  lua_assert(sz <= sizeof t);
  for (i = 0; i < n; i++, p += sz) {
    for (k = 0; k < sz; k++) t[k] = p[sz - 1 - k];
    dumpBlock(D, t, sz);
  }
}

static void dumpAlign (DumpState *D, unsigned align) {''')
# abslineinfo is an array of {int pc; int line;}: swap the ints, not the pair
sub('dumpVector(D, f->abslineinfo, cast_uint(n));',
    'dumpSwapped(D, f->abslineinfo, 2 * cast_uint(n), sizeof(int));')
open(p, 'w').write(s)
EOF
grep -q 'AbsLineInfo' "$b/lua/lobject.h" && grep -A3 'typedef struct AbsLineInfo' "$b/lua/lobject.h" | grep -q 'int line' ||
	{ echo "luabc.sh: AbsLineInfo is not two ints any more"; exit 1; }
cc -O2 -w -o "$b/luac" -DLUA_USE_LINUX $(ls "$b"/lua/*.c | grep -v '/lua\.c$') -lm
# nhdat: the same members in the same order, .lua ones compiled
(cd "$src/dat" && LC_ALL=C ../util/dlb tf nhdat) | grep -v '^Directory$' > "$b/members"
# (run in dat/ so a chunk's source name is just the script's name)
cd "$src/dat"
while read -r m; do
	case "$m" in
	*.lua) "$b/luac" -o "$b/dat/$m" "$m";;
	*) cp "$m" "$b/dat/$m";;
	esac
done < "$b/members"
cd "$here"
(cd "$b/dat" && LC_ALL=C "$src/util/dlb" cf ../nhdat $(cat ../members))
ls -l "$src/dat/nhdat" "$b/nhdat"
