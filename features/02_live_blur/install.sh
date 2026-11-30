#!/system/bin/sh
# BizarreMod AIO — Native Live Blur (02_live_blur) install.sh
# Sets correct permissions & SELinux context on patched SurfaceFlinger binary.
# Author: Abhishek babu

MODDIR="${1:-${0%/*}}"

ui_print() { echo "$1"; }

SF="$MODDIR/system/bin/surfaceflinger"
if [ -f "$SF" ]; then
    chmod 0755 "$SF"
    chown root:shell "$SF" 2>/dev/null
    chcon u:object_r:surfaceflinger_exec:s0 "$SF" 2>/dev/null
    ui_print "  [✓] surfaceflinger — 0755 root:shell (surfaceflinger_exec)"
else
    ui_print "  [!] surfaceflinger not found in overlay — skipping"
fi
