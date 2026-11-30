#!/system/bin/sh
# BizarreMod AIO — Native Live Blur (02_live_blur) install.sh
# Sets correct permissions & SELinux context on patched SurfaceFlinger + blur libs.
# Author: Abhishek babu

MODDIR="${1:-${0%/*}}"

ui_print() { echo "$1"; }

SF="$MODDIR/system/bin/surfaceflinger"
if [ -f "$SF" ]; then
    chmod 0755 "$SF"
    chown root:shell "$SF" 2>/dev/null
    chcon u:object_r:surfaceflinger_exec:s0 "$SF" 2>/dev/null
    ui_print "  [✓] surfaceflinger — 0755 root:shell (surfaceflinger_exec)"
fi

for lib in \
    "$MODDIR/system/lib64/libgui.so" \
    "$MODDIR/system/lib64/libandroid_runtime.so"; do
    if [ -f "$lib" ]; then
        chmod 0644 "$lib"
        chown root:root "$lib" 2>/dev/null
        chcon u:object_r:system_lib_file:s0 "$lib" 2>/dev/null
        ui_print "  [✓] $(basename "$lib") — 0644 root:root (system_lib_file)"
    fi
done
