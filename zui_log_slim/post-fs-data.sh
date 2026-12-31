#!/system/bin/sh
# post-fs-data stage: BLOCKING, runs after /data is mounted, before zygote.
# This is the earliest point where /data/vendor/wifi exists.
#
# CRITICAL: setprop would deadlock the boot process in this stage.
# Always use resetprop -n instead.
#
# Keep this script short and non-blocking-ish; the boot waits for it.

MODDIR=${0%/*}
LOGF="$MODDIR/boot.log"

# ---------------------------------------------------------------------
# Locate resetprop.
#
# On some Magisk builds (and on forks such as the zygisksu setups) the
# utility is NOT in /data/adb/magisk. It lives in Magisk's ramdisk tmpfs,
# which is /debug_ramdisk on Android 11+ and /sbin on older releases.
# Do not hardcode a single path: probe in order of preference.
# ---------------------------------------------------------------------
RESETPROP=""
for cand in resetprop /debug_ramdisk/resetprop /sbin/resetprop \
            /data/adb/magisk/resetprop /product/bin/resetprop; do
  if command -v "$cand" >/dev/null 2>&1; then
    RESETPROP="$cand"
    break
  fi
done

rp() {
  [ -n "$RESETPROP" ] || return 1
  "$RESETPROP" "$@"
}

{
  echo "=== $(date) post-fs-data ==="
  echo "resetprop resolved to: ${RESETPROP:-NOT FOUND}"
} >> "$LOGF" 2>/dev/null

# ---------------------------------------------------------------------
# 1. Qualcomm cnss_diag: stop WiFi driver/firmware logs from hitting disk
# ---------------------------------------------------------------------
# cnss_diag.conf keeps LOG_STORAGE_PATH and LOG_PATH_FLAG. With
# LOG_PATH_FLAG = 0 the daemon runs normally (WiFi unaffected) but does
# not open any log file under /data/vendor/wifi/wlan_logs.
#
# The daemon is a oneshot init service that reads this file at start, so
# the change must land before "on property:vold.decrypt=trigger_restart_framework"
# starts vendor.cnss_diag - post-fs-data satisfies that.
CONF=/data/vendor/wifi/cnss_diag.conf
CONF_DIR=/data/vendor/wifi

if [ -f "$CONF" ]; then
  if grep -q '^[[:space:]]*LOG_PATH_FLAG' "$CONF"; then
    sed -i 's/^[[:space:]]*LOG_PATH_FLAG[[:space:]]*=.*/LOG_PATH_FLAG = 0/' "$CONF"
  else
    printf 'LOG_PATH_FLAG = 0\n' >> "$CONF"
  fi
  echo "cnss_diag.conf patched -> $(grep '^LOG_PATH_FLAG' "$CONF" 2>/dev/null)" >> "$LOGF" 2>/dev/null
elif [ -d "$CONF_DIR" ]; then
  # Config absent (e.g. after a factory reset): create it ourselves.
  # Values mirror the stock file, with logging disabled.
  cat > "$CONF" <<'EOF'
LOG_PATH_FLAG = 0
MAX_LOG_FILE_SIZE = 30
MAX_ARCHIVES = 2
MAX_PKTLOG_ARCHIVES = 4
LOG_STORAGE_PATH = /data/vendor/wifi/wlan_logs/
AVAILABLE_MEMORY_THRESHOLD = 100
MAX_LOG_BUFFER = 2
MAX_PKTLOG_BUFFER = 10
HOST_LOG_FILE = /data/vendor/wifi/wlan_logs/buffered_cnsshost_log.txt
FIRMWARE_LOG_FILE = /data/vendor/wifi/wlan_logs/buffered_cnssfw_log.txt
ENABLE_FLUSH_LOG = 0
REAL_TIME_WRITE = 0
EOF
  chown system:system "$CONF" 2>/dev/null
  chmod 0600 "$CONF" 2>/dev/null
  echo "cnss_diag.conf created (logging off)" >> "$LOGF" 2>/dev/null
else
  echo "cnss_diag.conf skipped: $CONF_DIR missing" >> "$LOGF" 2>/dev/null
fi

# ---------------------------------------------------------------------
# 2. Lenovo aplog master switch.
#
# IMPORTANT: setprop deadlocks the boot process in this stage, so
# resetprop -n must be used instead. resetprop -n skips the property
# service and writes straight to the property area, which is safe here.
# ---------------------------------------------------------------------
rp -n persist.log.tag.aplog.aplogsetting false
rp -n persist.log.tag.aplog.mainlog      false
rp -n persist.log.tag.aplog.kernellog    false
rp -n persist.log.tag.aplog.eventslog    false
rp -n persist.log.tag.aplog.radiolog     false
rp -n persist.log.tag.aplogfiles         0

echo "aplog props reset (resetprop=$RESETPROP)" >> "$LOGF" 2>/dev/null
