#!/system/bin/sh
# Replaced by ZUI Log Slim (module id: zui_log_slim).
#
# Stock behaviour: spawned a permanent logcat writing main/system/crash/
# kernel buffers to /data/local/newlog/curlog/logcats/mainlog, which was
# never stopped. It wrote 4 MiB files continuously for the whole uptime.
#
# This no-op keeps the init service happy (the service definition itself
# cannot be edited, it is not flagged 'disabled') without touching disk.

SELF=${0##*/}
echo "zui_log_slim: $SELF suppressed" > /dev/kmsg 2>/dev/null
exit 0
