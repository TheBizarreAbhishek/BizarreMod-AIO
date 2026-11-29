#!/system/bin/sh
# BizarreMod AIO — Native Live Blur (02_live_blur) install.sh
# Sets correct permissions on patched SurfaceFlinger binary and blur libs.
# Author: Abhishek babu

MODDIR="${1:-${0%/*}}"

ui_print() { echo "$1"; }

ui_print ""
ui_print "  ┌─────────────────────────────────────────┐"
ui_print "  │   Native Live Blur — Standalone         │"
ui_print "  │   KawaseDualFilterV2 • HighEnd UI       │"
ui_print "  └─────────────────────────────────────────┘"
ui_print ""

# ── Permissions ───────────────────────────────────────────────────────────────
# surfaceflinger: must be 0755 root:shell (same as stock)
SF="$MODDIR/system/bin/surfaceflinger"
if [ -f "$SF" ]; then
    chmod 0755 "$SF"
    chown root:shell "$SF"
    ui_print "  [✓] surfaceflinger — 0755 root:shell"
else
    ui_print "  [!] surfaceflinger not found in overlay — skipping"
fi

# libgui.so (lib + lib64): 0644 root:root
for lib in \
    "$MODDIR/system/lib64/libgui.so" \
    "$MODDIR/system/lib/libgui.so" \
    "$MODDIR/system/lib64/libSurfaceFlingerProp.so" \
    "$MODDIR/system/lib/libSurfaceFlingerProp.so" \
    "$MODDIR/vendor/lib64/libgui_vendor.so" \
    "$MODDIR/vendor/lib/libgui_vendor.so"; do
    if [ -f "$lib" ]; then
        chmod 0644 "$lib"
        chown root:root "$lib"
        ui_print "  [✓] $(basename $lib) — 0644 root:root"
    fi
done

ui_print ""
ui_print "  [✓] Live Blur standalone install complete!"
ui_print "  [i] Patched: SurfaceFlinger (KawaseDualFilterV2)"
ui_print "  [i] Patched: libgui.so (arm64 + arm)"
ui_print "  [i] Patched: libgui_vendor.so (arm64 + arm)"
ui_print "  [i] Works on stock ROM — no custom ROM needed."
ui_print ""
ui_print "  [!] Full reboot required after flash."
ui_print ""
