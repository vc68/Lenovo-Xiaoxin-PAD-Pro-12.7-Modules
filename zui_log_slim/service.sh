#!/system/bin/sh
# late_start service stage: NON-BLOCKING, runs in parallel with boot.
# Safe to use setprop here (post-fs-data is the stage that deadlocks).

MODDIR=${0%/*}
LOGF="$MODDIR/boot.log"

echo "=== $(date) service start ===" >> "$LOGF" 2>/dev/null

# ---------------------------------------------------------------------
# 1. Re-assert the cnss_diag patch (covers the case where something
#    regenerated the file between post-fs-data and late_start).
# ---------------------------------------------------------------------
CONF=/data/vendor/wifi/cnss_diag.conf
if [ -f "$CONF" ]; then
  if grep -q '^[[:space:]]*LOG_PATH_FLAG' "$CONF"; then
    sed -i 's/^[[:space:]]*LOG_PATH_FLAG[[:space:]]*=.*/LOG_PATH_FLAG = 0/' "$CONF"
  else
    printf 'LOG_PATH_FLAG = 0\n' >> "$CONF"
  fi
fi

# ---------------------------------------------------------------------
# 2. Stop the property-gated aplog services.
#    mainlog_cur / eventslog_cur are NOT property gated, they are
#    neutralised by the no-op scripts in $MODDIR/system/bin instead.
# ---------------------------------------------------------------------
for svc in kernellog mainlog mainlog_big mainlog_mini \
           eventslog eventslog_big radiolog radiolog_big \
           performancelog closechatty; do
  stop "$svc" 2>/dev/null
done

echo "gated log services stopped" >> "$LOGF" 2>/dev/null

# ---------------------------------------------------------------------
# 3. Wait for boot, then do the one-off housekeeping.
# ---------------------------------------------------------------------
until [ "$(getprop sys.boot_completed)" = "1" ]; do
  sleep 5
done

echo "boot_completed at $(date)" >> "$LOGF" 2>/dev/null

# Guard: do not run a second instance if one is already working.
LOCK=/data/local/tmp/zui_log_slim.lock
if [ -f "$LOCK" ]; then
  echo "housekeeping already running (lock present), skip" >> "$LOGF" 2>/dev/null
  exit 0
fi
echo "$$" > "$LOCK"

# ---------------------------------------------------------------------
# 3a. Remove the log directories that Lenovo logging left behind.
#     Lenovo's own init.rc recreates these on every boot; the no-op
#     scripts above make sure nothing writes into them afterwards.
# ---------------------------------------------------------------------
rm -rf /data/local/newlog 2>/dev/null
rm -rf /data/vendor/wifi/wlan_logs 2>/dev/null

echo "log dirs cleaned" >> "$LOGF" 2>/dev/null

# ---------------------------------------------------------------------
# 3b. Reclaim the freed blocks and give f2fs a head start.
#
#     This does NOT defragment the filesystem. Only an offline
#     "fsck.f2fs -d" or a factory reset can rebuild segment allocation.
#     All this does is return the 800 MB of log blocks to the free pool,
#     so f2fs garbage collection is not starved while the user works.
# ---------------------------------------------------------------------
if command -v fstrim >/dev/null 2>&1; then
  fstrim -v /data >> "$LOGF" 2>&1
else
  echo "fstrim not available" >> "$LOGF" 2>/dev/null
fi

# ---------------------------------------------------------------------
# 3c. Best-effort, time limited churn so f2fs compacts dirty segments.
#
#     Writing a temp file forces allocation of new segments (which is
#     what makes GC run); deleting it returns them. This is a nudge, not
#     a defragmentation.
#
#     Constraints:
#       - only runs while the screen is off (user idle)
#       - 20 MiB steps, hard cap of 512 MiB
#       - aborts the moment the screen turns on
#       - temp file is removed on every exit path
# ---------------------------------------------------------------------
CHURN_FILE=/data/local/tmp/.zls_churn.tmp
CHURN_DONE=0
CHURN_MAX=512

while [ "$CHURN_DONE" -lt "$CHURN_MAX" ]; do
  SCR=$(dumpsys power 2>/dev/null | grep -m1 'mWakefulness=' | cut -d= -f2 | tr -d ' ')
  if [ "$SCR" != "Asleep" ]; then
    echo "churn stopped: screen is '$SCR' after ${CHURN_DONE}MiB" >> "$LOGF" 2>/dev/null
    break
  fi
  dd if=/dev/zero of="$CHURN_FILE" bs=1M count=20 conv=fsync >> "$LOGF" 2>&1
  CHURN_DONE=$((CHURN_DONE + 20))
  sleep 1
done

rm -f "$CHURN_FILE" 2>/dev/null
sync

echo "churn finished: ${CHURN_DONE}MiB written then removed" >> "$LOGF" 2>/dev/null
echo "free_segments = $(cat /sys/fs/f2fs/dm-13/free_segments 2>/dev/null)" >> "$LOGF" 2>/dev/null

rm -f "$LOCK" 2>/dev/null
echo "=== housekeeping done $(date) ===" >> "$LOGF" 2>/dev/null
