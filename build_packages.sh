#!/bin/sh
# Developer helper: packs features/* into packages/<id>.tar.gz and updates catalog.tsv.
set -eu

ROOT=$(CDPATH= cd -- "${0%/*}" && pwd)
cd "$ROOT"

mkdir -p packages
TMP_CAT="catalog.tsv.tmp"

cat > "$TMP_CAT" <<'EOF'
# id|dir|version|size_kb|sha256|status|default|name|description|sub_prompt
EOF

for fdir_path in features/*; do
  [ -d "$fdir_path" ] && [ -f "$fdir_path/feature.prop" ] || continue
  fdir="${fdir_path#features/}"

  fid="" fver="1.0.0" fstat="ready" fdef="1" fname="" fdesc="" fsub=""
  while IFS='=' read -r k v || [ -n "$k" ]; do
    case "$k" in
      id) fid="$v" ;;
      version) fver="$v" ;;
      status) fstat="$v" ;;
      default) fdef="$v" ;;
      name) fname="$v" ;;
      description) fdesc="$v" ;;
      sub_prompt) fsub="$v" ;;
    esac
  done < "$fdir_path/feature.prop"

  [ -n "$fid" ] || continue
  tgz="packages/${fid}.tar.gz"
  COPYFILE_DISABLE=1 tar -czf "$tgz" --exclude='.DS_Store' --exclude='._*' -C "$fdir_path" .
  size_kb=$(du -k "$tgz" | awk '{print $1}')
  sha=$(shasum -a 256 "$tgz" | awk '{print $1}')

  printf '%s|%s|%s|%s|%s|%s|%s|%s|%s|%s\n' \
    "$fid" "$fdir" "$fver" "$size_kb" "$sha" "$fstat" "$fdef" "$fname" "$fdesc" "$fsub" >> "$TMP_CAT"
  echo "Packed $tgz (${size_kb} KB, sha256=${sha})"
done

mv -f "$TMP_CAT" catalog.tsv
echo "Updated catalog.tsv cleanly."
