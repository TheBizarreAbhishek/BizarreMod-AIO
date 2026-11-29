#!/system/bin/sh
MODDIR=${0%/*}

for fdir in "$MODDIR/features"/*; do
  [ -d "$fdir" ] && [ -f "$fdir/disable.sh" ] && sh "$fdir/disable.sh"
done

rm -rf /data/adb/bizarre_aio
exit 0
