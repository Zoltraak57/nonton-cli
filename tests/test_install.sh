# Installer end-to-end tests. No network: local checkout or file:// URLs.

_install_version() {
    sed -n 's/^version_number="\([^"]*\)".*/\1/p' "../$1" | head -n 1
}

_install_new() {
    _install_tmp="$(mktemp -d 2>/dev/null || mktemp -d -t nonton-install)"
    mkdir -p "$_install_tmp/home" "$_install_tmp/bin"
    _install_out=""
    _install_status=0
}

_install_run() {
    _install_status=0
    _install_out="$(HOME="$_install_tmp/home" PATH="/usr/bin:/bin" \
        sh ../install.sh --prefix "$_install_tmp/bin" --no-deps "$@" </dev/null 2>&1)" ||
        _install_status=$?
}

_install_clean() {
    rm -rf "$_install_tmp"
}

_install_new
_install_run --yes --lang en
assert_eq "0" "$_install_status" "installer succeeds non-interactively"
assert_eq "yes" "$([ -x "$_install_tmp/bin/nonton-cli" ] && echo yes)" \
    "installer installs nonton-cli"
assert_eq "yes" "$([ -L "$_install_tmp/bin/nonton-cli-en" ] && echo yes)" \
    "installer creates the English symlink"
assert_eq "$(_install_version nonton-cli)" \
    "$("$_install_tmp/bin/nonton-cli" -V)" \
    "the installed script reports its version"
assert_eq "$(_install_version nonton-cli)" \
    "$("$_install_tmp/bin/nonton-cli-en" -V)" \
    "the English command runs through the symlink"
assert_contains "Usage:" \
    "$("$_install_tmp/bin/nonton-cli-en" -h 2>&1)" \
    "the English command prints English help"
assert_contains "export PATH" "$_install_out" \
    "installer warns when the prefix is not in PATH"
_install_run --yes --lang en
assert_eq "0" "$_install_status" "re-running the installer succeeds"
assert_eq "yes" "$([ -L "$_install_tmp/bin/nonton-cli-en" ] && echo yes)" \
    "re-running keeps the English symlink"
_install_clean

_install_new
_install_out="$(HOME="$_install_tmp/home" PATH="/usr/bin:/bin" \
    sh ../install.sh --prefix "$_install_tmp/my bin" --yes --no-deps \
    --lang en </dev/null 2>&1)"
assert_eq "yes" "$([ -x "$_install_tmp/my bin/nonton-cli" ] && echo yes)" \
    "installer handles a prefix containing a space"
_install_clean

_install_new
_help_en="$(PATH="/usr/bin:/bin" sh ../install.sh --help --lang en 2>&1)"
assert_contains "Usage: sh install.sh" "$_help_en" "--help is English"
_help_id="$(PATH="/usr/bin:/bin" sh ../install.sh --help --lang id 2>&1)"
assert_contains "Pemakaian" "$_help_id" "--help is translated to Indonesian"
_help_auto="$(LC_ALL= LC_MESSAGES= LANG=id_ID.UTF-8 PATH="/usr/bin:/bin" \
    sh ../install.sh --help 2>&1)"
assert_contains "Pemakaian" "$_help_auto" \
    "an Indonesian locale selects Indonesian automatically"
_install_clean

_install_new
_install_out="$(printf 'y\n' | HOME="$_install_tmp/home" PATH="/usr/bin:/bin" \
    sh ../install.sh --prefix "$_install_tmp/bin" --no-deps --interactive --lang en 2>&1)"
assert_eq "0" "$?" "interactive installer succeeds"
assert_contains "Install nonton-cli" "$_install_out" \
    "interactive installer asks before installing"
assert_eq "yes" "$([ -x "$_install_tmp/bin/nonton-cli" ] && echo yes)" \
    "confirming installs nonton-cli"
_install_clean

_install_new
_install_out="$(printf 'n\n' | HOME="$_install_tmp/home" PATH="/usr/bin:/bin" \
    sh ../install.sh --prefix "$_install_tmp/bin" --no-deps --interactive --lang en 2>&1)"
assert_eq "no" "$([ -e "$_install_tmp/bin/nonton-cli" ] && echo yes || echo no)" \
    "declining installs nothing"
assert_contains "Cancelled" "$_install_out" "declining reports cancellation"
_install_clean

_install_new
_install_out="$(HOME="$_install_tmp/home" PATH="/usr/bin:/bin" \
    sh ../install.id.sh --prefix "$_install_tmp/bin" --yes --no-deps 2>&1)"
