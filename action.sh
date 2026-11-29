#!/system/bin/sh
MODDIR=${0%/*}
CFG_DIR="/data/adb/bizarre_aio"
CFG_FILE="$CFG_DIR/config.env"
CAT_FILE="$CFG_DIR/catalog.tsv"

. "$MODDIR/menu.sh"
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
    elif [ "$en" = "1" ] && [ -f "$MODDIR/features/$fdir/.pkg_installed" ]; then
      echo "  [ACTIVE  ] $fname (v$fver)"
    elif [ "$en" = "1" ]; then
      echo "  [PENDING ] $fname (needs sync)"
    else
      echo "  [DISABLED] $fname"
    fi
  done < "$CAT_FILE"
fi

echo "------------------------------------------"
echo "  [Vol+] Reconfigure (Install / Uninstall / Skip)"
echo "  [Vol-] Sync from GitHub (auto in 8s)"
echo "------------------------------------------"

if choose_vol 8 DOWN; then
  sh "$MODDIR/fetch.sh" catalog >/dev/null 2>&1
  [ -f "$CFG_DIR/catalog.tsv" ] && CAT_FILE="$CFG_DIR/catalog.tsv"
  has_saved=0
  [ -f "$CFG_FILE" ] && has_saved=1
  run_reconfigure "$MODDIR" "$CFG_FILE" "$CAT_FILE" "$has_saved"
else
  run_sync "$MODDIR" "$CFG_FILE" "$CAT_FILE"
fi

apply_live_all "$MODDIR" "$CFG_FILE"

for sc in "$MODDIR"/system/bin/* "$MODDIR"/system/xbin/* "$MODDIR"/vendor/bin/*; do
  [ -f "$sc" ] && chmod 755 "$sc" 2>/dev/null
done
[ -f "$MODDIR/system/bin/surfaceflinger" ] && chown root:shell "$MODDIR/system/bin/surfaceflinger" 2>/dev/null

echo "=========================================="
echo "  Done! Reboot if you changed system/overlay mods."
echo "=========================================="
exit 0
