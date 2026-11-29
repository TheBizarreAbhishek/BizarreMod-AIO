#!/system/bin/sh
# BizarreMod AIO — China Smart Manager (08_smart_manager) install.sh
# Downloads SmartManagerCN APK from GitHub Release (fetched from Samsung Galaxy Store).
# Author: Abhishek babu

MODDIR="${1:-${0%/*}}"
MODPATH="$MODDIR"
GITHUB_REPO="TheBizarreAbhishek/BizarreMod-AIO"
CACHE_APK="/data/adb/bizarre_aio/cache/SmartManagerCN.apk"

# ── APK config (auto-updated by GitHub Actions workflow) ──────────────────────
APK_URL="https://github.com/TheBizarreAbhishek/BizarreMod-AIO/releases/download/v1.0.0/com.samsung.android.sm_cn-15.1.03.18.apk"
APK_SHA256="259ef35be15104d894d6baed9d2c721d567e5bbd0a4c57ee396311c82c27f283"
APK_PKG="com.samsung.android.sm_cn"
APK_DIR="$MODPATH/system/priv-app/SmartManagerCN"
APK_OUT="$APK_DIR/SmartManagerCN.apk"

# ── Helpers ───────────────────────────────────────────────────────────────────
I()  { echo "  [INFO]  $1"; }
OK() { echo "   [OK]  $1"; }
W()  { echo " [WARN]  $1"; }
E()  { echo "  [ERR]  $1"; }
S()  { echo "   [>>]  $1"; }
SEP(){ echo "  · · · · · · · · · · · · · · · · · · · · ·"; }

check_net() {
    busybox wget -q --spider --timeout=10 https://github.com 2>/dev/null && return 0 || return 1
}

download_apk() {
    local url="$1" out="$2"
    if command -v curl >/dev/null 2>&1; then
        curl -L -s --max-time 300 -o "$out" "$url" && return 0
    else
        busybox wget -q --timeout=300 -O "$out" "$url" 2>/dev/null && return 0
    fi
    return 1
}

verify_sha256() {
    local file="$1" expected="$2"
    [ -z "$expected" ] && return 0  # skip if no sha set yet
    local actual
    actual=$(sha256sum "$file" 2>/dev/null | awk '{print $1}')
    [ "$actual" = "$expected" ] && return 0 || return 1
}

get_latest_apk_url() {
    # Fallback: query GitHub API for latest APK asset
    local api="https://api.github.com/repos/${GITHUB_REPO}/releases/latest"
    local url=""
    if command -v curl >/dev/null 2>&1; then
        url=$(curl -s --max-time 20 "$api" \
            | grep "browser_download_url" \
            | grep "sm_cn" | head -1 \
            | sed 's/.*"browser_download_url": "\([^"]*\)".*/\1/')
    else
        url=$(busybox wget -qO- --timeout=20 "$api" 2>/dev/null \
            | grep "browser_download_url" \
            | grep "sm_cn" | head -1 \
            | sed 's/.*"browser_download_url": "\([^"]*\)".*/\1/')
    fi
    echo "$url"
}

grant_permissions() {
    S "Granting runtime permissions to $APK_PKG..."
    local count=0
    for perm in \
        android.permission.READ_PHONE_STATE \
        android.permission.ACCESS_FINE_LOCATION \
        android.permission.ACCESS_COARSE_LOCATION \
        android.permission.CAMERA \
        android.permission.READ_CONTACTS \
        android.permission.POST_NOTIFICATIONS \
        android.permission.INTERNET \
        android.permission.RECEIVE_BOOT_COMPLETED \
        android.permission.REQUEST_INSTALL_PACKAGES; do
        pm grant "$APK_PKG" "$perm" >/dev/null 2>&1 && count=$((count+1))
    done
    OK "Granted $count permissions"
}

# ── Main ──────────────────────────────────────────────────────────────────────
echo ""
echo "  ╔═══════════════════════════════════════════╗"
echo "  ║   China Smart Manager (Device Care CN)   ║"
echo "  ║   com.samsung.android.sm_cn              ║"
echo "  ║   by TheBizarreAbhishek                  ║"
echo "  ╚═══════════════════════════════════════════╝"
echo ""
SEP

