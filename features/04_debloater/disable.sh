#!/system/bin/sh
P=${0%/*}
CONFIG_DIR="/sdcard/SamsungDebloater"

restore_list() {
  local file="$1"
  [ -f "$file" ] || return 0
  while IFS= read -r pkg || [ -n "$pkg" ]; do
    case "$pkg" in \#*|"") continue ;; esac
    pkg=$(echo "$pkg" | tr -d ' \r\n')
    [ -n "$pkg" ] || continue
    cmd package install-existing "$pkg" >/dev/null 2>&1 || pm install-existing "$pkg" >/dev/null 2>&1
  done < "$file"
}

restore_list "$P/packages.txt"
restore_list "$P/extra_packages.txt"
restore_list "$CONFIG_DIR/packages_backup.txt"
restore_list "$CONFIG_DIR/extra_packages_backup.txt"
exit 0
