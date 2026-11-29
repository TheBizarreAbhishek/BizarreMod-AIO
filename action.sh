#!/system/bin/sh
MODDIR=${0%/*}
CFG_FILE="/data/adb/bizarre_aio/config.env"
CAT_FILE="/data/adb/bizarre_aio/catalog.tsv"
[ -f "$CFG_FILE" ] && . "$CFG_FILE"
[ -f "$CAT_FILE" ] || CAT_FILE="$MODDIR/catalog.tsv"

echo "=========================================="
echo "          BIZARREMOD AIO - STATUS"
echo "=========================================="

if [ -f "$CAT_FILE" ]; then
  while IFS='|' read -r fid fdir fver fkb fsha fstat fdef fname rest || [ -n "$fid" ]; do
    case "$fid" in \#*|"") continue ;; esac
    eval "en=\${FEAT_${fid}:-0}"
    if [ "$fstat" = "template" ]; then
      echo "  [SOON    ] $fname"
    elif [ ! -d "$MODDIR/features/$fdir" ]; then
      echo "  [CLOUD   ] $fname (not downloaded)"
    elif [ "$en" = "1" ]; then
      echo "  [ACTIVE  ] $fname (v$fver)"
    else
      echo "  [DISABLED] $fname"
    fi
  done < "$CAT_FILE"
fi

echo "------------------------------------------"
echo "- Syncing catalog & enabled features..."
sh "$MODDIR/fetch.sh" catalog >/dev/null 2>&1
sh "$MODDIR/compose.sh" --live

[ "${FEAT_camera:-0}" = "1" ] && [ -f "$MODDIR/features/01_camera/apply.sh" ] && sh "$MODDIR/features/01_camera/apply.sh" --live
[ "${FEAT_smooth_ui:-0}" = "1" ] && [ -f "$MODDIR/features/03_smooth_ui/service.sh" ] && sh "$MODDIR/features/03_smooth_ui/service.sh" --now
[ "${FEAT_debloater:-0}" = "1" ] && [ -f "$MODDIR/features/04_debloater/service.sh" ] && sh "$MODDIR/features/04_debloater/service.sh" --now

echo "=========================================="
echo " Done! Use KernelSU WebUI to fetch/toggle mods."
echo "=========================================="
exit 0
