#!/sbin/sh
# phantasia (asv-games): its data files are binary, made on the machine by
# phantasia-setup at the first run, writable by every player
D=/var/opt/bsdgames/phantasia
if [ ! -f $D/monsters ]; then
	[ -d $D ] || mkdir -p $D
	(cd $D && /opt/bsdgames/lib/phantasia-setup -m /opt/bsdgames/share/phantasia/monsters.asc) || exit 1
	chmod 666 $D/*
fi
exec /opt/bsdgames/lib/phantasia "$@"
