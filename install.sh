#!/bin/sh
# nonton-cli installer — POSIX sh. No sudo, no system-wide install, no shell rc
# edits. Works from a checkout or standalone through curl.
set -eu

prefix=""
lang=""
assume_yes=0
check_deps=1
want_help=0
want_interactive=0
install_backends=1
backends_failed=0
unknown=""
arg_error=""

default_url="${NONTON_INSTALL_URL:-https://raw.githubusercontent.com/Zoltraak57/nonton-cli/main}"
ani_install_url="${NONTON_ANI_INSTALL_URL:-https://raw.githubusercontent.com/Zoltraak57/ani-id-cli/main}"
film_install_url="${NONTON_FILM_INSTALL_URL:-https://raw.githubusercontent.com/Zoltraak57/lk21-cli/master}"

t() {
    case "$lang:$1" in
        en:help_usage) printf '%s' 'Usage: sh install.sh [options]' ;;
        id:help_usage) printf '%s' 'Pemakaian: sh install.sh [opsi]' ;;
        en:help_prefix) printf '%s' '  --prefix DIR              Install directory (default: ~/.local/bin)' ;;
        id:help_prefix) printf '%s' '  --prefix DIR              Folder instalasi (default: ~/.local/bin)' ;;
        en:help_lang) printf '%s' '  --lang en|id              Installer language (default: from locale)' ;;
        id:help_lang) printf '%s' '  --lang en|id              Bahasa installer (default: dari locale)' ;;
        en:help_yes) printf '%s' '  --yes                     Skip the confirmation' ;;
        id:help_yes) printf '%s' '  --yes                     Lewati konfirmasi' ;;
        en:help_nodeps) printf '%s' '  --no-deps                 Skip dependency checks' ;;
        id:help_nodeps) printf '%s' '  --no-deps                 Lewati pemeriksaan dependensi' ;;
        en:help_nobackends) printf '%s' '  --no-backends             Do not install ani-id-cli or lk21-cli' ;;
        id:help_nobackends) printf '%s' '  --no-backends             Jangan pasang ani-id-cli atau lk21-cli' ;;
        en:help_interactive) printf '%s' '  --interactive             Ask for confirmation when the script is run from a file' ;;
        id:help_interactive) printf '%s' '  --interactive             Minta konfirmasi saat skrip dijalankan dari file' ;;
        en:help_help) printf '%s' '  -h, --help                Show this help' ;;
        id:help_help) printf '%s' '  -h, --help                Tampilkan bantuan ini' ;;
        en:confirm_install) printf '%s' 'Install nonton-cli' ;;
        id:confirm_install) printf '%s' 'Pasang nonton-cli' ;;
        en:confirm_backends) printf '%s' 'Install nonton-cli and its backends' ;;
        id:confirm_backends) printf '%s' 'Pasang nonton-cli dan backend-nya' ;;
        en:confirm_to) printf '%s' 'to' ;;
        id:confirm_to) printf '%s' 'ke' ;;
        en:backend_check) printf '%s' 'Checking backends...' ;;
        id:backend_check) printf '%s' 'Memeriksa backend...' ;;
        en:backend_present) printf '%s' 'Already installed:' ;;
        id:backend_present) printf '%s' 'Sudah terpasang:' ;;
        en:backend_installing) printf '%s' 'Installing' ;;
        id:backend_installing) printf '%s' 'Memasang' ;;
        en:backend_failed) printf '%s' 'Could not install' ;;
        id:backend_failed) printf '%s' 'Gagal memasang' ;;
        en:cancelled) printf '%s' 'Cancelled.' ;;
        id:cancelled) printf '%s' 'Dibatalkan.' ;;
        en:err_unknown) printf '%s' 'Unknown option' ;;
        id:err_unknown) printf '%s' 'Opsi tidak dikenal' ;;
        en:err_arg) printf '%s' 'requires an argument' ;;
        id:err_arg) printf '%s' 'butuh nilai' ;;
        en:err_source) printf '%s' 'Source is not a valid nonton-cli script' ;;
        id:err_source) printf '%s' 'Sumber bukan skrip nonton-cli yang valid' ;;
        en:err_pipe) printf '%s' 'Cannot ask for confirmation while the installer is piped; pass --yes instead.' ;;
        id:err_pipe) printf '%s' 'Tidak bisa meminta konfirmasi saat installer lewat pipe; pakai --yes.' ;;
        en:err_download) printf '%s' 'Could not download' ;;
        id:err_download) printf '%s' 'Gagal mengunduh' ;;
        en:err_temp) printf '%s' 'Could not create a temporary folder' ;;
        id:err_temp) printf '%s' 'Gagal membuat folder sementara' ;;
        en:dep_missing) printf '%s' 'Missing dependency:' ;;
        id:dep_missing) printf '%s' 'Dependensi belum ada:' ;;
        en:dep_optional) printf '%s' 'Optional tool:' ;;
        id:dep_optional) printf '%s' 'Alat opsional:' ;;
        en:dep_backend) printf '%s' 'Backend not found:' ;;
        id:dep_backend) printf '%s' 'Backend belum ada:' ;;
        en:dep_hint) printf '%s' 'Install it with your package manager.' ;;
        id:dep_hint) printf '%s' 'Pasang dengan package manager kamu.' ;;
        en:err_install) printf '%s' 'Could not install' ;;
        id:err_install) printf '%s' 'Gagal memasang' ;;
        en:err_verify) printf '%s' 'Installed script failed its version check' ;;
        id:err_verify) printf '%s' 'Skrip terpasang gagal dicek versinya' ;;
        en:installed) printf '%s' 'Installed:' ;;
        id:installed) printf '%s' 'Terpasang:' ;;
        en:done) printf '%s' 'Done. Run:' ;;
        id:done) printf '%s' 'Selesai. Jalankan:' ;;
        en:path_warning) printf '%s' 'is not in PATH. Add this to your shell config:' ;;
        id:path_warning) printf '%s' 'belum ada di PATH. Tambahkan ini ke config shell:' ;;
        *) printf '%s' "$1" ;;
    esac
}

