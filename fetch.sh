#!/system/bin/sh
# BizarreMod AIO - Live GitHub Sub-Module Fetcher
MODDIR=${0%/*}
CFG_DIR="/data/adb/bizarre_aio"
BASE_URL="${BIZARRE_REPO_RAW:-https://raw.githubusercontent.com/TheBizarreAbhishek/BizarreMod-AIO/main}"
PKG_BASE_URL="${BIZARRE_PKG_URL:-https://github.com/TheBizarreAbhishek/BizarreMod-AIO/releases/latest/download}"
CATALOG_LOCAL="$CFG_DIR/catalog.tsv"
CATALOG_BUNDLED="$MODDIR/catalog.tsv"

mkdir -p "$CFG_DIR" "$MODDIR/features" 2>/dev/null

find_bb() {
  for b in /data/adb/ksu/bin/busybox /data/adb/ap/bin/busybox /data/adb/magisk/busybox "$(command -v busybox 2>/dev/null)"; do
    [ -n "$b" ] && [ -x "$b" ] && { echo "$b"; return 0; }
  done
  return 1
}

BB=$(find_bb)

dl_file() {
  local url="$1" dst="$2"
  rm -f "$dst.part"
  if command -v curl >/dev/null 2>&1; then
    curl -fsSL --connect-timeout 20 -o "$dst.part" "$url" 2>/dev/null && [ -s "$dst.part" ] && { mv -f "$dst.part" "$dst"; return 0; }
  fi
  if [ -n "$BB" ]; then
    "$BB" wget -T 60 -qO "$dst.part" "$url" 2>/dev/null && [ -s "$dst.part" ] && { mv -f "$dst.part" "$dst"; return 0; }
  fi
  rm -f "$dst.part"
  return 1
}

sha256_of() {
  local f="$1"
  if [ -n "$BB" ]; then
    "$BB" sha256sum "$f" 2>/dev/null | cut -d' ' -f1
  elif command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$f" 2>/dev/null | cut -d' ' -f1
  fi
}

extract_tgz() {
  local tgz="$1" dst="$2"
  mkdir -p "$dst"
  if [ -n "$BB" ]; then
    "$BB" tar -xzf "$tgz" -C "$dst"
  else
    tar -xzf "$tgz" -C "$dst"
  fi
}

fetch_catalog() {
  if dl_file "$PKG_BASE_URL/catalog.tsv" "$CATALOG_LOCAL"; then
    echo "CATALOG_LIVE_OK"
    return 0
  fi
  if dl_file "$BASE_URL/catalog.tsv?t=$(date +%s)" "$CATALOG_LOCAL"; then
    echo "CATALOG_LIVE_OK"
    return 0
  fi
  if [ -f "$CATALOG_BUNDLED" ] && [ ! -f "$CATALOG_LOCAL" ]; then
    cp "$CATALOG_BUNDLED" "$CATALOG_LOCAL"
  fi
  [ -f "$CATALOG_LOCAL" ] && { echo "CATALOG_OFFLINE_FALLBACK"; return 0; }
  echo "CATALOG_FAIL"
  return 1
}

get_catalog() {
  [ -f "$CATALOG_LOCAL" ] || fetch_catalog >/dev/null
  cat "$CATALOG_LOCAL" 2>/dev/null
}

lookup_row() {
  local target="$1"
  [ -f "$CATALOG_LOCAL" ] || fetch_catalog >/dev/null || return 1
  while IFS='|' read -r fid fdir fver fkb fsha fstat fdef fname fdesc fsub || [ -n "$fid" ]; do
    case "$fid" in \#*|"") continue ;; esac
    if [ "$fid" = "$target" ]; then
      printf '%s|%s|%s|%s|%s|%s|%s|%s|%s|%s\n' "$fid" "$fdir" "$fver" "$fkb" "$fsha" "$fstat" "$fdef" "$fname" "$fdesc" "$fsub"
      return 0
    fi
  done < "$CATALOG_LOCAL"
  return 1
}

install_feature() {
  local target="$1" row fid fdir fver fkb fsha fstat fdef fname fdesc fsub tmp_tgz got_sha dest_dir
  row=$(lookup_row "$target") || { echo "ERR: unknown module $target"; return 1; }
  IFS='|' read -r fid fdir fver fkb fsha fstat fdef fname fdesc fsub <<EOF
$row
EOF
  [ "$fstat" != "template" ] || { echo "SKIP: $fid is coming soon"; return 1; }

  dest_dir="$MODDIR/features/$fdir"
  if [ -f "$dest_dir/.pkg_installed" ]; then
    cur_sig=$(cat "$dest_dir/.pkg_installed" 2>/dev/null | head -n1)
    if [ "$cur_sig" = "${fver}|${fsha}" ]; then
      echo "ALREADY_UP_TO_DATE: $fid ($fver)"
      return 0
    fi
  fi

  tmp_tgz="$CFG_DIR/.dl_${fid}.tar.gz"
  if ! dl_file "$PKG_BASE_URL/${fid}.tar.gz" "$tmp_tgz"; then
    echo "ERR: download failed for $fid"
    return 1
  fi

  if [ -n "$fsha" ] && [ "$fsha" != "-" ]; then
    got_sha=$(sha256_of "$tmp_tgz")
    if [ -n "$got_sha" ] && [ "$got_sha" != "$fsha" ]; then
      rm -f "$tmp_tgz"
      echo "ERR: sha256 mismatch for $fid"
      return 1
    fi
  fi

  rm -rf "$dest_dir.new"
  if ! extract_tgz "$tmp_tgz" "$dest_dir.new"; then
    rm -rf "$dest_dir.new" "$tmp_tgz"
    echo "ERR: extract failed for $fid"
    return 1
  fi
  rm -f "$tmp_tgz"

  rm -rf "$dest_dir"
  mv "$dest_dir.new" "$dest_dir"
  echo "${fver}|${fsha}" > "$dest_dir/.pkg_installed"
  find "$dest_dir" -type d -exec chmod 755 {} + 2>/dev/null
  find "$dest_dir" -type f -exec chmod 644 {} + 2>/dev/null
  for sc in "$dest_dir"/*.sh "$dest_dir"/overlay_system/bin/*; do
    [ -f "$sc" ] && chmod 755 "$sc"
  done
  echo "INSTALLED: $fid ($fver)"
  return 0
}

remove_feature() {
  local target="$1" row fid fdir rest dest_dir
  row=$(lookup_row "$target") || return 1
  IFS='|' read -r fid fdir rest <<EOF
$row
EOF
  dest_dir="$MODDIR/features/$fdir"
  [ -f "$dest_dir/disable.sh" ] && sh "$dest_dir/disable.sh"
  rm -rf "$dest_dir"
  echo "REMOVED: $fid"
}

case "$1" in
  catalog) fetch_catalog ;;
  install) install_feature "$2" ;;
  remove)  remove_feature "$2" ;;
  *) echo "Usage: fetch.sh {catalog|install <id>|remove <id>}"; exit 1 ;;
esac
