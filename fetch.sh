#!/bin/bash
# fetch.sh - the upstream sources at the commits these ports were made from,
# into upstream/, with the patches applied, and NetHack built once natively
# (its data files, date.h and tile.c come from a host build).
set -e
here=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$here/upstream"; cd "$here/upstream"
get() {	# get DIR URL COMMIT [PATCH]
	if [ ! -d "$1/.git" ]; then
		git init -q "$1"
		git -C "$1" fetch -q --depth 1 "$2" "$3"
		git -C "$1" checkout -q FETCH_HEAD
		[ -z "$4" ] || git -C "$1" apply "$4"
	fi
}
get nethack https://github.com/NetHack/NetHack.git a0db7a140893677091f161391b018aef7e542d55 "$here/nethack/nethack-asv.patch"
get ttycity https://github.com/tenox7/ttycity.git fd843137beaa7fc2ae7cc31b6c1e5a17f21e97d8 "$here/city/ttycity-svr4-curses.patch"
get vtcity  https://github.com/tenox7/vtcity.git  9aa2e9965f62851b4ab5f3d51202a97efcc9d3c7
if [ ! -d xpm-3.4k ]; then
	for u in https://archive.debian.org/debian/pool/main/x/xpm/xpm_3.4k.orig.tar.gz \
	         https://snapshot.debian.org/archive/debian/20050312T000000Z/pool/main/x/xpm/xpm_3.4k.orig.tar.gz; do
		curl -sfL -m 90 -o xpm-3.4k.tar.gz "$u" && break
	done
	mkdir x && tar xzf xpm-3.4k.tar.gz -C x && mv x/* xpm-3.4k && rmdir x
fi
# the BSD games: Debian's bsdgames 2.17 (the orig tarball and Debian's patches),
# our patch, then configured and built natively once: that gives the generated
# sources and data files, and `make install` stages the data in hostinst/
# the word list for hangman and boggle: Debian's wamerican (SCOWL)
if [ ! -f dl-words/x/usr/share/dict/american-english ]; then
	mkdir -p dl-words/x
	curl -sfL -m 120 -o dl-words/wamerican_2020.12.07-4_all.deb https://deb.debian.org/debian/pool/main/s/scowl/wamerican_2020.12.07-4_all.deb
	echo '3b66a8174e8577767aec4c08b8742a2a7551f3a938da351d9aaef13ff0587f1e  dl-words/wamerican_2020.12.07-4_all.deb' | sha256sum -c --quiet
	(cd dl-words/x && ar x ../wamerican_2020.12.07-4_all.deb && tar xf data.tar.*)
fi
if [ ! -f bsdgames/hostinst/opt/bsdgames/share/monop-cards.pck ]; then
	D=https://deb.debian.org/debian/pool/main/b/bsdgames
	mkdir -p dl-bsdgames
	for f in bsdgames_2.17.orig.tar.gz bsdgames_2.17-35.debian.tar.xz; do
		[ -f dl-bsdgames/$f ] || curl -sfL -m 120 -o dl-bsdgames/$f $D/$f
	done
	(cd dl-bsdgames && sha256sum -c --quiet) <<'SUMS'
066f924aef6c1c5ea946f588e36f303021f5dfc093944738f025d8edbc6fff60  bsdgames_2.17.orig.tar.gz
80be130b0a12b69e53f6dbc15b0dad7ffc4ffd2e7e2944aecd7f35bd64899c54  bsdgames_2.17-35.debian.tar.xz
SUMS
	rm -rf bsdgames; mkdir bsdgames
	tar xzf dl-bsdgames/bsdgames_2.17.orig.tar.gz -C bsdgames --strip-components=1
	tar xJf dl-bsdgames/bsdgames_2.17-35.debian.tar.xz -C bsdgames
	(cd bsdgames && while read p; do case "$p" in ''|\#*) continue;; esac; patch -s -p1 < debian/patches/$p; done < debian/patches/series
	 patch -s -p1 < "$here/bsdgames/bsdgames-asv.patch"
	 cp "$here/bsdgames/config.params" . && ./configure && make -j"$(nproc)" && make install) > bsdgames-host-build.log 2>&1 ||
		{ echo "bsdgames host build failed: see upstream/bsdgames-host-build.log"; exit 1; }
fi
if [ ! -f nethack/dat/nhdat ]; then
	(cd nethack/sys/unix && sh setup.sh hints/linux.501)
	(cd nethack && make -j"$(nproc)" WANT_WIN_TTY=1 WANT_WIN_X11=1 all && make nhtiles.bmp) > nethack-host-build.log 2>&1 ||
		{ echo "NetHack host build failed: see upstream/nethack-host-build.log"; exit 1; }
fi
ls nethack/dat/nhdat nethack/dat/nhtiles.bmp nethack/src/tile.c nethack/include/date.h
