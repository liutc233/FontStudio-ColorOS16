#!/system/bin/sh

MODDIR=${0%/*}
STAGE="${1:-manual}"
MAP="$MODDIR/font-bind-map.txt"
LOG="$MODDIR/font-mount.log"
STATE="$MODDIR/userdata"
BOOT_ID="$(cat /proc/sys/kernel/random/boot_id 2>/dev/null)"
DONE="$STATE/mounted.boot"
MODE="$(cat "$MODDIR/mount-mode" 2>/dev/null)"

mkdir -p "$STATE"

if [ -n "$BOOT_ID" ] && [ "$(cat "$DONE" 2>/dev/null)" = "$BOOT_ID" ]; then
  exit 0
fi

: > "$LOG"
echo "Font Studio v3.1" >> "$LOG"
echo "stage=$STAGE" >> "$LOG"
echo "late_load=${KSU_LATE_LOAD:-0}" >> "$LOG"
echo "boot=$(date '+%Y-%m-%d %H:%M:%S')" >> "$LOG"

if [ "$MODE" = "overlay" ]; then
  echo "mount_mode=overlay" >> "$LOG"
  echo "mounted_count=0" >> "$LOG"
  echo "failed_count=0" >> "$LOG"
  [ -n "$BOOT_ID" ] && printf '%s\n' "$BOOT_ID" > "$DONE"
  exit 0
fi

[ -s "$MAP" ] || {
  echo "bind_targets=0" >> "$LOG"
  echo "mounted_count=0" >> "$LOG"
  echo "failed_count=1" >> "$LOG"
  exit 1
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

  SOURCE_PATH="$MODDIR/common/$SOURCE"
  case "$SOURCE" in
    GoogleSansFlex.ttf|GoogleSansFlex-W*.ttf)
      if [ -s "$STATE/english.name" ] &&
         [ -f "$MODDIR/system/fonts/GoogleSansFlex.ttf" ]; then
        SOURCE_PATH="$MODDIR/system/fonts/GoogleSansFlex.ttf"
      fi
      ;;
    PingFangSC-*.ttf)
      if [ -s "$STATE/chinese.name" ] &&
         [ -f "$MODDIR/system/fonts/$SOURCE" ]; then
        SOURCE_PATH="$MODDIR/system/fonts/$SOURCE"
      fi
      ;;
  esac

  [ -f "$SOURCE_PATH" ] || {
    echo "source_missing: $SOURCE" >> "$LOG"
    FAIL=$((FAIL + 1))
    continue
  }

  TARGET_LOWER="$(echo "$TARGET" | tr 'A-Z' 'a-z')"
  SOURCE_LOWER="$(echo "$SOURCE" | tr 'A-Z' 'a-z')"
  case "$TARGET_LOWER:$SOURCE_LOWER" in
    *.ttc:*.ttc|*.ttf:*.ttf|*.ttf:*.otf|*.otf:*.ttf|*.otf:*.otf) ;;
    *)
      echo "container_mismatch: $TARGET <- $SOURCE" >> "$LOG"
      FAIL=$((FAIL + 1))
      continue
      ;;
  esac

  if mount -o bind "$SOURCE_PATH" "$TARGET" 2>> "$LOG"; then
    if cmp -s "$SOURCE_PATH" "$TARGET"; then
      echo "verified: $TARGET <- $SOURCE" >> "$LOG"
      OK=$((OK + 1))
    else
      echo "verify_failed: $TARGET" >> "$LOG"
      FAIL=$((FAIL + 1))
    fi
  else
    echo "mount_failed: $TARGET" >> "$LOG"
    FAIL=$((FAIL + 1))
  fi
done < "$MAP"

echo "mounted_count=$OK" >> "$LOG"
echo "failed_count=$FAIL" >> "$LOG"

if [ "$OK" -gt 0 ]; then
  [ -n "$BOOT_ID" ] && printf '%s\n' "$BOOT_ID" > "$DONE"
  exit 0
fi

exit 1
