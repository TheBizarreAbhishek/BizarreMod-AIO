#!/system/bin/sh
SKIPUNZIP=1

CFG_DIR="/data/adb/bizarre_aio"
CFG_FILE="$CFG_DIR/config.env"
CAT_FILE="$CFG_DIR/catalog.tsv"

ui_print " "
ui_print "=========================================="
ui_print "             BIZARREMOD AIO               "
ui_print "            Author: Abhishek babu         "
ui_print "=========================================="

MODEL=$(getprop ro.product.model)
DEV=$(getprop ro.product.device)
ONEUI=$(getprop ro.build.version.oneui)
KVER=$(uname -r)

ui_print "  Device : ${MODEL:-Unknown} (${DEV:-unknown})"
ui_print "  One UI : ${ONEUI:-unknown}"
ui_print "  Kernel : $KVER"

# Robust volume key reader for dual-input Samsung Exynos keys (gpio_keys + s2mpu15)
choose_vol() {
  local timeout="${1:-15}" default="${2:-UP}" keyfile="/dev/.bizarre_key_evt"
  local pid t=0
  rm -f "$keyfile"
  (
    getevent -lq 2>/dev/null | while IFS= read -r line; do
      case "$line" in
        *KEY_VOLUMEUP*DOWN*|*" 0073 00000001"*|*KEY_VOLUMEDOWN*DOWN*|*" 0072 00000001"*)
          echo "$line" > "$keyfile"
          break
          ;;
      esac
    done
  ) &
  pid=$!
  while kill -0 "$pid" 2>/dev/null; do
    [ -s "$keyfile" ] && break
    sleep 1
    t=$((t + 1))
    [ "$t" -ge "$timeout" ] && break
  done
  kill "$pid" 2>/dev/null
  pkill -P "$pid" getevent 2>/dev/null
  if [ -s "$keyfile" ]; then
    if grep -qiE "KEY_VOLUMEDOWN|0072" "$keyfile"; then
      rm -f "$keyfile"
      return 1
    fi
    rm -f "$keyfile"
    return 0
  fi
  rm -f "$keyfile"
  [ "$default" = "UP" ] && return 0 || return 1
}

fmt_size() {
  local kb="${1:-0}"
  if [ "$kb" -ge 1024 ] 2>/dev/null; then
    awk "BEGIN { printf \"%.1f MB\", $kb / 1024 }"
  else
    echo "${kb} KB"
  fi
}

ui_print " "
ui_print "- Extracting BizarreMod AIO core..."
unzip -oq "$ZIPFILE" -x 'META-INF/*' -d "$MODPATH" || abort "! Failed to extract module"
chmod 755 "$MODPATH/fetch.sh" "$MODPATH/compose.sh" "$MODPATH/post-fs-data.sh" "$MODPATH/service.sh" "$MODPATH/action.sh" "$MODPATH/uninstall.sh" 2>/dev/null

mkdir -p "$CFG_DIR" "$MODPATH/features" 2>/dev/null

ui_print "- Fetching live module catalog from GitHub..."
cat_res=$(sh "$MODPATH/fetch.sh" catalog 2>&1)
case "$cat_res" in
  *CATALOG_LIVE_OK*)          ui_print "  [OK] Live GitHub catalog loaded" ;;
  *CATALOG_OFFLINE_FALLBACK*) ui_print "  [..] Offline: using bundled catalog (fetch payloads later via WebUI)" ;;
  *)                          abort "! Could not load module catalog" ;;
esac

[ -f "$CFG_FILE" ] && . "$CFG_FILE"

reconfigure=1
if [ -f "$CFG_FILE" ]; then
  ui_print " "
  ui_print "- Saved configuration detected!"
  ui_print "  [Vol+] Reconfigure & select sub-modules"
  ui_print "  [Vol-] Keep previous choices (auto in 10s)"
  if choose_vol 10 DOWN; then
    reconfigure=1
  else
    reconfigure=0
    ui_print "  -> Keeping saved selection."
  fi
fi

# Preserve existing downloaded features on update if kept enabled
OLD_MOD="/data/adb/modules/bizarre_aio"
if [ "$MODPATH" != "$OLD_MOD" ] && [ -d "$OLD_MOD/features" ] && [ "$reconfigure" = "0" ]; then
  cp -af "$OLD_MOD/features/." "$MODPATH/features/" 2>/dev/null
fi

