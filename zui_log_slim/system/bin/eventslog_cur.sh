#!/system/bin/sh
# Replaced by ZUI Log Slim (module id: zui_log_slim).
#
# Stock behaviour: spawned a permanent logcat writing the events buffer to
# /data/local/newlog/curlog/logcats/events, which was never stopped.
#
# Why this script BLOCKS instead of exiting: see mainlog_cur.sh. The init
# service is neither 'oneshot' nor 'disabled', so an immediately-exiting
# script is treated as a crash and restarted roughly every 5 seconds.
# Sleeping keeps init satisfied and writes nothing to disk.

SELF=${0##*/}
echo "zui_log_slim: $SELF neutralised (idle)" > /dev/kmsg 2>/dev/null

while true; do
  sleep 86400
done
