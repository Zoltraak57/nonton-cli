#!/bin/sh
# Indonesian entry point for the nonton-cli installer.
set -eu

default_url="${NONTON_INSTALL_URL:-https://raw.githubusercontent.com/Zoltraak57/nonton-cli/main}"

_dir=""
if [ -f "$0" ]; then
    _dir="$(CDPATH= cd -- "$(dirname -- "$0")" 2>/dev/null && pwd)" || _dir=""
fi

if [ -n "$_dir" ] && [ -f "$_dir/install.sh" ]; then
    exec sh "$_dir/install.sh" "$@" --lang id
fi

_tmp_script=""
cleanup() {
    if [ -n "$_tmp_script" ]; then
        rm -f "$_tmp_script"
    fi
    return 0
}
trap cleanup EXIT HUP INT TERM

_tmp_script="$(mktemp 2>/dev/null || mktemp -t nonton-install)" || {
    printf '%s\n' 'install.id.sh: gagal membuat file sementara.' >&2
    exit 1
}
if ! curl -fsSL --max-time 30 "$default_url/install.sh" \
    -o "$_tmp_script" 2>/dev/null; then
    printf '%s\n' 'install.id.sh: gagal mengunduh install.sh.' >&2
    exit 1
fi
if ! sh -n "$_tmp_script" 2>/dev/null; then
    printf '%s\n' 'install.id.sh: install.sh hasil unduhan tidak valid.' >&2
    exit 1
fi

sh "$_tmp_script" "$@" --lang id
