#!/system/bin/sh
P=${0%/*}
MODE="${1:-boot}"
CONFIG_DIR="/sdcard/SamsungDebloater"
WHITELIST="$CONFIG_DIR/whitelist.txt"
BLACKLIST="$CONFIG_DIR/blacklist.txt"
SUITE_CFG="/data/adb/bizarre_aio/config.env"

sync_debloat() {
  mkdir -p "$CONFIG_DIR" 2>/dev/null
  [ -f "$P/packages.txt" ] && cp "$P/packages.txt" "$CONFIG_DIR/packages_backup.txt"
  [ -f "$P/extra_packages.txt" ] && cp "$P/extra_packages.txt" "$CONFIG_DIR/extra_packages_backup.txt"

  [ -f "$SUITE_CFG" ] && . "$SUITE_CFG"
  [ "${FEAT_debloater_extra:-0}" = "1" ] && touch "$P/extra_enabled" || rm -f "$P/extra_enabled"

  is_whitelisted() {
    local target="$1"
    [ -f "$WHITELIST" ] || return 1
    while IFS= read -r line || [ -n "$line" ]; do
      case "$line" in \#*|"") continue ;; esac
      line=$(echo "$line" | tr -d ' \r\n')
      [ "$line" = "$target" ] && return 0
    done < "$WHITELIST"
    return 1
  }

  debloat_file() {
    local file="$1"
    [ -f "$file" ] || return 0
    while IFS= read -r pkg || [ -n "$pkg" ]; do
      case "$pkg" in \#*|"") continue ;; esac
      pkg=$(echo "$pkg" | tr -d ' \r\n')
      [ -n "$pkg" ] || continue
      if is_whitelisted "$pkg"; then
        cmd package install-existing "$pkg" >/dev/null 2>&1
        continue
      fi
      pm list packages --user 0 | grep -q "^package:${pkg}$" && pm uninstall --user 0 "$pkg" >/dev/null 2>&1
    done < "$file"
  }

  debloat_file "$P/packages.txt"
  [ "${FEAT_debloater_extra:-0}" = "1" ] && debloat_file "$P/extra_packages.txt"
  debloat_file "$BLACKLIST"
}

if [ "$MODE" = "--now" ]; then
  sync_debloat
else
  (
    t=0
    while [ "$(getprop sys.boot_completed)" != "1" ] && [ "$t" -lt 120 ]; do
      sleep 3; t=$((t + 3))
    done
    sleep 8
    sync_debloat
  ) </dev/null >/dev/null 2>&1 &
fi
