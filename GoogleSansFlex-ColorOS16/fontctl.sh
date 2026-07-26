#!/system/bin/sh

MODDIR=${0%/*}
ACTIVE="$MODDIR/system/fonts"
DEFAULTS="$MODDIR/common"
STATE="$MODDIR/userdata"
UPLOAD="$STATE/upload.part"

mkdir -p "$STATE" "$ACTIVE"

font_magic() {
  od -An -tx1 -N4 "$1" 2>/dev/null | tr -d ' \n'
}

valid_font() {
  [ -s "$1" ] || return 1
  [ "$(wc -c < "$1")" -le 67108864 ] || return 1
  case "$(font_magic "$1")" in
    00010000|4f54544f) return 0 ;;
    *) return 1 ;;
  esac
}

decode_name() {
  printf '%s' "$1" | base64 -d 2>/dev/null | tr '\r\n|=' '   ' | cut -c1-100
}

fix_font() {
  chmod 0644 "$1"
  chown 0:0 "$1" 2>/dev/null
  chcon u:object_r:system_file:s0 "$1" 2>/dev/null
}

restore_english() {
  cp -f "$DEFAULTS/GoogleSansFlex.ttf" "$ACTIVE/GoogleSansFlex.ttf" || return 1
  fix_font "$ACTIVE/GoogleSansFlex.ttf"
  rm -f "$STATE/english.name"
}

restore_chinese() {
  for NAME in \
    PingFangSC-Thin.ttf \
    PingFangSC-Ultralight.ttf \
    PingFangSC-Light.ttf \
    PingFangSC-Regular.ttf \
    PingFangSC-Medium.ttf \
    PingFangSC-Semibold.ttf
  do
    cp -f "$DEFAULTS/$NAME" "$ACTIVE/$NAME" || return 1
    fix_font "$ACTIVE/$NAME"
  done
  rm -f "$STATE/chinese.name"
}

case "$1" in
  status)
    ENGLISH="Google Sans Flex"
    CHINESE="PingFang SC"
    [ -s "$STATE/english.name" ] && ENGLISH="$(cat "$STATE/english.name")"
    [ -s "$STATE/chinese.name" ] && CHINESE="$(cat "$STATE/chinese.name")"
    echo "english=$ENGLISH"
    echo "chinese=$CHINESE"
    [ -s "$STATE/english.name" ] && echo "custom_english=1" || echo "custom_english=0"
    [ -s "$STATE/chinese.name" ] && echo "custom_chinese=1" || echo "custom_chinese=0"
    echo "device=$(getprop ro.product.model)"
    echo "android=$(getprop ro.build.version.release)"
    echo "api=$(getprop ro.build.version.sdk)"
    MOUNTED="$(sed -n 's/^mounted_count=//p' "$MODDIR/font-mount.log" 2>/dev/null | tail -n 1)"
    FAILED="$(sed -n 's/^failed_count=//p' "$MODDIR/font-mount.log" 2>/dev/null | tail -n 1)"
    echo "mounted=${MOUNTED:-unknown}"
    echo "failed=${FAILED:-unknown}"
    echo "module=active"
    ;;
  apply)
    valid_font "$UPLOAD" || {
      echo "Invalid or oversized font file" >&2
      exit 2
    }
    DISPLAY_NAME="$(decode_name "$3")"
    [ -n "$DISPLAY_NAME" ] || DISPLAY_NAME="Custom font"
    case "$2" in
      english)
        cp -f "$UPLOAD" "$ACTIVE/GoogleSansFlex.ttf" || exit 3
        fix_font "$ACTIVE/GoogleSansFlex.ttf"
        printf '%s\n' "$DISPLAY_NAME" > "$STATE/english.name"
        ;;
      chinese)
        for NAME in \
          PingFangSC-Thin.ttf \
          PingFangSC-Ultralight.ttf \
          PingFangSC-Light.ttf \
          PingFangSC-Regular.ttf \
          PingFangSC-Medium.ttf \
          PingFangSC-Semibold.ttf
        do
          cp -f "$UPLOAD" "$ACTIVE/$NAME" || exit 3
          fix_font "$ACTIVE/$NAME"
        done
        printf '%s\n' "$DISPLAY_NAME" > "$STATE/chinese.name"
        ;;
      *) exit 4 ;;
    esac
    rm -f "$UPLOAD"
    sync
    echo "ok"
    ;;
  restore)
    case "$2" in
      english) restore_english || exit 3 ;;
      chinese) restore_chinese || exit 3 ;;
      all) restore_english && restore_chinese || exit 3 ;;
      *) exit 4 ;;
    esac
    rm -f "$UPLOAD"
    sync
    echo "ok"
    ;;
  reboot)
    sync
    reboot
    ;;
  *)
    echo "Usage: fontctl.sh {status|apply|restore|reboot}" >&2
    exit 1
    ;;
esac
