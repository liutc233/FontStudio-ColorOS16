#!/system/bin/sh

MODDIR=${0%/*}

# Fallback for managers that skip early hooks. A successful earlier stage is
# detected by mount-fonts.sh and will make this call a no-op.
sleep 5
exec sh "$MODDIR/mount-fonts.sh" "service"
