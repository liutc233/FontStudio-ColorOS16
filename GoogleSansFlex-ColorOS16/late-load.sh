#!/system/bin/sh

MODDIR=${0%/*}
exec sh "$MODDIR/mount-fonts.sh" "late-load"
