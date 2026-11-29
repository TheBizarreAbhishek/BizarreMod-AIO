#!/system/bin/sh
# BizarreMod AIO - Shared Interactive Menu (customize.sh & action.sh)

msg() {
  if command -v ui_print >/dev/null 2>&1; then
    ui_print "$1"
  else
    echo "$1"
  fi
}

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

run_sync() {
  local modpath="$1" cfg_file="$2" cat_file="$3"
  local fid fdir fver fkb fsha fstat fdef fname fdesc fsub en res
  msg " "
  msg "=========================================="
  msg "  SYNCING SUB-MODULES FROM GITHUB"
  msg "=========================================="
  sh "$modpath/fetch.sh" catalog >/dev/null 2>&1
  [ -f "$cfg_file" ] && . "$cfg_file"

  while IFS='|' read -r fid fdir fver fkb fsha fstat fdef fname fdesc fsub || [ -n "$fid" ]; do
    case "$fid" in \#*|"") continue ;; esac
    [ "$fstat" = "template" ] && continue
    eval "en=\${FEAT_${fid}:-0}"
    [ "$en" = "1" ] || continue

    msg " "
    msg "=========================================="
    msg "  $fname (v$fver)"
    msg "=========================================="
    res=$(sh "$modpath/fetch.sh" install "$fid" 2>&1)
    case "$res" in
      *ALREADY_UP_TO_DATE*) msg "  [UP-TO-DATE] $fname (v$fver)" ;;
      *INSTALLED:*)         msg "  [UPDATED]    $fname -> v$fver" ;;
      *)                    msg "  [WARN]       $res" ;;
    esac
  done < "$cat_file"
}

run_reconfigure() {
  local modpath="$1" cfg_file="$2" cat_file="$3" has_saved="${4:-0}"
  local fid fdir fver fkb fsha fstat fdef fname fdesc fsub sz en installed_now defkey dtxt fetch_out

  [ -f "$cfg_file" ] && . "$cfg_file"
  : > "$cfg_file.tmp"

  msg " "
  msg "=========================================="
  if [ "$has_saved" = "1" ]; then
    msg "  RECONFIGURE SUB-MODULES"
    msg "  [Vol+] = Install / Uninstall  [Vol-] = Skip"
  else
    msg "  ON-DEMAND SUB-MODULE INSTALLER"
    msg "  [Vol+] = Download & Install   [Vol-] = Skip"
  fi
  msg "=========================================="

  while IFS='|' read -r fid fdir fver fkb fsha fstat fdef fname fdesc fsub || [ -n "$fid" ]; do
    case "$fid" in \#*|"") continue ;; esac

    if [ "$fstat" = "template" ]; then
      msg " "
      msg "  [Coming Soon] $fname"
      msg "    $fdesc"
      echo "FEAT_${fid}=0" >> "$cfg_file.tmp"
      continue
    fi

    sz=$(fmt_size "$fkb")
    eval "en=\${FEAT_${fid}:-0}"
    installed_now=0
    if [ "$has_saved" = "1" ] && [ "$en" = "1" ]; then
      installed_now=1
    fi

    msg " "
    msg "=========================================="
    msg "  $fname (v$fver • $sz)"
    msg "=========================================="
    msg "  $fdesc"

    if [ "$installed_now" = "1" ]; then
      msg "  [STATUS: INSTALLED]"
      msg "  -> [Vol+] UNINSTALL   [Vol-] SKIP / Keep  (15s default: KEEP)"
      if choose_vol 15 DOWN; then
        sh "$modpath/fetch.sh" remove "$fid" >/dev/null 2>&1
        echo "FEAT_${fid}=0" >> "$cfg_file.tmp"
        msg "  [UNINSTALLED] $fname"
      else
        echo "FEAT_${fid}=1" >> "$cfg_file.tmp"
        msg "  [KEPT] $fname"
      fi
    else
      if [ "$has_saved" = "1" ]; then
        msg "  [STATUS: NOT INSTALLED]"
        msg "  -> [Vol+] INSTALL ($sz)   [Vol-] SKIP  (15s default: SKIP)"
        defkey="DOWN"
      else
        [ "$fdef" = "1" ] && dtxt="YES" || dtxt="NO"
        [ "$fdef" = "1" ] && defkey="UP" || defkey="DOWN"
        msg "  -> [Vol+] INSTALL & Fetch ($sz)   [Vol-] SKIP  (15s default: $dtxt)"
      fi

      if choose_vol 15 "$defkey"; then
        msg "  [FETCH] Downloading $fid ($sz)..."
        fetch_out=$(sh "$modpath/fetch.sh" install "$fid" 2>&1)
        if [ $? -eq 0 ]; then
          msg "  [OK] Installed $fname"
          echo "FEAT_${fid}=1" >> "$cfg_file.tmp"
        else
          msg "  [WARN] $fetch_out — kept selected for retry"
          echo "FEAT_${fid}=1" >> "$cfg_file.tmp"
        fi
      else
        echo "FEAT_${fid}=0" >> "$cfg_file.tmp"
        msg "  [SKIPPED] $fname"
      fi
    fi
  done < "$cat_file"

  mv -f "$cfg_file.tmp" "$cfg_file"
}

apply_live_all() {
  local modpath="$1" cfg_file="$2"
  [ -f "$cfg_file" ] && . "$cfg_file"

  msg " "
  msg "- Composing merged configs & overlays..."
  sh "$modpath/compose.sh" --live

  if [ "${FEAT_camera:-0}" = "1" ] && [ -f "$modpath/features/01_camera/apply.sh" ]; then
    msg "- Applying Camera Pro mounts live..."
    sh "$modpath/features/01_camera/apply.sh" --live 2>&1 | while IFS= read -r l; do
      [ -n "$l" ] && msg "  $l"
    done
  fi

  if [ "${FEAT_smooth_ui:-0}" = "1" ] && [ -f "$modpath/features/03_smooth_ui/service.sh" ]; then
    msg "- Applying GPU Booster & Smooth UI runtime tuning..."
    sh "$modpath/features/03_smooth_ui/service.sh" --now 2>/dev/null
  fi

  if [ "${FEAT_debloater:-0}" = "1" ] && [ -f "$modpath/features/04_debloater/service.sh" ]; then
    msg "- Syncing Samsung Debloater..."
    sh "$modpath/features/04_debloater/service.sh" --now 2>/dev/null
  fi
}
