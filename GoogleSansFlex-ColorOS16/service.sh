#!/system/bin/sh

MODDIR=${0%/*}

# Fallback for managers that skip early hooks. A successful earlier stage is
# detected by mount-fonts.sh and will make this call a no-op.
sleep 5
sh "$MODDIR/mount-fonts.sh" "service"

# Bootloop guard: direct font targets are deliberately limited to TTF/OTF,
# but a vendor parser can still reject an unexpected variable-font axis. If
# Android cannot finish booting within four minutes, disable this module and
# reboot once so the next boot uses the stock fonts.
MODE="$(cat "$MODDIR/mount-mode" 2>/dev/null)"
case "$MODE" in
  direct|hybrid-direct) ;;
  *) exit 0 ;;
esac

COUNT=0
while [ "$COUNT" -lt 120 ]; do
  [ "$(getprop sys.boot_completed)" = "1" ] && exit 0
  sleep 2
  COUNT=$((COUNT + 1))
done

echo "watchdog=boot_timeout_module_disabled" >> "$MODDIR/font-mount.log"
touch "$MODDIR/disable"
sync
reboot
