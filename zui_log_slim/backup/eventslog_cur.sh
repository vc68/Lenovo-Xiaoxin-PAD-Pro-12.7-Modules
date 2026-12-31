#!/system/bin/sh
# Replaced by ZUI Log Slim (module id: zui_log_slim).
#
# Stock behaviour: spawned a permanent logcat writing the events buffer to
# /data/local/newlog/curlog/logcats/events, which was never stopped.
#
# This no-op keeps the init service happy without touching disk.

SELF=${0##*/}
echo "zui_log_slim: $SELF suppressed" > /dev/kmsg 2>/dev/null
exit 0
