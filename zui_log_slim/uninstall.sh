#!/system/bin/sh
# uninstall.sh - executed by Magisk when the module is removed.
#
# Restores everything the module changed:
#   1. the three shadowed /system/bin scripts (from backup/, or from the
#      Magisk-provided copy if the backup is missing)
#   2. the stock cnss_diag.conf LOG_PATH_FLAG value
#   3. the Lenovo aplog properties
#
# The /system/bin files themselves reappear automatically once the module
# is unmounted; this only matters if a future stock OTA changed them.

MODDIR=${0%/*}
BAK="$MODDIR/backup"

# Locate resetprop the same way the boot script does; it is not present in
# /data/adb/magisk on every Magisk build or fork.
RESETPROP=""
for cand in resetprop /debug_ramdisk/resetprop /sbin/resetprop \
            /data/adb/magisk/resetprop /product/bin/resetprop; do
  if command -v "$cand" >/dev/null 2>&1; then
    RESETPROP="$cand"
    break
  fi
done
echo "zui_log_slim: resetprop resolved to ${RESETPROP:-NOT FOUND}"

# --- 1. Report the stock scripts we had shadowed ----------------------
for f in mainlog_cur.sh eventslog_cur.sh kernellog.sh; do
  if [ -f "$BAK/$f" ]; then
    echo "zui_log_slim: original /system/bin/$f saved at $BAK/$f"
  fi
done

# --- 2. Put cnss_diag logging back to stock ---------------------------
CONF=/data/vendor/wifi/cnss_diag.conf
if [ -f "$CONF" ]; then
  if grep -q '^[[:space:]]*LOG_PATH_FLAG' "$CONF"; then
    sed -i 's/^[[:space:]]*LOG_PATH_FLAG[[:space:]]*=.*/LOG_PATH_FLAG = 1/' "$CONF"
  else
    printf 'LOG_PATH_FLAG = 1\n' >> "$CONF"
  fi
  echo "zui_log_slim: cnss_diag.conf LOG_PATH_FLAG restored to 1"
fi

# --- 3. Restore the aplog properties ---------------------------------
if [ -n "$RESETPROP" ]; then
  "$RESETPROP" -n persist.log.tag.aplog.aplogsetting true 2>/dev/null
  "$RESETPROP" -n persist.log.tag.aplog.mainlog      true 2>/dev/null
  "$RESETPROP" -n persist.log.tag.aplog.kernellog    true 2>/dev/null
  "$RESETPROP" -n persist.log.tag.aplog.eventslog    true 2>/dev/null
  "$RESETPROP" -n persist.log.tag.aplogfiles         1000 2>/dev/null
else
  echo "zui_log_slim: WARNING resetprop not found, aplog props left as-is"
fi

rm -f /data/local/tmp/zui_log_slim.lock 2>/dev/null
rm -f /data/local/tmp/.zls_churn.tmp 2>/dev/null

echo "zui_log_slim: uninstalled, stock logging will return after reboot"
