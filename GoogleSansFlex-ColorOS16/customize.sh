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
MOUNT_MODE="$MODPATH/mount-mode"

required_files="
GoogleSansFlex.ttf
PingFangSC-Thin.ttf
PingFangSC-Ultralight.ttf
PingFangSC-Light.ttf
PingFangSC-Regular.ttf
PingFangSC-Medium.ttf
PingFangSC-Semibold.ttf
PingFangSC-AndroidCompat.ttc
GoogleSansFlex-W100.ttf
GoogleSansFlex-W200.ttf
GoogleSansFlex-W300.ttf
GoogleSansFlex-W400.ttf
GoogleSansFlex-W500.ttf
GoogleSansFlex-W600.ttf
GoogleSansFlex-W700.ttf
GoogleSansFlex-W800.ttf
GoogleSansFlex-W900.ttf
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

# Android 16's FontManagerService keeps a boot-time runtime configuration that
# is not rebuilt merely because Hybrid Mount overlays fonts.xml. Bind the exact
# ColorOS runtime targets reported by `cmd font dump`, while keeping every
# replacement in the same TTF/OTF container class.
RAW_MAP="$TMPDIR/font-bind-map.raw"
: > "$RAW_MAP"

add_system_font() {
  NAME="$1"
  SOURCE="$2"
  for DIR in /system/fonts /product/fonts /system_ext/fonts /vendor/fonts /odm/fonts /my_product/fonts; do
    [ -f "$DIR/$NAME" ] || continue
    echo "$DIR/$NAME|$SOURCE" >> "$RAW_MAP"
  done
}

# Variable Latin families used by Android 16 and ColorOS 16.
for NAME in \
  Roboto-Regular.ttf \
  RobotoFlex-Regular.ttf \
  SysSans-En-Regular.ttf \
  OPSans-En-Regular.ttf \
  OSans-Solid-Digits-VF.ttf
do
  add_system_font "$NAME" "GoogleSansFlex.ttf"
done

# Static Latin faces retain their intended weight instead of all falling back
# to the variable font's default instance.
add_system_font "RobotoStatic-Regular.ttf" "GoogleSansFlex-W400.ttf"
add_system_font "Roboto-Thin.ttf" "GoogleSansFlex-W100.ttf"
add_system_font "Roboto-ThinItalic.ttf" "GoogleSansFlex-W100.ttf"
add_system_font "Roboto-Light.ttf" "GoogleSansFlex-W300.ttf"
add_system_font "Roboto-LightItalic.ttf" "GoogleSansFlex-W300.ttf"
add_system_font "Roboto-Italic.ttf" "GoogleSansFlex-W400.ttf"
add_system_font "Roboto-Medium.ttf" "GoogleSansFlex-W500.ttf"
add_system_font "Roboto-MediumItalic.ttf" "GoogleSansFlex-W500.ttf"
add_system_font "Roboto-Bold.ttf" "GoogleSansFlex-W700.ttf"
add_system_font "Roboto-BoldItalic.ttf" "GoogleSansFlex-W700.ttf"
add_system_font "Roboto-Black.ttf" "GoogleSansFlex-W900.ttf"

add_system_font "SourceSansPro-Regular.ttf" "GoogleSansFlex-W400.ttf"
add_system_font "SourceSansPro-Italic.ttf" "GoogleSansFlex-W400.ttf"
add_system_font "SourceSansPro-SemiBold.ttf" "GoogleSansFlex-W600.ttf"
add_system_font "SourceSansPro-SemiBoldItalic.ttf" "GoogleSansFlex-W600.ttf"
add_system_font "SourceSansPro-Bold.ttf" "GoogleSansFlex-W700.ttf"
add_system_font "SourceSansPro-BoldItalic.ttf" "GoogleSansFlex-W700.ttf"

# ColorOS 16 uses this variable face for the zh-Hans runtime fallback. Do not
# touch NotoSansCJK TTC files: they serve Japanese/Korean indexed faces too.
add_system_font "SysSans-Hans-Regular.ttf" "PingFangSC-Regular.ttf"

sort -u "$RAW_MAP" > "$BIND_MAP"

echo "direct" > "$MOUNT_MODE"
if [ "$KSU" = "true" ]; then
  for META_PROP in /data/adb/modules/*/module.prop; do
    [ -f "$META_PROP" ] || continue
    META_DIR="${META_PROP%/*}"
    [ -e "$META_DIR/disable" ] && continue
    if grep -q '^metamodule=1$' "$META_PROP" 2>/dev/null; then
      echo "hybrid-direct" > "$MOUNT_MODE"
      break
    fi
  done
fi

rm -f "$RAW_MAP"
set_perm_recursive "$MODPATH" 0 0 0755 0644 u:object_r:system_file:s0
set_perm "$MODPATH/customize.sh" 0 0 0755
set_perm "$MODPATH/post-fs-data.sh" 0 0 0755
set_perm "$MODPATH/late-load.sh" 0 0 0755
set_perm "$MODPATH/post-mount.sh" 0 0 0755
set_perm "$MODPATH/service.sh" 0 0 0755
set_perm "$MODPATH/mount-fonts.sh" 0 0 0755
set_perm "$MODPATH/fontctl.sh" 0 0 0755

BIND_COUNT="$(wc -l < "$BIND_MAP" | tr -d ' ')"
ACTIVE_MODE="$(cat "$MOUNT_MODE" 2>/dev/null)"
ui_print "- Android sans-serif -> Google Sans Flex"
ui_print "- zh-Hans fallback -> PingFang SC (6 weights)"
ui_print "- Direct font bind targets: $BIND_COUNT"
ui_print "- Mount mode: ${ACTIVE_MODE:-direct}"
ui_print "- Standard + KernelSU late-load boot support"
ui_print "- WebUI font manager installed"
ui_print "- Reboot required"
ui_print "- Keep the system font set to Default/Roboto"
