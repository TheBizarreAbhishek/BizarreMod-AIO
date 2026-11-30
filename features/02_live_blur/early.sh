#!/system/bin/sh
# BizarreMod AIO — Native Live Blur (02_live_blur) early.sh
# Bind-mounts patched surfaceflinger with proper SELinux context (surfaceflinger_exec)
# during post-fs-data before SurfaceFlinger starts (works even without a KSU metamodule).

P=${0%/*}
SRC="$P/overlay_system/bin/surfaceflinger"
[ -f "$SRC" ] || SRC="/data/adb/modules/bizarre_aio/system/bin/surfaceflinger"
[ -f "$SRC" ] || exit 0

DEV_DIR="/dev/bizarreblur"
mkdir -p "$DEV_DIR"
if ! grep -q " $DEV_DIR tmpfs " /proc/mounts 2>/dev/null; then
  mount -t tmpfs -o mode=755 tmpfs "$DEV_DIR" || exit 0
fi

cp -f "$SRC" "$DEV_DIR/surfaceflinger" || exit 0
chmod 0755 "$DEV_DIR/surfaceflinger"
chown root:shell "$DEV_DIR/surfaceflinger" 2>/dev/null
chcon u:object_r:surfaceflinger_exec:s0 "$DEV_DIR/surfaceflinger" 2>/dev/null

if ! grep -q " /system/bin/surfaceflinger " /proc/mounts 2>/dev/null; then
  mount --bind "$DEV_DIR/surfaceflinger" /system/bin/surfaceflinger 2>/dev/null
fi