usage() {
    printf '%s\n\n' "$(t help_usage)"
    printf '%s\n' "$(t help_prefix)"
    printf '%s\n' "$(t help_lang)"
    printf '%s\n' "$(t help_yes)"
    printf '%s\n' "$(t help_nodeps)"
    printf '%s\n' "$(t help_nobackends)"
    printf '%s\n' "$(t help_interactive)"
    printf '%s\n' "$(t help_help)"
}

ask() {
    _ask_prompt="$1"
    _ask_default="$2"
    printf '%s' "$_ask_prompt" >&2
    if ! IFS= read -r _ask_answer; then
        printf '%s' '__nonton_eof__'
        return 0
    fi
    [ -z "$_ask_answer" ] && _ask_answer="$_ask_default"
    printf '%s' "$_ask_answer"
}

dep_hint() {
    _dep_name="$1"
    if command -v apt-get >/dev/null 2>&1; then
        printf '  sudo apt install %s\n' "$_dep_name" >&2
    elif command -v pacman >/dev/null 2>&1; then
        printf '  sudo pacman -S %s\n' "$_dep_name" >&2
    elif command -v dnf >/dev/null 2>&1; then
        printf '  sudo dnf install %s\n' "$_dep_name" >&2
    elif command -v brew >/dev/null 2>&1; then
        printf '  brew install %s\n' "$_dep_name" >&2
    elif command -v pkg >/dev/null 2>&1; then
        printf '  pkg install %s\n' "$_dep_name" >&2
    else
        printf '  %s %s\n' "$(t dep_hint)" "$_dep_name" >&2
    fi
}

check_deps() {
    if ! command -v curl >/dev/null 2>&1; then
        printf '%s curl\n' "$(t dep_missing)" >&2
        dep_hint curl
    fi
    if ! command -v fzf >/dev/null 2>&1; then
        printf '%s fzf\n' "$(t dep_optional)" >&2
        dep_hint fzf
    fi
    if [ "$install_backends" = 0 ]; then
        for _backend in ani-id-cli lk21-cli; do
            if ! command -v "$_backend" >/dev/null 2>&1; then
                printf '%s %s\n' "$(t dep_backend)" "$_backend" >&2
            fi
        done
    fi
    return 0
}

dir_in_path() {
    _want_dir="$1"
    [ -d "$_want_dir" ] || return 1
    _want_real="$(CDPATH= cd -- "$_want_dir" 2>/dev/null && pwd -P)" ||
        _want_real="$_want_dir"
    _path_ifs="$IFS"
    IFS=:
    set -f
    for _entry in ${PATH:-}; do
        [ -z "$_entry" ] && _entry="."
        _entry_real="$(CDPATH= cd -- "$_entry" 2>/dev/null && pwd -P)" ||
            _entry_real="$_entry"
        if [ "$_entry_real" = "$_want_real" ]; then
            IFS="$_path_ifs"
            set +f
            return 0
        fi
    done
    IFS="$_path_ifs"
    set +f
    return 1
}

backend_installed() {
    command -v "$1" >/dev/null 2>&1 && return 0
    [ -f "$prefix/$1" ] && [ -x "$prefix/$1" ] && return 0
    return 1
}

