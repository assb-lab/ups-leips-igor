#!/bin/bash
# Install a Finder alias to the checkout; preserve replaced procedures in backups.
set -euo pipefail

if [[ "$(uname -s)" != "Darwin" ]]; then
    echo "このスクリプトは macOS 専用です。" >&2
    exit 1
fi

repo_root="$(cd "$(dirname "$0")/.." && pwd -P)"
source_ipf="${repo_root}/Macro_VersaProbe.ipf"
procedures_dir="${ULI_IGOR_PROCEDURES_DIR:-${HOME}/Documents/WaveMetrics/Igor Pro 8 User Files/Igor Procedures}"

if [[ ! -f "$source_ipf" || ! -d "$procedures_dir" ]]; then
    echo "手順ファイルまたは Igor Procedures フォルダが見つかりません。" >&2
    exit 1
fi
procedures_dir="$(cd "$procedures_dir" && pwd -P)"
if [[ "$procedures_dir" == "$repo_root" ]]; then
    echo "リポジトリ自身をインストール先にはできません。" >&2
    exit 1
fi

version="$(awk '$1 == "//" && $2 == "Macro" && $3 == "versa" && $4 == "Probe" { sub(/^v/, "", $5); print $5 }' "$source_ipf")"
if [[ ! "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    echo "マクロのバージョンを読み取れませんでした。" >&2
    exit 1
fi
alias_name="Macro_VersaProbe_v${version//./_}.ipf"
alias_path="${procedures_dir}/${alias_name}"

# Only the canonical filename and exact versioned names belong to this tool.
existing=()
while IFS= read -r -d '' path; do
    name="${path##*/}"
    if [[ "$name" != "Macro_VersaProbe.ipf" && ! "$name" =~ ^Macro_VersaProbe_v[0-9]+_[0-9]+_[0-9]+\.ipf$ ]]; then
        continue
    fi
    if [[ -d "$path" ]]; then
        echo "同名のディレクトリがあるため中止します: ${path}" >&2
        exit 1
    fi
    existing+=("$path")
done < <(find "$procedures_dir" -maxdepth 1 -name 'Macro_VersaProbe*.ipf' -print0)

# Prepare the alias before changing any of the user's existing procedures.
temp_dir="$(mktemp -d "${procedures_dir}/.ups-leips-alias.XXXXXX")"
temp_alias="${temp_dir}/${alias_name}"
cleanup() {
    rm -f -- "$temp_alias"
    rmdir -- "$temp_dir" 2>/dev/null || true
}
trap cleanup EXIT
if ! osascript - "$source_ipf" "$temp_dir" "$alias_name" >/dev/null <<'APPLESCRIPT'
on run argv
    set sourcePath to item 1 of argv
    set destPath to item 2 of argv
    set aliasName to item 3 of argv
    tell application "Finder"
        set sourceFile to POSIX file sourcePath as alias
        set destFolder to POSIX file destPath as alias
        make new alias file at destFolder to sourceFile with properties {name:aliasName}
    end tell
end run
APPLESCRIPT
then
    echo "Finder エイリアスを作成できません。既存ファイルは変更していません。" >&2
    exit 1
fi
if [[ ! -f "$temp_alias" ]]; then
    echo "作成したエイリアスを確認できません。既存ファイルは変更していません。" >&2
    exit 1
fi

# Backups live outside Igor Procedures to avoid loading duplicate definitions.
if (( ${#existing[@]} > 0 )); then
    backup_root="${procedures_dir%/*}/ups-leips-igor-backups"
    mkdir -p -- "$backup_root"
    backup_dir="$(mktemp -d "${backup_root}/$(date +%Y%m%d-%H%M%S).XXXXXX")"
    for path in "${existing[@]}"; do
        cp -pP -- "$path" "${backup_dir}/${path##*/}"
    done
    printf '既存ファイルのバックアップ: %s\n' "$backup_dir"
fi

mv -f -- "$temp_alias" "$alias_path"
# Bash 3.2 treats an empty array expansion as unset under nounset.
if (( ${#existing[@]} > 0 )); then
    for path in "${existing[@]}"; do
        if [[ "$path" != "$alias_path" ]]; then
            rm -f -- "$path"
        fi
    done
fi
printf 'バージョン: %s\nエイリアス: %s\n参照先: %s\n' "$version" "$alias_path" "$source_ipf"
