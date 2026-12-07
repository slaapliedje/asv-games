#!/sbin/sh
# hack (asv-games): its score files must exist and be writable by every player
D=/var/opt/bsdgames/hack
for f in perm record; do
	[ -f $D/$f ] || { > $D/$f; chmod 666 $D/$f; }
done
exec /opt/bsdgames/lib/hack "$@"