install_backend() {
    _name="$1"
    _url="$2"
    if backend_installed "$_name"; then
        printf '%s %s\n' "$(t backend_present)" "$_name"
        return 0
    fi
    printf '%s %s\n' "$(t backend_installing)" "$_name"
    _tmp_backend="$(mktemp -d 2>/dev/null || mktemp -d -t nonton-backend)" || {
        _tmp_backend=""
        return 1
    }
    if ! curl -fsSL --max-time 30 "$_url/install.sh" \
        -o "$_tmp_backend/install.sh" 2>/dev/null ||
        ! sh -n "$_tmp_backend/install.sh" 2>/dev/null ||
        ! grep -q "$_name" "$_tmp_backend/install.sh"; then
        rm -rf "$_tmp_backend"
        _tmp_backend=""
        return 1
    fi
    if [ "$check_deps" = 0 ]; then
        sh "$_tmp_backend/install.sh" --prefix "$prefix" --lang "$lang" \
            --yes --no-deps </dev/null
    else
        sh "$_tmp_backend/install.sh" --prefix "$prefix" --lang "$lang" \
            --yes </dev/null
    fi || {
        _status=$?
        rm -rf "$_tmp_backend"
        _tmp_backend=""
        return "$_status"
    }
    rm -rf "$_tmp_backend"
    _tmp_backend=""
    backend_installed "$_name"
}

while [ $# -gt 0 ]; do
    case "$1" in
        --prefix)
            if [ $# -lt 2 ]; then
                arg_error="$1"
                break
            fi
            prefix="$2"
            shift 2
            ;;
        --prefix=*) prefix="${1#*=}" ; shift ;;
        --lang)
            if [ $# -lt 2 ]; then
                arg_error="$1"
                break
            fi
            lang="$2"
            shift 2
            ;;
        --lang=*) lang="${1#*=}" ; shift ;;
        --yes) assume_yes=1 ; shift ;;
        --no-deps) check_deps=0 ; shift ;;
        --no-backends) install_backends=0 ; shift ;;
        --interactive) want_interactive=1 ; shift ;;
        -h | --help) want_help=1 ; shift ;;
        --) shift ; break ;;
        *) unknown="$1" ; break ;;
    esac
done

if [ -z "$lang" ]; then
    _locale="${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}"
    case "$_locale" in
        id* | ID*) lang=id ;;
        *) lang=en ;;
    esac
else
    case "$lang" in
        en | id) ;;
        *)
            printf 'install.sh: --lang must be en or id\n' >&2
            exit 1
            ;;
    esac
fi

if [ -n "$arg_error" ]; then
    printf '%s %s\n' "$arg_error" "$(t err_arg)" >&2
    usage >&2
    exit 1
fi

if [ -n "$unknown" ]; then
    printf '%s: %s\n' "$(t err_unknown)" "$unknown" >&2
    usage >&2
    exit 1
fi

if [ "$want_help" = 1 ]; then
    usage
    exit 0
fi