mkdir -p "$APK_DIR" "$(dirname "$CACHE_APK")"

# Step 1: Check if APK already cached
if [ -f "$CACHE_APK" ] && [ -s "$CACHE_APK" ]; then
    I "Cached SmartManagerCN APK found — copying to overlay."
    cp -f "$CACHE_APK" "$APK_OUT"
elif [ -f "$APK_OUT" ] && [ -s "$APK_OUT" ]; then
    I "SmartManagerCN APK found in overlay — caching."
    cp -f "$APK_OUT" "$CACHE_APK"
else
    I "Checking internet..."
    if ! check_net; then
        E "No internet! China Smart Manager needs ~39 MB download."
        E "Connect to internet and re-flash to install."
        exit 1
    fi

    # Try pinned URL first, fallback to GitHub API
    DOWNLOAD_URL="$APK_URL"
    if [ -z "$DOWNLOAD_URL" ]; then
        S "Resolving latest APK from GitHub releases..."
        DOWNLOAD_URL=$(get_latest_apk_url)
    fi

    if [ -z "$DOWNLOAD_URL" ]; then
        E "Could not resolve APK download URL."
        exit 1
    fi

    S "Downloading China Smart Manager APK (~39 MB)..."
    I "Source: $DOWNLOAD_URL"
    if ! download_apk "$DOWNLOAD_URL" "$CACHE_APK"; then
        E "Download failed. Check internet and re-flash."
        rm -f "$CACHE_APK"
        exit 1
    fi
    cp -f "$CACHE_APK" "$APK_OUT"
    OK "Download complete ($(du -sh "$APK_OUT" 2>/dev/null | cut -f1))"
fi

# Step 2: Verify SHA-256
S "Verifying APK integrity..."
if ! verify_sha256 "$APK_OUT" "$APK_SHA256"; then
    E "SHA-256 mismatch — APK corrupted. Re-flashing..."
    rm -f "$APK_OUT"
    exit 1
fi
OK "Integrity OK"

# Step 3: Set permissions (priv-app: dir 0755, apk 0644, root:root)
S "Setting permissions..."
chmod 755 "$APK_DIR"
chmod 644 "$APK_OUT"
chown -R root:root "$APK_DIR"
OK "Permissions set (priv-app: 0644 root:root)"

# Step 4: Mask global DeviceCare to prevent conflict
for dc_name in SmartManager_v5 SmartManager SecSmartManager; do
    if [ -d "/system/priv-app/$dc_name" ]; then
        S "Masking conflicting global DeviceCare: $dc_name"
        mkdir -p "$MODPATH/system/priv-app/$dc_name"
        touch "$MODPATH/system/priv-app/$dc_name/.replace"
        OK "Masked /system/priv-app/$dc_name"
    fi
done

# Step 5: pm install (only when Android system is booted, not during post-fs-data/recovery)
if [ "$(getprop sys.boot_completed 2>/dev/null)" = "1" ] && command -v pm >/dev/null 2>&1; then
    SEP
    S "Installing via pm..."
    out=$(pm install -r -d -g "$APK_OUT" 2>&1)
    if echo "$out" | grep -q "Success"; then
        OK "pm install Success!"
        grant_permissions
    else
        # Fallback without -g
        out=$(pm install -r -d "$APK_OUT" 2>&1)
        if echo "$out" | grep -q "Success"; then
            OK "pm install Success (fallback)!"
            grant_permissions
        else
            W "pm install failed: $out"
            I "APK placed in priv-app overlay — will work after reboot."
        fi
    fi
else
    I "Recovery mode — APK placed in priv-app overlay, activates on reboot."
fi

SEP
echo ""
OK "China Smart Manager installed!"
I "Features unlocked:"
I "  • Native App Lock (priv-app level)"
I "  • Deep RAM + Storage cleaner"
I "  • Aggressive app power manager"
I "  • Expanded CN security scanner"
I "  • DeviceCare v$APK_PKG"
echo ""
W "After reboot: Settings > Apps > Device Care > Clear data"
W "Then open Smart Manager from app drawer."
echo ""
