#!/system/bin/sh
SKIPUNZIP=1

CFG_DIR="/data/adb/bizarre_aio"
CFG_FILE="$CFG_DIR/config.env"
CAT_FILE="$CFG_DIR/catalog.tsv"

ui_print " "
ui_print "=========================================="
ui_print "             BIZARREMOD AIO               "
ui_print "            Author: Abhishek babu         "
ui_print "=========================================="

MODEL=$(getprop ro.product.model)
DEV=$(getprop ro.product.device)
ONEUI=$(getprop ro.build.version.oneui)
KVER=$(uname -r)

ui_print "  Device : ${MODEL:-Unknown} (${DEV:-unknown})"
ui_print "  One UI : ${ONEUI:-unknown}"
ui_print "  Kernel : $KVER"
ui_print " "
ui_print "- Extracting BizarreMod AIO core..."
unzip -oq "$ZIPFILE" -x 'META-INF/*' -d "$MODPATH" || abort "! Failed to extract module"
chmod 755 "$MODPATH/fetch.sh" "$MODPATH/menu.sh" "$MODPATH/compose.sh" "$MODPATH/post-fs-data.sh" "$MODPATH/service.sh" "$MODPATH/action.sh" "$MODPATH/uninstall.sh" 2>/dev/null

. "$MODPATH/menu.sh"

mkdir -p "$CFG_DIR" "$MODPATH/features" 2>/dev/null

ui_print "- Fetching live module catalog from GitHub..."
cat_res=$(sh "$MODPATH/fetch.sh" catalog 2>&1)
case "$cat_res" in
  *CATALOG_LIVE_OK*)          ui_print "  [OK] Live GitHub catalog loaded" ;;
  *CATALOG_OFFLINE_FALLBACK*) ui_print "  [..] Offline: using bundled catalog (fetch payloads later via WebUI)" ;;
  *)                          abort "! Could not load module catalog" ;;
esac

has_saved=0
reconfigure=1
if [ -f "$CFG_FILE" ]; then
  has_saved=1
  . "$CFG_FILE"
  ui_print " "
  ui_print "- Saved configuration detected!"
  ui_print "  [Vol+] Reconfigure (Install / Uninstall / Skip)"
  ui_print "  [Vol-] Sync (Update installed sub-modules from GitHub) (auto in 10s)"
  if choose_vol 10 DOWN; then
    reconfigure=1
  else
    reconfigure=0
    ui_print "  -> Syncing enabled sub-modules..."
  fi
fi

# Preserve existing downloaded features on update
OLD_MOD="/data/adb/modules/bizarre_aio"
if [ "$MODPATH" != "$OLD_MOD" ] && [ -d "$OLD_MOD/features" ]; then
  cp -af "$OLD_MOD/features/." "$MODPATH/features/" 2>/dev/null
fi

if [ "$reconfigure" = "1" ]; then
  run_reconfigure "$MODPATH" "$CFG_FILE" "$CAT_FILE" "$has_saved"
else
  run_sync "$MODPATH" "$CFG_FILE" "$CAT_FILE"
fi

# Compose configs & handle superseded standalone modules
. "$CFG_FILE"
sh "$MODPATH/compose.sh" --early

for oldmod in bizarre_m35x_camera bizarre_m35x_blur samsung_debloater; do
  olddir="/data/adb/modules/$oldmod"
  [ -d "$olddir" ] || continue
  case "$oldmod" in
    bizarre_m35x_camera) [ "${FEAT_camera:-0}" = "1" ] && touch "$olddir/disable" ;;
    bizarre_m35x_blur)   { [ "${FEAT_blur:-0}" = "1" ] || [ "${FEAT_smooth_ui:-0}" = "1" ]; } && touch "$olddir/disable" ;;
    samsung_debloater)   [ "${FEAT_debloater:-0}" = "1" ] && touch "$olddir/disable" ;;
  esac
done

apply_live_all "$MODPATH" "$CFG_FILE"

set_perm_recursive "$MODPATH" 0 0 0755 0644 2>/dev/null
for sc in "$MODPATH"/*.sh "$MODPATH"/features/*/*.sh "$MODPATH"/system/bin/* "$MODPATH"/system/xbin/* "$MODPATH"/vendor/bin/*; do
  [ -f "$sc" ] && chmod 755 "$sc"
done
[ -f "$MODPATH/system/bin/surfaceflinger" ] && chown root:shell "$MODPATH/system/bin/surfaceflinger" 2>/dev/null

ui_print " "
ui_print "=========================================="
ui_print "  BizarreMod AIO Installed!"
ui_print "  Press Action anytime to Sync or Reconfigure,"
ui_print "  or use KernelSU WebUI."
ui_print "=========================================="
