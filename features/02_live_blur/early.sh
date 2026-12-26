#!/system/bin/sh
# BizarreMod AIO — Native Live Blur (02_live_blur) early.sh
# Bind-mounts patched surfaceflinger + libgui.so + libandroid_runtime.so
# with proper SELinux contexts during post-fs-data before Zygote/SurfaceFlinger start.

P=${0%/*}
MOD_ROOT="/data/adb/modules/bizarre_aio"
DEV_DIR="/dev/bizarreblur"

NM_BIN=""
if [ -d /data/adb/modules/nomount ] && [ ! -f /data/adb/modules/nomount/disable ]; then
  for _nb in /data/adb/ksu/bin/nm /data/adb/modules/nomount/bin/nm; do
    [ -x "$_nb" ] && "$_nb" version >/dev/null 2>&1 && { NM_BIN="$_nb"; break; }
  done
fi

if [ -z "$NM_BIN" ]; then
  mkdir -p "$DEV_DIR"
  if ! grep -q " $DEV_DIR tmpfs " /proc/mounts 2>/dev/null; then
    mount -t tmpfs -o mode=755 tmpfs "$DEV_DIR" || exit 0
    mount --make-private "$DEV_DIR" 2>/dev/null
  fi
fi

mount_bin() {
  local rel="$1" target="$2" mode="$3" owner="$4" ctx="$5"
  local src="$P/overlay_system/$rel"
  [ -f "$src" ] || src="$MOD_ROOT/system/$rel"
  [ -f "$src" ] || return 0
  [ -f "$target" ] || return 0

  if [ -n "$NM_BIN" ]; then
    chmod "$mode" "$src" 2>/dev/null
    chown "$owner" "$src" 2>/dev/null
    chcon "$ctx" "$src" 2>/dev/null
    "$NM_BIN" rule del "$target" >/dev/null 2>&1 || true
    "$NM_BIN" rule add "$target" "$src" >/dev/null 2>&1 || true
    return 0
  fi

  local base
  base=$(basename "$target")
  cp -f "$src" "$DEV_DIR/$base" || return 0
  chmod "$mode" "$DEV_DIR/$base"
  chown "$owner" "$DEV_DIR/$base" 2>/dev/null
  chcon "$ctx" "$DEV_DIR/$base" 2>/dev/null

  if ! grep -q " $target " /proc/mounts 2>/dev/null; then
    mount --bind "$DEV_DIR/$base" "$target" 2>/dev/null
    mount --make-private "$target" 2>/dev/null
  fi
}

mount_bin "bin/surfaceflinger" "/system/bin/surfaceflinger" 0755 root:shell "u:object_r:surfaceflinger_exec:s0"
mount_bin "lib64/libgui.so" "/system/lib64/libgui.so" 0644 root:root "u:object_r:system_lib_file:s0"
mount_bin "lib64/libandroid_runtime.so" "/system/lib64/libandroid_runtime.so" 0644 root:root "u:object_r:system_lib_file:s0"
