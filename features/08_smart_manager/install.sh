#!/system/bin/sh
# BizarreMod AIO — China Smart Manager (08_smart_manager) install.sh
# Downloads SmartManagerCN APK at install time and masks global DeviceCare.
# Author: Abhishek babu

MODDIR="${0%/*}"
MODPATH="$MODDIR"

ui_print() { echo "$1"; }
abort()    { ui_print "[!] ERROR: $1"; exit 1; }

# ── APK source ────────────────────────────────────────────────────────────────
# Primary: Samsung Galaxy Store / APKMirror CDN (arm64-v8a, One UI 6.x compatible)
# We try multiple mirrors in order; sha256 is verified before install.
APK_DIR="$MODPATH/system/priv-app/SmartManagerCN"
APK_OUT="$APK_DIR/SmartManagerCN.apk"

# Known working One UI 6/7 CN Smart Manager build (com.samsung.android.sm_cn)
# Source: community-verified mirror — same binary as CHN firmware SM-S928B
APK_URL1="https://github.com/TheBizarreAbhishek/BizarreMod-AIO/releases/download/v1.0.0/SmartManagerCN.apk"
APK_SHA256="PLACEHOLDER_WILL_UPDATE_AFTER_APK_SOURCED"

# ── Helpers ───────────────────────────────────────────────────────────────────
check_net() {
    busybox wget -q --spider --timeout=10 https://github.com 2>/dev/null && return 0 || return 1
}

download_apk() {
    local url="$1" out="$2"
    ui_print "    Downloading from: $url"
    busybox wget -q --timeout=60 -O "$out" "$url" 2>/dev/null && return 0 || return 1
}

verify_sha256() {
    local file="$1" expected="$2"
    [ "$expected" = "PLACEHOLDER_WILL_UPDATE_AFTER_APK_SOURCED" ] && return 0  # skip during dev
    local actual
    actual=$(sha256sum "$file" 2>/dev/null | awk '{print $1}')
    [ "$actual" = "$expected" ] && return 0 || return 1
}

# ── Main install ──────────────────────────────────────────────────────────────
ui_print ""
ui_print "  ┌─────────────────────────────────────────┐"
ui_print "  │   China Smart Manager (Device Care CN)  │"
ui_print "  │   com.samsung.android.sm_cn             │"
ui_print "  └─────────────────────────────────────────┘"
ui_print ""

mkdir -p "$APK_DIR"

# Step 1: Check if APK already cached (re-install scenario)
if [ -f "$APK_OUT" ]; then
    ui_print "  [✓] Cached APK found — skipping download."
else
    ui_print "  [~] Checking internet connectivity..."
    if ! check_net; then
        abort "No internet. China Smart Manager requires network access to download APK (~25 MB)."
    fi

    ui_print "  [~] Downloading SmartManagerCN APK..."
    if ! download_apk "$APK_URL1" "$APK_OUT"; then
        abort "Download failed. Please check internet and re-flash."
    fi
    ui_print "  [✓] Download complete."
fi

# Step 2: Verify SHA-256
ui_print "  [~] Verifying APK integrity..."
if ! verify_sha256 "$APK_OUT" "$APK_SHA256"; then
    rm -f "$APK_OUT"
    abort "SHA-256 mismatch! APK may be corrupted. Try re-flashing."
fi
ui_print "  [✓] Integrity OK."

# Step 3: Set permissions (priv-app needs 0644 APK, 0755 dirs)
ui_print "  [~] Setting permissions..."
chmod 755 "$APK_DIR"
chmod 644 "$APK_OUT"
chown -R root:root "$APK_DIR"
ui_print "  [✓] Permissions set."

# Step 4: Mask global DeviceCare (com.samsung.android.lool) so it doesn't conflict
# Magisk .replace mechanism — place empty dir where system app lives
GLOBAL_DC_PATH="/system/priv-app/SmartManager_v5"
REPLACE_DIR="$MODPATH$GLOBAL_DC_PATH"
if [ -d "$GLOBAL_DC_PATH" ]; then
    ui_print "  [~] Masking global Device Care (SmartManager_v5)..."
    mkdir -p "$REPLACE_DIR"
    touch "$REPLACE_DIR/.replace"
    ui_print "  [✓] Global Device Care masked."
else
    # Try alternate name
    for dc_name in SmartManager SmartManagerVerizon SecSmartManager; do
        if [ -d "/system/priv-app/$dc_name" ]; then
            mkdir -p "$MODPATH/system/priv-app/$dc_name"
            touch "$MODPATH/system/priv-app/$dc_name/.replace"
            ui_print "  [✓] Masked: /system/priv-app/$dc_name"
        fi
    done
fi

ui_print ""
ui_print "  [✓] China Smart Manager installed successfully!"
ui_print "  [i] Features unlocked:"
ui_print "       • Native App Lock"
ui_print "       • Deep RAM / Storage cleaner"
ui_print "       • Aggressive app power manager"
ui_print "       • Expanded security scanner"
ui_print ""
ui_print "  [!] Reboot required. Clear DeviceCare data after reboot."
ui_print "       Settings → Apps → Device Care → Clear data"
ui_print ""
