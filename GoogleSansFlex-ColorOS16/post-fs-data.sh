#!/system/bin/sh

MODDIR=${0%/*}

# KernelSU mounts modules after post-fs-data. Let post-mount handle its direct
# binds there; mounting critical font files before KernelSU's metamount stage
# can be overwritten or leave a partially mounted font set.
[ "$KSU" = "true" ] && exit 0

exec sh "$MODDIR/mount-fonts.sh" "post-fs-data"
