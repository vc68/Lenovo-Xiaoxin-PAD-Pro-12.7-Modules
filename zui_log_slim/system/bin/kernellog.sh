#!/system/bin/sh
# Replaced by ZUI Log Slim (module id: zui_log_slim).
#
# Stock behaviour: dumped dmesg into /data/local/newlog/aplog/kernellog
# with 100 MiB rotation and up to 20 archives, i.e. up to 2 GiB of kernel
# log on the userdata partition.
#
# On a stock user build this service is normally gated off by
# persist.log.tag.aplog.aplogsetting, but it is re-armed whenever the
# Lenovo logging app sets that property.
#
# This script blocks rather than exiting: the service is 'oneshot', so
# exiting would not cause a restart loop, but staying alive guarantees
# init cannot re-trigger it while the module is active. No disk writes.

SELF=${0##*/}
echo "zui_log_slim: $SELF neutralised (idle)" > /dev/kmsg 2>/dev/null

while true; do
  sleep 86400
done