assert_contains "Terpasang" "$_install_out" "install.id.sh forces Indonesian"
assert_eq "yes" "$([ -x "$_install_tmp/bin/nonton-cli" ] && echo yes)" \
    "install.id.sh installs nonton-cli"
_install_clean

_install_new
mkdir -p "$_install_tmp/alone"
cp ../install.sh "$_install_tmp/alone/install.sh"
_install_out="$(HOME="$_install_tmp/home" PATH="/usr/bin:/bin" \
    NONTON_INSTALL_URL="file://$(cd .. && pwd)" \
    sh "$_install_tmp/alone/install.sh" --prefix "$_install_tmp/bin" \
    --yes --no-deps --lang en </dev/null 2>&1)"
assert_eq "yes" "$([ -x "$_install_tmp/bin/nonton-cli" ] && echo yes)" \
    "download mode installs from NONTON_INSTALL_URL"
_install_clean

_install_new
mkdir -p "$_install_tmp/alone" "$_install_tmp/empty"
cp ../install.sh "$_install_tmp/alone/install.sh"
_install_out="$(HOME="$_install_tmp/home" PATH="/usr/bin:/bin" \
    NONTON_INSTALL_URL="file://$_install_tmp/empty" \
    sh "$_install_tmp/alone/install.sh" --prefix "$_install_tmp/bin" \
    --yes --no-deps --lang en </dev/null 2>&1)"
assert_eq "1" "$?" "a failed download exits non-zero"
assert_eq "no" "$([ -e "$_install_tmp/bin/nonton-cli" ] && echo yes || echo no)" \
    "a failed download leaves no partial install"
_install_clean

_install_new
mkdir -p "$_install_tmp/tools"
for _c in sh install mkdir dirname mktemp sed grep head cat rm chmod cp env ln mv; do
    _p="$(command -v "$_c" 2>/dev/null)" && ln -s "$_p" "$_install_tmp/tools/$_c"
done
_install_out="$(HOME="$_install_tmp/home" PATH="$_install_tmp/tools" \
    sh ../install.sh --prefix "$_install_tmp/bin" --yes --lang en \
    </dev/null 2>&1)"
assert_eq "yes" "$([ -x "$_install_tmp/bin/nonton-cli" ] && echo yes)" \
    "missing dependencies do not block installation"
assert_contains "fzf" "$_install_out" "missing fzf produces a hint"
_install_out="$(HOME="$_install_tmp/home" PATH="$_install_tmp/tools" \
    sh ../install.sh --prefix "$_install_tmp/bin" --yes --no-deps \
    --lang en </dev/null 2>&1)"
case "$_install_out" in
    *fzf*) _no_deps_hint="yes" ;;
    *) _no_deps_hint="no" ;;
esac
assert_eq "no" "$_no_deps_hint" "--no-deps skips dependency hints"
_install_clean

_install_new
mkdir -p "$_install_tmp/tools"
for _c in sh mkdir dirname mktemp sed grep head cat rm chmod cp env ln mv; do
    _p="$(command -v "$_c" 2>/dev/null)" && ln -s "$_p" "$_install_tmp/tools/$_c"
done
_install_out="$(HOME="$_install_tmp/home" PATH="$_install_tmp/tools" \
    sh ../install.sh --prefix "$_install_tmp/bin" --yes --no-deps \
    --lang en </dev/null 2>&1)"
assert_eq "yes" "$([ -x "$_install_tmp/bin/nonton-cli" ] && echo yes)" \
    "the cp fallback works without install"
_install_clean

_install_new
_install_run --yes --lang en
_good_version="$("$_install_tmp/bin/nonton-cli" -V)"
mkdir -p "$_install_tmp/checkout"
cp ../install.sh "$_install_tmp/checkout/install.sh"
printf '#!/bin/sh\n# nonton-cli - broken checkout\nif then fi\n' \
    >"$_install_tmp/checkout/nonton-cli"
_install_out="$(HOME="$_install_tmp/home" PATH="/usr/bin:/bin" \
    sh "$_install_tmp/checkout/install.sh" --prefix "$_install_tmp/bin" \
    --yes --no-deps --lang en </dev/null 2>&1)"
assert_eq "1" "$?" "a broken local source exits non-zero"
assert_eq "$_good_version" "$("$_install_tmp/bin/nonton-cli" -V)" \
    "a broken local source leaves the installed script intact"
_install_clean

