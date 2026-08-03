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

# Build a direct-bind fallback. This works even when a KernelSU metamodule is
# absent because every target already exists in the stock font partitions.
RAW_MAP="$TMPDIR/font-bind-map.raw"
ENGLISH_NAMES="$TMPDIR/english-fonts.txt"
CHINESE_NAMES="$TMPDIR/chinese-fonts.txt"
: > "$RAW_MAP"
: > "$ENGLISH_NAMES"
: > "$CHINESE_NAMES"

for CFG in \
  /system/etc/fonts.xml \
  /system/etc/fonts_customization.xml \
  /product/etc/fonts.xml \
  /product/etc/fonts_customization.xml \
  /system_ext/etc/fonts.xml \
  /system_ext/etc/fonts_customization.xml \
  /vendor/etc/fonts.xml \
  /vendor/etc/fonts_customization.xml \
  /my_product/etc/fonts.xml \
  /my_product/etc/fonts_customization.xml
do
  [ -f "$CFG" ] || continue
  sed -n '/<family[^>]*name="sans-serif"/,/<\/family>/p' "$CFG" 2>/dev/null |
    grep -Eo '[A-Za-z0-9_.+-]+\.(ttf|otf|ttc)' >> "$ENGLISH_NAMES"
  sed -n '/<family[^>]*lang="zh-Hans/,/<\/family>/p' "$CFG" 2>/dev/null |
    grep -Eo '[A-Za-z0-9_.+-]+\.(ttf|otf|ttc)' >> "$CHINESE_NAMES"
done

sort -u "$ENGLISH_NAMES" > "$ENGLISH_NAMES.sorted"
mv -f "$ENGLISH_NAMES.sorted" "$ENGLISH_NAMES"
sort -u "$CHINESE_NAMES" > "$CHINESE_NAMES.sorted"
mv -f "$CHINESE_NAMES.sorted" "$CHINESE_NAMES"

for NAME in $(cat "$ENGLISH_NAMES"); do
  LOWER_NAME="$(echo "$NAME" | tr 'A-Z' 'a-z')"
  case "$LOWER_NAME" in
    roboto*|notosans*|*.ttc|*emoji*|*symbol*|*math*|*cjk*|*sourcehan*|*fallback*|*serif*) continue ;;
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
    echo "$DIR/$NAME|GoogleSansFlex.ttf" >> "$RAW_MAP"
  done
done

# Catch OEM Latin faces requested by family names outside the default block.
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
          case "$LOWER" in
            *cn*|*sc*|*cjk*) ;;
            *) echo "$TARGET|GoogleSansFlex.ttf" >> "$RAW_MAP" ;;
          esac
          ;;
      esac
    done
done

# Map a stock Chinese filename to the nearest bundled PingFang weight.
pingfang_for_name() {
  LOWER="$(echo "$1" | tr 'A-Z' 'a-z')"
  case "$LOWER" in
    *thin*) echo "PingFangSC-Thin.ttf" ;;
    *ultralight*|*extralight*) echo "PingFangSC-Ultralight.ttf" ;;
    *light*) echo "PingFangSC-Light.ttf" ;;
    *medium*) echo "PingFangSC-Medium.ttf" ;;
    *semibold*|*demibold*|*bold*|*black*|*heavy*) echo "PingFangSC-Semibold.ttf" ;;
    *) echo "PingFangSC-Regular.ttf" ;;
  esac
}

for NAME in $(cat "$CHINESE_NAMES"); do
  LOWER_NAME="$(echo "$NAME" | tr 'A-Z' 'a-z')"
  case "$LOWER_NAME" in
    *.ttc) SOURCE_NAME="PingFangSC-AndroidCompat.ttc" ;;
    *) SOURCE_NAME="$(pingfang_for_name "$NAME")" ;;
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
    echo "$DIR/$NAME|$SOURCE_NAME" >> "$RAW_MAP"
  done
done

# Add common ColorOS and Android Simplified-Chinese filenames even when an OEM
# configuration file refers to them indirectly.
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
        *notosanscjk*|*notosanssc*|*sourcehansanscn*|*oplussans*cn*|*opposans*cn*|*oneplussans*cn*)
          case "$LOWER" in
            *.ttc) SOURCE_NAME="PingFangSC-AndroidCompat.ttc" ;;
            *) SOURCE_NAME="$(pingfang_for_name "$BASE")" ;;
          esac
          echo "$TARGET|$SOURCE_NAME" >> "$RAW_MAP"
          ;;
      esac
    done
done

# Chinese mappings are appended after Latin mappings and therefore win if a
# vendor incorrectly reuses one filename in both families.
awk -F'|' 'NF == 2 { source[$1] = $2 }
  END { for (target in source) print target "|" source[target] }' \
  "$RAW_MAP" | sort > "$BIND_MAP"

# KernelSU metamodules such as Hybrid Mount already apply system/ before
# Zygote. In that mode fonts.xml is the authoritative and safest mapping;
# extra bind mounts are unnecessary and can conflict with the metamodule.
echo "direct" > "$MOUNT_MODE"
if [ "$KSU" = "true" ]; then
  for META_PROP in /data/adb/modules/*/module.prop; do
    [ -f "$META_PROP" ] || continue
    META_DIR="${META_PROP%/*}"
    [ -e "$META_DIR/disable" ] && continue
    if grep -q '^metamodule=1$' "$META_PROP" 2>/dev/null; then
      echo "overlay" > "$MOUNT_MODE"
      : > "$BIND_MAP"
      break
    fi
  done
fi

rm -f "$RAW_MAP" "$ENGLISH_NAMES" "$CHINESE_NAMES"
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
ui_print "- Android TTC targets -> indexed PingFang compatibility TTC"
ui_print "- Direct font bind targets: $BIND_COUNT"
ui_print "- Mount mode: ${ACTIVE_MODE:-direct}"
ui_print "- Standard + KernelSU late-load boot support"
ui_print "- WebUI font manager installed"
ui_print "- Reboot required"
ui_print "- Keep the system font set to Default/Roboto"
