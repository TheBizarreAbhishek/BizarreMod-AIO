#!/system/bin/sh
# BizarreMod AIO — samsung_dex install.sh
# Applies SEC_FLOATING_FEATURE_* flags and patches SecSettings.apk
# DexModePreferenceController.getAvailabilityStatus() -> AVAILABLE (0)
# so that "Settings -> Connected devices -> Samsung DeX" appears.
# ConnectivityActivity is already inside com.sec.android.app.launcher (TouchWizHome).
# No separate APK port needed.
#
# Called by compose.sh after feature overlay is merged.
# MODDIR is passed as $1 from compose.sh.

MODDIR="${1:-$MODDIR}"
LOGFILE="/data/adb/bizarre_aio/logs/samsung_dex_install.log"
BB="/data/adb/ksu/bin/busybox"
mkdir -p "$(dirname "$LOGFILE")"
exec >>"$LOGFILE" 2>&1

log() { echo "[$(date '+%H:%M:%S')] $*"; }

log "=== samsung_dex install.sh ==="
log "MODDIR=$MODDIR"

# --- 1. Apply floating_feature.xml patches ---
apply_ff() {
    local file="$1"
    local patch="$2"
    if [ ! -f "$file" ]; then
        log "SKIP: $file not found"
        return
    fi
    log "Patching $file with $patch"
    while IFS='=' read -r key val; do
        case "$key" in
            \#*|"") continue ;;
        esac
        # Remove existing entry if present, then add new one before </SecFloatingFeatureSet>
        $BB sed -i "/<${key}>/d" "$file"
        $BB sed -i "s|</SecFloatingFeatureSet>|  <${key}>${val}</${key}>\n</SecFloatingFeatureSet>|" "$file"
        log "  SET $key=$val"
    done < "$patch"
}

# floating_feature paths differ between ROM versions
for FF_PATH in \
    "$MODDIR/system/etc/floating_feature.xml" \
    "/system/etc/floating_feature.xml"; do
    [ -f "$FF_PATH" ] && { apply_ff "$FF_PATH" "$(dirname "$0")/ff_system.patch"; break; }
done
for FF_VPATH in \
    "$MODDIR/vendor/etc/floating_feature.xml" \
    "/vendor/etc/floating_feature.xml"; do
    [ -f "$FF_VPATH" ] && { apply_ff "$FF_VPATH" "$(dirname "$0")/ff_vendor.patch"; break; }
done

# --- 2. Patch SecSettings.apk to unlock DexModePreferenceController ---
PAYLOAD_DIR="$(dirname "$0")/payload"
DEX_GZ="$PAYLOAD_DIR/classes3_patched.dex.gz"
SRC_APK="/system/priv-app/SecSettings/SecSettings.apk"
WORK_DIR="/data/adb/bizarre_aio/samsung_dex_work"
OUT_APK="$WORK_DIR/SecSettings.apk"
MOD_APK="$MODDIR/system/priv-app/SecSettings/SecSettings.apk"

if [ ! -f "$DEX_GZ" ]; then
    log "ERROR: payload/classes3_patched.dex.gz not found — SecSettings patch skipped"
else
    mkdir -p "$WORK_DIR"
    mkdir -p "$MODDIR/system/priv-app/SecSettings"

    # Decompress patched dex
    DEX_PATCHED="$WORK_DIR/classes3_patched.dex"
    log "Decompressing patched dex..."
    $BB gunzip -c "$DEX_GZ" > "$DEX_PATCHED" || { log "ERROR: gunzip failed"; exit 1; }

    # Copy stock APK to workdir
    log "Copying stock SecSettings.apk..."
    $BB cp "$SRC_APK" "$OUT_APK" || { log "ERROR: cp SecSettings.apk failed"; exit 1; }

    # Replace classes3.dex inside the APK using zip
    log "Injecting patched classes3.dex into APK..."
    cd "$WORK_DIR"
    $BB zip "$OUT_APK" classes3_patched.dex -n classes3.dex 2>/dev/null || true
    # rename via zip -d + zip -u approach
    $BB zip -d "$OUT_APK" classes3.dex 2>/dev/null || true
    $BB cp classes3_patched.dex classes3.dex
    $BB zip "$OUT_APK" classes3.dex || { log "ERROR: zip inject failed"; exit 1; }
    $BB rm -f classes3.dex classes3_patched.dex

    # Place patched APK into module overlay
    $BB cp "$OUT_APK" "$MOD_APK"
    $BB chmod 644 "$MOD_APK"
    log "Patched SecSettings.apk placed at $MOD_APK"
    log "samsung_dex install.sh DONE"
fi
