#!/system/bin/sh

ui_print "************************************"
ui_print " Font Studio v3.1 "
ui_print "************************************"
ui_print "- Device: $(getprop ro.product.manufacturer) $(getprop ro.product.model)"
ui_print "- Android API: $API"

COMMON="$MODPATH/common"
SYSTEM_FONTS="$MODPATH/system/fonts"
SYSTEM_ETC="$MODPATH/system/etc"
SYSTEM_XML="/system/etc/fonts.xml"
PATCHED_XML="$SYSTEM_ETC/fonts.xml"
BIND_MAP="$MODPATH/font-bind-map.txt"

required_files="
GoogleSansFlex.ttf
PingFangSC-Thin.ttf
PingFangSC-Ultralight.ttf
PingFangSC-Light.ttf
PingFangSC-Regular.ttf
PingFangSC-Medium.ttf
PingFangSC-Semibold.ttf
english-family.xml
pingfang-fallback.xml
patch-fonts.awk
"

for NAME in $required_files; do
  [ -s "$COMMON/$NAME" ] || abort "! Missing module asset: $NAME"
done

[ -s "$SYSTEM_XML" ] || abort "! Cannot read $SYSTEM_XML"

mkdir -p "$SYSTEM_FONTS" "$SYSTEM_ETC"

for NAME in \
  GoogleSansFlex.ttf \
  PingFangSC-Thin.ttf \
  PingFangSC-Ultralight.ttf \
  PingFangSC-Light.ttf \
  PingFangSC-Regular.ttf \
  PingFangSC-Medium.ttf \
  PingFangSC-Semibold.ttf
do
  cp -f "$COMMON/$NAME" "$SYSTEM_FONTS/$NAME" ||
    abort "! Failed to stage $NAME"
done

awk \
  -v english="$COMMON/english-family.xml" \
  -v cjk="$COMMON/pingfang-fallback.xml" \
  -f "$COMMON/patch-fonts.awk" \
  "$SYSTEM_XML" > "$PATCHED_XML"

[ "$?" -eq 0 ] || abort "! Failed to patch Android fonts.xml"
grep -q 'GoogleSansFlex.ttf' "$PATCHED_XML" ||
  abort "! Google Sans mapping was not written"
grep -q 'PingFangSC-Regular.ttf' "$PATCHED_XML" ||
  abort "! PingFang SC fallback was not written"

# Build an early-boot bind list for OEM faces. ColorOS commonly keeps the
# active OPlus/OPPO face under /my_product/fonts, which the v1 module missed.
: > "$BIND_MAP"
FOUND_NAMES="$TMPDIR/active-sans-fonts.txt"
: > "$FOUND_NAMES"

for CFG in \
  /system/etc/fonts.xml \
  /system/etc/fonts_customization.xml \
  /product/etc/fonts_customization.xml \
  /system_ext/etc/fonts_customization.xml \
  /vendor/etc/fonts.xml \
  /vendor/etc/fonts_customization.xml \
  /my_product/etc/fonts.xml \
  /my_product/etc/fonts_customization.xml
do
  [ -f "$CFG" ] || continue
  sed -n '/<family[^>]*name="sans-serif"/,/<\/family>/p' "$CFG" 2>/dev/null |
    grep -Eo '[A-Za-z0-9_.+-]+\.(ttf|otf)' >> "$FOUND_NAMES"
done

sort -u "$FOUND_NAMES" > "$FOUND_NAMES.sorted"
mv -f "$FOUND_NAMES.sorted" "$FOUND_NAMES"

for NAME in $(cat "$FOUND_NAMES"); do
  LOWER_NAME="$(echo "$NAME" | tr 'A-Z' 'a-z')"
  case "$LOWER_NAME" in
    roboto*|notosans*) continue ;;
  esac

  for DIR in \
    /system/fonts \
    /product/fonts \
    /system_ext/fonts \
    /vendor/fonts \
    /odm/fonts \
    /my_product/fonts
  do
    [ -f "$DIR/$NAME" ] || continue
    [ "$DIR/$NAME" = "/system/fonts/GoogleSansFlex.ttf" ] && continue
    echo "$DIR/$NAME|GoogleSansFlex.ttf" >> "$BIND_MAP"
  done
done

# Also catch OEM font files requested by explicit family names instead of
# Android's default sans-serif family.
for DIR in \
  /system/fonts \
  /product/fonts \
  /system_ext/fonts \
  /vendor/fonts \
  /odm/fonts \
  /my_product/fonts
do
  [ -d "$DIR" ] || continue
  find "$DIR" -maxdepth 1 -type f 2>/dev/null |
    while IFS= read -r TARGET; do
      BASE="$(basename "$TARGET")"
      LOWER="$(echo "$BASE" | tr 'A-Z' 'a-z')"
      case "$LOWER" in
        *oplussans*.ttf|*oplussans*.otf|*opposans*.ttf|*opposans*.otf|*oneplussans*.ttf|*oneplussans*.otf)
          echo "$TARGET|GoogleSansFlex.ttf" >> "$BIND_MAP"
          ;;
      esac
    done
done

sort -u "$BIND_MAP" > "$BIND_MAP.sorted"
mv -f "$BIND_MAP.sorted" "$BIND_MAP"

rm -f "$FOUND_NAMES"
set_perm_recursive "$MODPATH" 0 0 0755 0644
set_perm "$MODPATH/customize.sh" 0 0 0755
set_perm "$MODPATH/post-fs-data.sh" 0 0 0755
set_perm "$MODPATH/fontctl.sh" 0 0 0755

BIND_COUNT="$(wc -l < "$BIND_MAP" | tr -d ' ')"
ui_print "- Android sans-serif -> Google Sans Flex"
ui_print "- zh-Hans fallback -> PingFang SC (6 weights)"
ui_print "- ColorOS early-bind targets: $BIND_COUNT"
ui_print "- WebUI font manager installed"
ui_print "- Reboot required"
ui_print "- Keep the system font set to Default/Roboto"
