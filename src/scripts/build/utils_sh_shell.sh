install_release_tool() {
  tool_name=$1
  tool_version=$2
  tool_url=$3
  tool_asset=$4
  tool_checksum_file=$5
  tool_checksum_type=$6
  tool_archive_member=$7
  tool_binary=$8

  echo "Installing $tool_name $tool_version for linux/${TARGETARCH}"
  curl -fsSL -o "$tool_asset" "$tool_url/$tool_asset"
  curl -fsSL -o "$tool_checksum_file" "$tool_url/$tool_checksum_file"
  case "$tool_checksum_type" in
    sha384) sha384sum -c "$tool_checksum_file" ;;
    sha256)
      awk -v asset="$tool_asset" '$2 == asset || $2 == ("*" asset)' "$tool_checksum_file" > "$tool_asset.sha256"
      test -s "$tool_asset.sha256"
      sha256sum -c "$tool_asset.sha256"
      ;;
    *) echo "Unsupported checksum type: $tool_checksum_type" >&2; exit 1 ;;
  esac
  if [ -n "$tool_archive_member" ]; then
    tar -xzf "$tool_asset" "$tool_archive_member"
    tool_source=$tool_archive_member
  else
    tool_source=$tool_asset
  fi
  install -m 0755 "$tool_source" "/out/$tool_binary"
  echo "Completed installing $tool_name $tool_version"
}