_install_new
mkdir -p "$_install_tmp/alone" "$_install_tmp/url"
cp ../install.sh "$_install_tmp/alone/install.sh"
printf '#!/bin/sh\n# nonton-cli - broken download\nif then fi\n' \
    >"$_install_tmp/url/nonton-cli"
_install_out="$(HOME="$_install_tmp/home" PATH="/usr/bin:/bin" \
    NONTON_INSTALL_URL="file://$_install_tmp/url" \
    sh "$_install_tmp/alone/install.sh" --prefix "$_install_tmp/bin" \
    --yes --no-deps --lang en </dev/null 2>&1)"
assert_eq "1" "$?" "a broken downloaded file exits non-zero"
assert_eq "no" "$([ -e "$_install_tmp/bin/nonton-cli" ] && echo yes || echo no)" \
    "a broken downloaded file leaves no partial install"
_install_clean

_install_new
_install_out="$(HOME="$_install_tmp/home" \
    PATH="$_install_tmp/bin:/usr/bin:/bin" \
    sh ../install.sh --prefix "$_install_tmp/bin/" --yes --no-deps \
    --lang en </dev/null 2>&1)"
assert_not_contains "export PATH" "$_install_out" \
    "a prefix with a trailing slash is recognized in PATH"
_install_clean

_install_new
_install_out="$(HOME="$_install_tmp/home" PATH="/usr/bin:/bin" \
    sh ../install.sh --prefix "$_install_tmp/bin" --no-deps --interactive \
    --lang en </dev/null 2>&1)"
assert_eq "no" "$([ -e "$_install_tmp/bin/nonton-cli" ] && echo yes || echo no)" \
    "end of input cancels an interactive install"
assert_contains "Cancelled" "$_install_out" \
    "end of input reports cancellation"
_install_clean

_install_out="$(PATH="/usr/bin:/bin" sh ../install.sh --prefix 2>&1)"
assert_eq "1" "$?" "--prefix without a value exits non-zero"
assert_contains "requires an argument" "$_install_out" \
    "--prefix without a value explains what is missing"

_install_new
_install_out="$(HOME="$_install_tmp/home" PATH="/usr/bin:/bin" \
    sh ../install.id.sh --prefix "$_install_tmp/bin" --yes --no-deps \
    --lang en 2>&1)"
assert_contains "Terpasang" "$_install_out" \
    "install.id.sh stays Indonesian even with --lang en"
_install_clean

_install_new
_install_out="$(cat ../install.sh | HOME="$_install_tmp/home" PATH="/usr/bin:/bin" \
    NONTON_INSTALL_URL="file://$(cd .. && pwd)" \
    sh -s -- --prefix "$_install_tmp/bin" --no-deps --interactive \
    --lang en 2>&1)"
assert_eq "1" "$?" "a piped script refuses --interactive"
assert_eq "no" "$([ -e "$_install_tmp/bin/nonton-cli" ] && echo yes || echo no)" \
    "a piped script refuses --interactive without installing"
assert_contains "pass --yes" "$_install_out" \
    "a piped --interactive explains what to do"
_install_clean

_install_new
_install_out="$(cat ../install.sh | HOME="$_install_tmp/home" PATH="/usr/bin:/bin" \
    NONTON_INSTALL_URL="file://$(cd .. && pwd)" \
    /bin/sh -s -- --prefix "$_install_tmp/bin" --no-deps --interactive \
    --lang en 2>&1)"
assert_eq "1" "$?" "a path-invoked shell still refuses piped --interactive"
assert_eq "no" "$([ -e "$_install_tmp/bin/nonton-cli" ] && echo yes || echo no)" \
    "a path-invoked shell installs nothing"
_install_clean

_install_new
mkdir -p "$_install_tmp/alone" "$_install_tmp/url"
cp ../install.sh "$_install_tmp/alone/install.sh"
sed 's/^version_number=.*/version_number="8.8.8"/' ../nonton-cli \
    >"$_install_tmp/url/nonton-cli"
_install_out="$(HOME="$_install_tmp/home" PATH="/usr/bin:/bin" \
    NONTON_INSTALL_URL="file://$_install_tmp/url" \
    sh "$_install_tmp/alone/install.sh" --prefix "$_install_tmp/bin" \
    --yes --no-deps --lang en </dev/null 2>&1)"
assert_eq "8.8.8" "$("$_install_tmp/bin/nonton-cli" -V)" \
    "download mode installs the file served by NONTON_INSTALL_URL"
_install_clean
