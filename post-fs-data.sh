#!/system/bin/sh
MODDIR=${0%/*}
CFG_FILE="/data/adb/bizarre_aio/config.env"

[ -f "$CFG_FILE" ] && . "$CFG_FILE"

# Compose floating_feature.xml & system.prop before HALs/Zygote start
sh "$MODDIR/compose.sh" --early

for fdir in "$MODDIR/features"/*; do
  [ -d "$fdir" ] && [ -f "$fdir/feature.prop" ] || continue
  fid=$(sed -n 's/^id=//p' "$fdir/feature.prop" | head -n1)
  eval "en=\${FEAT_${fid}:-0}"
  [ "$en" = "1" ] && [ -f "$fdir/early.sh" ] && sh "$fdir/early.sh"
done
exit 0
