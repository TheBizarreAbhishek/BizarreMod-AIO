#!/system/bin/sh
MODDIR=${0%/*}
CFG_FILE="/data/adb/bizarre_aio/config.env"
[ -f "$CFG_FILE" ] && . "$CFG_FILE"

echo "=========================================="
echo "          BIZARREMOD AIO - STATUS"
echo "=========================================="

for fdir in "$MODDIR/features"/*; do
  [ -d "$fdir" ] && [ -f "$fdir/feature.prop" ] || continue
  fid=$(sed -n 's/^id=//p' "$fdir/feature.prop" | head -n1)
  fname=$(sed -n 's/^name=//p' "$fdir/feature.prop" | head -n1)
  fstat=$(sed -n 's/^status=//p' "$fdir/feature.prop" | head -n1)
  eval "en=\${FEAT_${fid}:-0}"
  if [ "$fstat" = "template" ]; then
    echo "  [TEMPLATE] $fname"
  elif [ "$en" = "1" ]; then
    echo "  [ENABLED ] $fname"
  else
    echo "  [DISABLED] $fname"
  fi
done

echo "------------------------------------------"
echo "- Re-composing & applying enabled features..."
sh "$MODDIR/compose.sh" --live

[ "${FEAT_camera:-0}" = "1" ] && [ -f "$MODDIR/features/01_camera/apply.sh" ] && sh "$MODDIR/features/01_camera/apply.sh" --live
[ "${FEAT_smooth_ui:-0}" = "1" ] && [ -f "$MODDIR/features/03_smooth_ui/service.sh" ] && sh "$MODDIR/features/03_smooth_ui/service.sh" --now
[ "${FEAT_debloater:-0}" = "1" ] && [ -f "$MODDIR/features/04_debloater/service.sh" ] && sh "$MODDIR/features/04_debloater/service.sh" --now

echo "=========================================="
echo " Done! Use KernelSU WebUI to toggle modules."
echo "=========================================="
exit 0
