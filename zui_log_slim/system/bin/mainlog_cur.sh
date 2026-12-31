#!/system/bin/sh
# Replaced by ZUI Log Slim (module id: zui_log_slim).
#
# Stock behaviour: spawned a permanent logcat writing main/system/crash/
# kernel buffers to /data/local/newlog/curlog/logcats/mainlog, which was
# never stopped. It wrote 4 MiB files continuously for the whole uptime.
#
# Why this script BLOCKS instead of exiting:
#   The init.rc service definition has neither 'oneshot' nor 'disabled':
#       service mainlog_cur /system/bin/mainlog_cur.sh
#           class main
#   A script that exits immediately is treated by init as a crashed
#   process, and init restarts it every ~5 seconds - roughly 17,000
#   restarts per day, each one adding kernel-log noise and process churn.
#   Sleeping here keeps the service in the 'running' state it expects, so
#   init never restarts it, and nothing is ever written to disk.
#
# This sleeps for a very long time; init kills it on 'stop' or shutdown.

SELF=${0##*/}
echo "zui_log_slim: $SELF neutralised (idle)" > /dev/kmsg 2>/dev/null

while true; do
  sleep 86400
done