if [ -z "$prefix" ]; then
    case "${PREFIX:-}" in
        /data/data/com.termux/*) prefix="$PREFIX/bin" ;;
        *) prefix="${HOME:-}/.local/bin" ;;
    esac
fi
case "$prefix" in
    "~") prefix="${HOME:-}" ;;
    "~/"*) prefix="${HOME:-}/${prefix#~/}" ;;
esac
while [ "$prefix" != "/" ] && [ "${prefix%/}" != "$prefix" ]; do
    prefix="${prefix%/}"
done
if [ -z "$prefix" ]; then
    printf '%s\n' "$(t err_install)" >&2
    exit 1
fi

_tmp_src=""
_tmp_backend=""
_stage=""
cleanup() {
    if [ -n "$_tmp_src" ]; then
        rm -rf "$_tmp_src"
    fi
    if [ -n "$_tmp_backend" ]; then
        rm -rf "$_tmp_backend"
    fi
    if [ -n "$_stage" ] && [ -e "$_stage" ]; then
        rm -f "$_stage"
    fi
    return 0
}
trap cleanup EXIT HUP INT TERM

src_dir=""
if [ -f "$0" ]; then
    _dir="$(CDPATH= cd -- "$(dirname -- "$0")" 2>/dev/null && pwd)" || _dir=""
    if [ -n "$_dir" ] && [ -f "$_dir/nonton-cli" ]; then
        src_dir="$_dir"
    fi
fi

if [ -z "$src_dir" ]; then
    if ! command -v curl >/dev/null 2>&1; then
        printf '%s curl\n' "$(t dep_missing)" >&2
        exit 1
    fi
    _tmp_src="$(mktemp -d 2>/dev/null || mktemp -d -t nonton-install-src)" || {
        printf '%s\n' "$(t err_temp)" >&2
        exit 1
    }
    if ! curl -fsSL --max-time 30 "$default_url/nonton-cli" \
        -o "$_tmp_src/nonton-cli" 2>/dev/null; then
        printf '%s: nonton-cli\n' "$(t err_download)" >&2
        exit 1
    fi
    src_dir="$_tmp_src"
fi

if ! sh -n "$src_dir/nonton-cli" 2>/dev/null ||
    ! head -n 1 "$src_dir/nonton-cli" | grep -q '^#!/bin/sh' ||
    ! grep -q '^# nonton-cli' "$src_dir/nonton-cli"; then
    printf '%s: nonton-cli\n' "$(t err_source)" >&2
    exit 1
fi

if [ "$check_deps" = 1 ]; then
    check_deps
fi

interactive=0
if [ "$assume_yes" = 0 ]; then
    if [ "$want_interactive" = 1 ]; then
        interactive=1
    elif [ -t 0 ]; then
        interactive=1
    fi
fi

script_from_file=0
if [ -f "$0" ] && grep -q '^# nonton-cli installer' "$0" 2>/dev/null; then
    script_from_file=1
fi

if [ "$interactive" = 1 ]; then
    _confirm_prompt="$(printf '%s %s %s? [Y/n]: ' \
        "$(t "$([ "$install_backends" = 1 ] && echo confirm_backends || echo confirm_install)")" \
        "$(t confirm_to)" "$prefix")"
    if [ "$script_from_file" = 0 ]; then
        printf '%s\n' "$(t err_pipe)" >&2
        printf '%s\n' "$(t cancelled)" >&2
        exit 1
    fi
    _confirm="$(ask "$_confirm_prompt" y)"
    case "$_confirm" in
        n | N | no | NO | tidak | Tidak | __nonton_eof__)
            printf '%s\n' "$(t cancelled)" >&2
            exit 0
            ;;
    esac
fi

mkdir -p "$prefix" ||
    { printf '%s: %s\n' "$(t err_install)" "$prefix" >&2; exit 1; }
_stage="$prefix/.nonton-cli.install.$$"
if command -v install >/dev/null 2>&1; then
    install -m 755 "$src_dir/nonton-cli" "$_stage" ||
        { printf '%s: nonton-cli\n' "$(t err_install)" >&2; exit 1; }
else
    cp "$src_dir/nonton-cli" "$_stage" &&
        chmod 755 "$_stage" ||
        { printf '%s: nonton-cli\n' "$(t err_install)" >&2; exit 1; }
fi

_got="$(NONTON_LANG=id "$_stage" -V 2>/dev/null)" || _got=""
[ -n "$_got" ] || {
    printf '%s: nonton-cli\n' "$(t err_verify)" >&2
    exit 1
}

if ! mv -f "$_stage" "$prefix/nonton-cli"; then
    printf '%s: nonton-cli\n' "$(t err_install)" >&2
    exit 1
fi
_stage=""
printf '%s %s\n' "$(t installed)" "$prefix/nonton-cli"

ln -sf nonton-cli "$prefix/nonton-cli-en" ||
    { printf '%s: nonton-cli-en\n' "$(t err_install)" >&2; exit 1; }

_got="$(NONTON_LANG=en "$prefix/nonton-cli-en" -V 2>/dev/null)" || _got=""
[ -n "$_got" ] || {
    printf '%s: nonton-cli-en\n' "$(t err_verify)" >&2
    exit 1
}

if [ "$install_backends" = 1 ]; then
    printf '%s\n' "$(t backend_check)"
    install_backend ani-id-cli "$ani_install_url" || {
        backends_failed=1
        printf '%s %s\n' "$(t backend_failed)" ani-id-cli >&2
        printf '  curl -fsSL %s/install.sh | sh -s -- --prefix "%s" --lang %s --yes\n' \
            "$ani_install_url" "$prefix" "$lang" >&2
    }
    install_backend lk21-cli "$film_install_url" || {
        backends_failed=1
        printf '%s %s\n' "$(t backend_failed)" lk21-cli >&2
        printf '  curl -fsSL %s/install.sh | sh -s -- --prefix "%s" --lang %s --yes\n' \
            "$film_install_url" "$prefix" "$lang" >&2
    }
fi

if ! dir_in_path "$prefix"; then
    printf '%s %s\n' "$prefix" "$(t path_warning)" >&2
    printf '  export PATH="%s:$PATH"\n' "$prefix" >&2
fi
printf '%s nonton-cli "one piece"\n' "$(t done)"

if [ "$backends_failed" = 1 ]; then
    exit 1
fi
