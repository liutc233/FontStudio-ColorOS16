#!/system/bin/sh

MODDIR=${0%/*}
MAP="$MODDIR/font-bind-map.txt"
LOG="$MODDIR/font-mount.log"

: > "$LOG"
echo "Font Studio v3.1" >> "$LOG"
echo "boot=$(date '+%Y-%m-%d %H:%M:%S')" >> "$LOG"

[ -s "$MAP" ] || {
  echo "bind_targets=0" >> "$LOG"
  exit 0
}

OK=0
FAIL=0
while IFS='|' read -r TARGET SOURCE; do
  [ -n "$TARGET" ] || continue
  [ -f "$TARGET" ] || {
    echo "missing: $TARGET" >> "$LOG"
    FAIL=$((FAIL + 1))
    continue
  }
  # Keep the proven v2 boot path for bundled defaults. The module's system
  # staging tree can be transformed by the root manager during magic-mount,
  # so it is only used when WebUI has explicitly installed a custom face.
  SOURCE_PATH="$MODDIR/common/$SOURCE"
  if [ "$SOURCE" = "GoogleSansFlex.ttf" ] &&
     [ -s "$MODDIR/userdata/english.name" ] &&
     [ -f "$MODDIR/system/fonts/$SOURCE" ]; then
    SOURCE_PATH="$MODDIR/system/fonts/$SOURCE"
  fi
  echo "source: $SOURCE_PATH" >> "$LOG"
  [ -f "$SOURCE_PATH" ] || {
    echo "source_missing: $SOURCE" >> "$LOG"
    FAIL=$((FAIL + 1))
    continue
  }

  if mount -o bind "$SOURCE_PATH" "$TARGET" 2>> "$LOG"; then
    echo "mounted: $TARGET <- $SOURCE" >> "$LOG"
    OK=$((OK + 1))
  else
    echo "mount_failed: $TARGET" >> "$LOG"
    FAIL=$((FAIL + 1))
  fi
done < "$MAP"

echo "mounted_count=$OK" >> "$LOG"
echo "failed_count=$FAIL" >> "$LOG"
