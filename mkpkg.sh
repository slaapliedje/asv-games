#!/bin/bash
# mkpkg.sh [nethack] [ttycity] [vtcity] [bsdgames] - build and write dist/NAME-VERSION.pkg,
# SVR4 package datastreams for `pkgadd -d FILE`.  Needs ./fetch.sh run first.
set -e
here=$(cd "$(dirname "$0")" && pwd); cd "$here"
[ $# -gt 0 ] || set -- nethack ttycity vtcity bsdgames
mkdir -p dist build
U=upstream; B=build
info() {	# info PKGINFO VERSION -> build/pkginfo.NAME
	{ cat "$1"; echo "VERSION=$2"; echo "PSTAMP=asv-games-$(git rev-parse --short HEAD 2>/dev/null || echo local)"; } > "$3"
}
for p in "$@"; do case $p in
nethack)
	[ -f $B/xpm/libXpm.a ] || bash nethack/build-xpm.sh
	bash nethack/luabc.sh
	bash nethack/build.sh x11
	v=5.0.1wip.$(git -C $U/nethack rev-parse --short=7 HEAD)
	info nethack/pkginfo "$v" $B/pkginfo.nethack
	sed -e 's/^WIZARDS=.*/WIZARDS=root/' -e '/^GDBPATH=/d' -e '/^GREPPATH=/d' -e '/^PANICTRACE_/d' $U/nethack/sys/unix/sysconf > $B/sysconf
	# the numeric keypad (and, in X, the arrow keys) moves; ~/.nethackrc can
	# say OPTIONS=!number_pad for the vi keys
	echo 'OPTIONS=number_pad:1' >> $B/sysconf
	# the X11 port reads its tiles from the BMP (the hints build x11tiles, an
	# XPM); the tombstone's Times font is not on every X server; "Dark cyan"
	# is not in X11R4's rgb.txt, which ASV's X servers read
	sed -e 's/^NetHack.tile_file: .*/NetHack.tile_file: nhtiles.bmp/' \
	    -e 's/^\(NetHack\*text\*rip\*font:  *\).*/\1fixed/' \
	    -e 's/^\(NetHack\*map\*cyan:  *\)Dark cyan/\1#008b8b/' $U/nethack/dat/NetHack.ad > $B/NetHack.ad
	L=/opt/nethack/lib D=$U/nethack/dat
	python3 tools/asvpkg.py dist/nethack-$v.pkg $B/pkginfo.nethack \
	    /opt/nethack/bin/nethack=nethack/nethack.sh:0755 \
	    /usr/bin/nethack=@/opt/nethack/bin/nethack \
	    $L/nethack=$B/nethack-x11:0755 \
	    $L/nhdat=$B/luabc/nhdat:0644 $L/license=$D/license:0644 $L/symbols=$D/symbols:0644 \
	    $L/sysconf=$B/sysconf:0644 $L/NetHack=$B/NetHack.ad:0644 \
	    $L/nhtiles.bmp=$D/nhtiles.bmp:0644 $L/rip.xpm=$D/rip.xpm:0644 \
	    $L/pet_mark.xbm=$D/pet_mark.xbm:0644 $L/pilemark.xbm=$D/pilemark.xbm:0644 \
	    /opt/nethack/doc/README=nethack/README:0644 \
	    /opt/nethack/doc/Guidebook.txt=$U/nethack/doc/Guidebook.txt:0644 \
	    /opt/nethack/doc/license=$D/license:0644 \
	    /etc/X11/ttpanel.d/=:0755 /etc/X11/ttpanel.d/games.nethack=common/panel/games.nethack:0644 \
	    /var/opt/nethack/=:1777 /var/opt/nethack/save/=:1777
	;;
ttycity|vtcity)
	bash city/build.sh $p
	v=$(git -C $U/$p log -1 --format=%cd --date=format:%Y.%m.%d).$(git -C $U/$p rev-parse --short=7 HEAD)
	info city/pkginfo.$p "$v" $B/pkginfo.$p
	args=()
	for f in $U/$p/cities/*; do args+=("/opt/$p/share/cities/$(basename "$f")=$f:0644"); done
	if [ $p = ttycity ]; then
		args+=("/opt/$p/share/terminfo/x/xterm-color=city/xterm-color:0644" "/opt/$p/doc/xterm-color.ti=city/xterm-color.ti:0644")
	fi
	python3 tools/asvpkg.py dist/$p-$v.pkg $B/pkginfo.$p \
	    /opt/$p/bin/$p=city/$p.sh:0755 /usr/bin/$p=@/opt/$p/bin/$p \
	    /opt/$p/lib/$p=$B/$p:0755 \
	    /opt/$p/doc/README=city/README.$p:0644 /opt/$p/doc/LICENSE=$U/$p/LICENSE:0644 \
	    /etc/X11/ttpanel.d/=:0755 /etc/X11/ttpanel.d/games.$p=common/panel/games.$p:0644 \
	    "${args[@]}"
	;;
bsdgames)
	bash bsdgames/build.sh
	v=2.17-35
	info bsdgames/pkginfo "$v" $B/pkginfo.bsdgames
	H=$U/bsdgames/hostinst/opt/bsdgames O=/opt/bsdgames
	args=()
	for f in $B/bsdgames/*; do
		n=$(basename "$f"); case $n in *.sym|*.log) continue;; esac
		case $n in
		fish) t=go-fish;; tetris) t=tetris-bsd;; setup) args+=("$O/lib/phantasia-setup=$f:0755"); continue;;
		phantasia) args+=("$O/lib/phantasia=$f:0755" "$O/bin/phantasia=bsdgames/phantasia.sh:0755"); t=;;
		hack) args+=("$O/lib/hack=$f:0755" "$O/bin/hack=bsdgames/hack.sh:0755"); t=;;
		*) t=$n;;
		esac
		[ -z "$t" ] || args+=("$O/bin/$t=$f:0755")
	done
	for n in wargames wtf rot13; do args+=("$O/bin/$n=$H/bin/$n:0755"); done
	# /usr/bin links, but not over a command ASV has (random)
	for t in $(ls $H/bin; echo phantasia; echo hack | grep -v -x -F -f <(ls $H/bin)); do
		case $t in random|dab|countmail) continue;; esac
		args+=("/usr/bin/$t=@$O/bin/$t")
	done
	while read -r f; do args+=("$O/share/${f#$H/share/}=$f:0644"); done < <(find $H/share -type f | sort)
	W=$U/dl-words/x/usr/share
	args+=("$O/share/words=$W/dict/american-english:0644" "$O/doc/COPYING.words=$W/doc/wamerican/copyright:0644")
	args+=("$O/share/phantasia/monsters.asc=$U/bsdgames/phantasia/monsters.asc:0644")
	for f in $H/man/man6/*.6; do case $f in */dab.6) continue;; esac; args+=("$O/man/man6/$(basename "$f")=$(readlink -f "$f"):0644"); done
	args+=("$O/doc/trek.me=$H/doc/trek.me:0644" "$O/doc/README=bsdgames/README:0644" "$O/doc/COPYING=$U/bsdgames/COPYING:0644")
	python3 tools/asvpkg.py dist/bsdgames-$v.pkg $B/pkginfo.bsdgames "${args[@]}" \
	    /etc/X11/ttpanel.d/=:0755 /etc/X11/ttpanel.d/games.bsdgames=common/panel/games.bsdgames:0644 \
	    /var/opt/bsdgames/=:1777 /var/opt/bsdgames/hack/=:1777 /var/opt/bsdgames/phantasia/=:1777
	;;
*) echo "unknown: $p" >&2; exit 1;;
esac; done
ls -l dist