if [ "$reconfigure" = "1" ]; then
  : > "$CFG_FILE.tmp"
  ui_print " "
  ui_print "=========================================="
  ui_print "  ON-DEMAND SUB-MODULE INSTALLER"
  ui_print "  [Vol+] = Download & Install  [Vol-] = Skip"
  ui_print "=========================================="

  while IFS='|' read -r fid fdir fver fkb fsha fstat fdef fname fdesc fsub || [ -n "$fid" ]; do
    case "$fid" in \#*|"") continue ;; esac

    if [ "$fstat" = "template" ]; then
      ui_print " "
      ui_print "  [Coming Soon] $fname"
      ui_print "    $fdesc"
      echo "FEAT_${fid}=0" >> "$CFG_FILE.tmp"
      continue
    fi

    sz=$(fmt_size "$fkb")
    ui_print " "
    ui_print "=========================================="
    ui_print "  $fname (v$fver • $sz)"
    ui_print "=========================================="
    ui_print "  $fdesc"
    [ "$fdef" = "1" ] && dtxt="YES" || dtxt="NO"
    ui_print "  -> [Vol+] Install & Fetch   [Vol-] Skip  (15s default: $dtxt)"

    [ "$fdef" = "1" ] && defkey="UP" || defkey="DOWN"
    if choose_vol 15 "$defkey"; then
      ui_print "  [FETCH] Downloading $fid ($sz)..."
      fetch_out=$(sh "$MODPATH/fetch.sh" install "$fid" 2>&1)
      if [ $? -eq 0 ]; then
        ui_print "  [OK] Installed $fname"
        echo "FEAT_${fid}=1" >> "$CFG_FILE.tmp"
      else
        ui_print "  [WARN] $fetch_out — kept selected for WebUI retry"
        echo "FEAT_${fid}=1" >> "$CFG_FILE.tmp"
      fi
    else
      echo "FEAT_${fid}=0" >> "$CFG_FILE.tmp"
      ui_print "  [SKIPPED] $fname (not downloaded)"
    fi
  done < "$CAT_FILE"
  mv -f "$CFG_FILE.tmp" "$CFG_FILE"
else
  # Update mode: download only enabled modules
  ui_print " "
  ui_print "- Syncing enabled sub-modules from GitHub..."
  while IFS='|' read -r fid fdir fver fkb fsha fstat fdef fname fdesc fsub || [ -n "$fid" ]; do
    case "$fid" in \#*|"") continue ;; esac
    [ "$fstat" = "template" ] && continue
    eval "en=\${FEAT_${fid}:-0}"
    if [ "$en" = "1" ]; then
      ui_print "  [SYNC] $fname..."
      sh "$MODPATH/fetch.sh" install "$fid" >/dev/null 2>&1 || ui_print "  [WARN] Failed to fetch $fid (using cached if present)"
    fi
  done < "$CAT_FILE"
fi

# Compose configs & handle superseded standalone modules
. "$CFG_FILE"
sh "$MODPATH/compose.sh" --early

for oldmod in bizarre_m35x_camera bizarre_m35x_blur samsung_debloater; do
  olddir="/data/adb/modules/$oldmod"
  [ -d "$olddir" ] || continue
  case "$oldmod" in
    bizarre_m35x_camera) [ "${FEAT_camera:-0}" = "1" ] && touch "$olddir/disable" ;;
    bizarre_m35x_blur)   { [ "${FEAT_blur:-0}" = "1" ] || [ "${FEAT_smooth_ui:-0}" = "1" ]; } && touch "$olddir/disable" ;;
    samsung_debloater)   [ "${FEAT_debloater:-0}" = "1" ] && touch "$olddir/disable" ;;
  esac
done

ui_print " "
ui_print "- Composing merged configs & overlays..."
sh "$MODPATH/compose.sh" --live

if [ "${FEAT_camera:-0}" = "1" ] && [ -f "$MODPATH/features/01_camera/apply.sh" ]; then
  ui_print "- Applying Camera Pro mounts live..."
  sh "$MODPATH/features/01_camera/apply.sh" --live 2>&1 | while IFS= read -r l; do
    [ -n "$l" ] && ui_print "  $l"
  done
fi

if [ "${FEAT_smooth_ui:-0}" = "1" ] && [ -f "$MODPATH/features/03_smooth_ui/service.sh" ]; then
  ui_print "- Applying GPU Booster & Smooth UI runtime tuning..."
  sh "$MODPATH/features/03_smooth_ui/service.sh" --now 2>/dev/null
fi

if [ "${FEAT_debloater:-0}" = "1" ] && [ -f "$MODPATH/features/04_debloater/service.sh" ]; then
  ui_print "- Syncing Samsung Debloater..."
  sh "$MODPATH/features/04_debloater/service.sh" --now 2>/dev/null
fi

set_perm_recursive "$MODPATH" 0 0 0755 0644 2>/dev/null
for sc in "$MODPATH"/*.sh "$MODPATH"/features/*/*.sh "$MODPATH"/system/bin/* "$MODPATH"/system/xbin/* "$MODPATH"/vendor/bin/*; do
  [ -f "$sc" ] && chmod 755 "$sc"
done
[ -f "$MODPATH/system/bin/surfaceflinger" ] && chown root:shell "$MODPATH/system/bin/surfaceflinger" 2>/dev/null

ui_print " "
ui_print "=========================================="
ui_print "  BizarreMod AIO Installed!"
ui_print "  Toggle or download more mods anytime via"
ui_print "  KernelSU Manager -> WebUI."
ui_print "=========================================="
