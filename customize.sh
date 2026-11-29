#!/system/bin/sh
SKIPUNZIP=1

CFG_DIR="/data/adb/bizarre_aio"
CFG_FILE="$CFG_DIR/config.env"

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

ui_print " "
ui_print "- Extracting BizarreMod AIO..."
unzip -oq "$ZIPFILE" -x 'META-INF/*' -d "$MODPATH" || abort "! Failed to extract module"

mkdir -p "$CFG_DIR" 2>/dev/null
[ -f "$CFG_FILE" ] && . "$CFG_FILE"

reconfigure=1
if [ -f "$CFG_FILE" ]; then
  ui_print " "
  ui_print "- Saved configuration detected!"
  ui_print "  [Vol+] Reconfigure features"
  ui_print "  [Vol-] Keep previous selection (auto in 10s)"
  if choose_vol 10 DOWN; then
    reconfigure=1
  else
    reconfigure=0
    ui_print "  -> Keeping saved configuration."
  fi
fi

if [ "$reconfigure" = "1" ]; then
  : > "$CFG_FILE.tmp"
  ui_print " "
  ui_print "=========================================="
  ui_print "  SELECT FEATURES TO INSTALL"
  ui_print "  [Vol+] = YES / Enable   [Vol-] = NO / Skip"
  ui_print "=========================================="

  for fdir in "$MODPATH/features"/*; do
    [ -d "$fdir" ] && [ -f "$fdir/feature.prop" ] || continue
    fid=""; fname=""; fdesc=""; fdef="1"; fstat="ready"; fsub=""
    while IFS='=' read -r k v || [ -n "$k" ]; do
      case "$k" in
        id) fid="$v" ;;
        name) fname="$v" ;;
        description) fdesc="$v" ;;
        default) fdef="$v" ;;
        status) fstat="$v" ;;
        sub_prompt) fsub="$v" ;;
      esac
    done < "$fdir/feature.prop"
    [ -n "$fid" ] || continue

    if [ "$fstat" = "template" ]; then
      ui_print " "
      ui_print "  [Coming Soon] $fname"
      ui_print "    $fdesc"
      echo "FEAT_${fid}=0" >> "$CFG_FILE.tmp"
      continue
    fi

    ui_print " "
    ui_print "* $fname"
    ui_print "  $fdesc"
    [ "$fdef" = "1" ] && dtxt="YES" || dtxt="NO"
    ui_print "  -> [Vol+] Enable   [Vol-] Skip  (15s default: $dtxt)"

    [ "$fdef" = "1" ] && defkey="UP" || defkey="DOWN"
    if choose_vol 15 "$defkey"; then
      echo "FEAT_${fid}=1" >> "$CFG_FILE.tmp"
      ui_print "  [ENABLED] $fname"
      if [ -n "$fsub" ] && [ "$fid" = "debloater" ]; then
        ui_print " "
        ui_print "  ? $fsub"
        ui_print "    [Vol+] Enable Extra Debloat   [Vol-] Keep Safe List Only (12s default: NO)"
        if choose_vol 12 DOWN; then
          echo "FEAT_debloater_extra=1" >> "$CFG_FILE.tmp"
          ui_print "    [ENABLED] Extra Aggressive Debloat"
        else
          echo "FEAT_debloater_extra=0" >> "$CFG_FILE.tmp"
          ui_print "    [SKIPPED] Extra Aggressive Debloat"
        fi
      fi
    else
      echo "FEAT_${fid}=0" >> "$CFG_FILE.tmp"
      [ "$fid" = "debloater" ] && echo "FEAT_debloater_extra=0" >> "$CFG_FILE.tmp"
      ui_print "  [SKIPPED] $fname"
    fi
  done
  mv -f "$CFG_FILE.tmp" "$CFG_FILE"
fi

# Capture clean stock FF before disabling overlapping standalone modules if needed
sh "$MODPATH/compose.sh" --early

# Disable superseded standalone modules cleanly so nothing conflicts
. "$CFG_FILE"
for oldmod in bizarre_m35x_camera bizarre_m35x_blur samsung_debloater; do
  olddir="/data/adb/modules/$oldmod"
  [ -d "$olddir" ] || continue
  case "$oldmod" in
    bizarre_m35x_camera) [ "${FEAT_camera:-0}" = "1" ] && touch "$olddir/disable" ;;
    bizarre_m35x_blur)   [ "${FEAT_blur:-0}" = "1" ] || [ "${FEAT_smooth_ui:-0}" = "1" ] && touch "$olddir/disable" ;;
    samsung_debloater)   [ "${FEAT_debloater:-0}" = "1" ] && touch "$olddir/disable" ;;
  esac
done

ui_print " "
ui_print "- Composing merged configs & overlays..."
sh "$MODPATH/compose.sh" --live

# Run live setup for enabled features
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
for sc in "$MODPATH"/*.sh "$MODPATH"/features/*/*.sh; do
  [ -f "$sc" ] && chmod 755 "$sc"
done
[ -f "$MODPATH/system/bin/debloater" ] && chmod 755 "$MODPATH/system/bin/debloater"

ui_print " "
ui_print "=========================================="
ui_print "  BizarreMod AIO Installed!"
ui_print "  Manage anytime via KernelSU WebUI."
ui_print "  Reboot recommended for full boot hooks."
ui_print "=========================================="
