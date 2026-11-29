#!/system/bin/sh
# BizarreMod AIO — samsung_dex install.sh
# Sets permissions for patched SecSettings.apk overlay (copied by compose.sh).
# Author: Abhishek babu

MODDIR="${1:-$MODDIR}"
LOGFILE="/data/adb/bizarre_aio/logs/samsung_dex_install.log"
mkdir -p "$(dirname "$LOGFILE")"
exec >>"$LOGFILE" 2>&1

log() { echo "[$(date '+%H:%M:%S')] $*"; }

log "=== samsung_dex install.sh ==="
log "MODDIR=$MODDIR"

MOD_APK="$MODDIR/system/priv-app/SecSettings/SecSettings.apk"
if [ -f "$MOD_APK" ]; then
    chmod 755 "$MODDIR/system/priv-app/SecSettings" 2>/dev/null || true
    chmod 644 "$MOD_APK"
    chown root:root "$MOD_APK" 2>/dev/null || true
    chcon u:object_r:system_file:s0 "$MOD_APK" 2>/dev/null || true
    log "Patched SecSettings.apk ready at $MOD_APK"
else
    log "WARN: $MOD_APK not found in overlay"
fi

log "samsung_dex install.sh DONE"
