#!/system/bin/sh
MODDIR=${0%/*}
CFG_FILE="/data/adb/bizarre_aio/config.env"

[ -f "$CFG_FILE" ] && . "$CFG_FILE"

for fdir in "$MODDIR/features"/*; do
  [ -d "$fdir" ] && [ -f "$fdir/feature.prop" ] || continue
  fid=$(sed -n 's/^id=//p' "$fdir/feature.prop" | head -n1)
  eval "en=\${FEAT_${fid}:-0}"
  [ "$en" = "1" ] && [ -f "$fdir/service.sh" ] && sh "$fdir/service.sh"
done
exit 0
