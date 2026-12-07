#!/bin/bash
# build.sh [GAME...] - the BSD games (Debian's bsdgames 2.17) as static AMIX
# programs, cross-built on the PC.  ../fetch.sh has configured and built them
# natively first: that gives the generated sources (adventure's data.c, atc's
# grammar, hack's onames.h) and pathnames.h with the /opt/bsdgames paths.
# Objects and libraries per program come from bsdgames' own exec.objs and
# exec.libs; compile flags per game from its Makefrag (GAME_DEFS).
set -e
here=$(cd "$(dirname "$0")" && pwd)
C=$here/../common
. "$C/env.sh"
src=$here/../upstream/bsdgames
obj=$here/../build/bsdgames-obj; out=$here/../build/bsdgames
rm -rf "$obj"; mkdir -p "$obj" "$out"	# no header dependencies: always from clean
CURSES=$ASV_CROSS/m68k-cbm-sysv4/sysroot/usr/ccs/lib/libcurses.a
CF="-m68030 -m68881 ${OPT:--O1} -fomit-frame-pointer -std=gnu89 -include $C/nhfix.h -include $here/bsdfix.h \
 -I$here/include -I$C/include -DAMIX_ASV -w \
 -Wno-implicit-int -Wno-implicit-function-declaration -Wno-return-type \
 -Wno-return-mismatch -Wno-int-conversion -Wno-incompatible-pointer-types"
# WARN=1: show the implicit declarations (a call to an undeclared function
# returning something other than int reads the wrong register)
[ -z "$WARN" ] || CF=$(echo "$CF" | sed -e 's/ -w / /' -e 's/-Wno-implicit-function-declaration/-Wimplicit-function-declaration/')
# the programs: exec.objs entries (continuation lines joined), less the
# host-only generators and what is not built
progs=$(sed -e ':a' -e '/\\$/N; s/\\\n//; ta' "$src/exec.objs" | grep -v '^#' | grep -v '^$' |
	awk '{print $1}' | grep -v -x -E 'adventure/setup|hack/makedefs|monop/initdeck|boggle/mkdict/mkdict|boggle/mkindex/mkindex|banner|dab|dm|factor|fortune/.*|hunt/.*')
built=" $(sed -n 's/^BUILDDIRS := //p' "$src/Makeconfig") "
p2=; for p in $progs; do case "$built" in *" ${p%%/*} "*) p2="$p2 $p";; esac; done; progs=$p2
[ $# -eq 0 ] || progs="$*"
objs_of() { sed -e ':a' -e '/\\$/N; s/\\\n//; ta' "$src/exec.objs" | awk -v p="$1" '$1==p {for(i=2;i<=NF;i++) print $i}'; }
libs_of() { awk -v p="$1" '$1==p {for(i=2;i<=NF;i++) print $i}' "$src/exec.libs" |
	sed -e "s#\$(NCURSES_LIB)#$CURSES#" -e 's#\$(LEX_LIB)##' -e 's#\$(OPENSSL_LIB)##'; }
defs_of() {	# DIR_DEFS for a source directory, as bsdgames' own make expands it
	local v=$(echo "$1" | tr / _)
	[ -f "$src/$1/Makefrag" ] || return 0
	printf 'include %s/Makeconfig\ninclude %s/%s/Makefrag\n$(info $(%s_DEFS))\nall: ;\n' "$src" "$src" "$1" "$v" |
		make -s -C "$src" -f - all 2>/dev/null; }
{
	echo "CC=$NHCC"; echo "CF=$CF"; echo "O=$obj"
	all=
	for p in $progs; do
		d=$(dirname "$p"); [ "$d" = . ] && d=$p
		g=${p%%/*}
		list=
		for o in $(objs_of "$p" | grep -v -x lib/getprogname.o); do
			case $o in */*) s=$src/${o%.o}.c;; *) s=$src/$d/${o%.o}.c;; esac
			[ -f "$s" ] || { echo "no source $s" >&2; exit 1; }
			t=$(echo "${s#$src/}" | tr / _); t=${t%.c}.o
			list="$list \$(O)/$t"
			sdir=$(dirname "$s"); defs=$(defs_of "${sdir#$src/}")
			inc=$(find "$src/$g" -type d -printf ' -I%p')
			printf '$(O)/%s: %s %s\n\t@echo %s; $(CC) $(CF) -I%s%s %s -c %s -o $@\n' "$t" "$s" "$here/bsdfix.h" "$t" "$sdir" "$inc" "$defs" "$s"
		done
		n=$(basename "$p")
		echo "char *__progname = \"$n\";" > "$obj/progname_$n.c"
		printf '$(O)/progname_%s.o: $(O)/progname_%s.c\n\t$(CC) -c $< -o $@\n' "$n" "$n"
		list="$list \$(O)/progname_$n.o"
		printf '%s/%s:%s $(O)/rt.o $(O)/sysv_rt.o $(O)/bsdrt.o\n\t@echo LINK %s; %s -o $@.sym %s $(O)/rt.o $(O)/sysv_rt.o $(O)/bsdrt.o %s -lm > $@.link.log 2>&1 && cp $@.sym $@ && %s $@\n' \
			"$out" "$n" "$list" "$n" "$NHLD" "$list" "$(libs_of "$p" | tr "\n" " ")" "$NHSTRIP"
		all="$all $out/$n"
	done
	printf '$(O)/rt.o: %s\n\t$(CC) -m68030 -m68881 -O2 -std=gnu99 -c %s -o $@\n' "$C/rt.c" "$C/rt.c"
	printf '$(O)/bsdrt.o: %s\n\t$(CC) -m68030 -m68881 -O1 -std=gnu99 -include %s -c %s -o $@\n' "$here/bsdrt.c" "$C/nhfix.h" "$here/bsdrt.c"
	printf '$(O)/sysv_rt.o: %s\n\t$(CC) -m68030 -m68881 -O2 -std=gnu99 -c %s -o $@\n' "$MANX/os/sysv4/sysv_rt.c" "$MANX/os/sysv4/sysv_rt.c"
	echo "all: $all"
} > "$obj/Makefile"
make -k -j"$(nproc)" -f "$obj/Makefile" all > "$out.build.log" 2>&1 || { echo "build errors: see $out.build.log"; exit 1; }
ls "$out" | grep -v -e '\.sym$' -e '\.log$' | tr '\n' ' '; echo
