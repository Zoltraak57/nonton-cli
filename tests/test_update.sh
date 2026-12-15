# Self-update tests. No network: file:// URLs.

_update_new() {
    _update_tmp="$(mktemp -d 2>/dev/null || mktemp -d -t nonton-update)"
    cp ../nonton-cli "$_update_tmp/nonton-cli"
    chmod 755 "$_update_tmp/nonton-cli"
    _update_remote="$_update_tmp/remote.sh"
}

_update_clean() {
    rm -rf "$_update_tmp"
}

_update_release() {
    printf '#!/bin/sh\n# nonton-cli - test release\nversion_number="%s"\n:\n' "$1" \
        >"$_update_remote"
}

_update_run() {
    NONTON_UPDATE_URL="file://$_update_remote" \
        NONTON_LANG="${_update_lang:-en}" sh "$_update_tmp/nonton-cli" -U 2>&1
}

_update_version() {
    sed -n 's/^version_number="\([^"]*\)".*/\1/p' "$_update_tmp/nonton-cli" | head -n 1
}

_update_new
_update_release 9.9.9
_out="$(_update_run)"
assert_eq "0" "$?" "self-update succeeds"
assert_contains "Updated nonton-cli:" "$_out" "self-update reports the new version"
assert_eq "9.9.9" "$(_update_version)" "self-update replaces the script"
assert_eq "0" "$( [ -x "$_update_tmp/nonton-cli" ]; echo $?)" \
    "self-update keeps the script executable"
_update_clean

_update_new
_update_release "$(sed -n 's/^version_number="\([^"]*\)".*/\1/p' ../nonton-cli)"
_out="$(_update_run)"
assert_eq "0" "$?" "an up-to-date script exits 0"
assert_contains "Already up to date" "$_out" "an up-to-date script says so"
_update_clean

_update_new
_old="$(_update_version)"
printf 'not a shell script\n' >"$_update_remote"
_out="$(_update_run)"
assert_eq "1" "$?" "a bad download exits non-zero"
assert_contains "does not look like nonton-cli" "$_out" \
    "a bad download is reported"
assert_eq "$_old" "$(_update_version)" \
    "a bad download leaves the script untouched"
_update_clean

_update_new
_old="$(_update_version)"
printf '#!/bin/sh\n# nonton-cli - broken\nversion_number="9.9.9"\nif then fi\n' \
    >"$_update_remote"
_out="$(_update_run)"
assert_eq "1" "$?" "a syntax error exits non-zero"
assert_contains "syntax errors" "$_out" "a syntax error is reported"
assert_eq "$_old" "$(_update_version)" \
    "a syntax error leaves the script untouched"
_update_clean

_update_new
ln -s "$_update_tmp/nonton-cli" "$_update_tmp/nonton-cli-en"
_update_release 9.9.9
_out="$(NONTON_UPDATE_URL="file://$_update_remote" \
    NONTON_LANG=en sh "$_update_tmp/nonton-cli-en" -U 2>&1)"
assert_eq "9.9.9" "$(_update_version)" \
    "updating through a symlink replaces the target"
assert_eq "yes" "$([ -L "$_update_tmp/nonton-cli-en" ] && echo yes)" \
    "updating through a symlink keeps the link"
_update_clean

_update_new
mkdir -p "$_update_tmp/pathbin"
ln -s "$_update_tmp/nonton-cli" "$_update_tmp/pathbin/nonton-cli"
_update_release 9.9.9
_out="$(PATH="$_update_tmp/pathbin:/usr/bin:/bin" \
    NONTON_UPDATE_URL="file://$_update_remote" \
    NONTON_LANG=en nonton-cli -U 2>&1)"
assert_eq "9.9.9" "$(_update_version)" \
    "updating a command found through PATH replaces the real file"
assert_eq "yes" "$([ -L "$_update_tmp/pathbin/nonton-cli" ] && echo yes)" \
    "updating a command found through PATH keeps its link"
_update_clean

_update_new
mkdir -p "$_update_tmp/bin"
cat >"$_update_tmp/bin/ani-id-cli" <<'EOF'
#!/bin/sh
printf 'anime'
for a in "$@"; do printf '<%s>' "$a"; done
printf '\n'
EOF
chmod +x "$_update_tmp/bin/ani-id-cli"
_update_release 9.9.9
_out="$(PATH="$_update_tmp/bin:/usr/bin:/bin" \
    NONTON_UPDATE_URL="file://$_update_remote" \
    sh "$_update_tmp/nonton-cli" -a -U 2>&1)"
assert_contains "anime<-U>" "$_out" "-a -U is forwarded to the backend"
assert_eq "$(sed -n 's/^version_number="\([^"]*\)".*/\1/p' ../nonton-cli)" \
    "$(_update_version)" "-a -U does not update nonton-cli"
_update_clean

_update_new
_update_release 9.9.9
_out="$(NONTON_UPDATE_URL="file://$_update_remote" NONTON_LANG=id \
    sh "$_update_tmp/nonton-cli" -U 2>&1)"
assert_contains "diperbarui" "$_out" "self-update speaks Indonesian"
_update_clean

_update_local_version() {
    sed -n 's/^version_number="\([^"]*\)".*/\1/p' ../nonton-cli | head -n 1
}

_update_new
ln -s nonton-cli "$_update_tmp/nonton-cli-en"
_update_release 9.9.9
_out="$(NONTON_UPDATE_URL="file://$_update_remote" \
    NONTON_LANG=en sh "$_update_tmp/nonton-cli-en" -U 2>&1)"
assert_eq "9.9.9" "$(_update_version)" \
    "a relative symlink updates its target"
assert_eq "yes" "$([ -L "$_update_tmp/nonton-cli-en" ] && echo yes)" \
    "a relative symlink stays a link"
_update_clean

_update_new
mkdir -p "$_update_tmp/tools"
for _c in sh curl sed head grep awk chmod mv rm dirname; do
    _p="$(command -v "$_c" 2>/dev/null)" &&
        ln -s "$_p" "$_update_tmp/tools/$_c"
done
ln -s nonton-cli "$_update_tmp/nonton-cli-en"
_update_release 9.9.9
_out="$(PATH="$_update_tmp/tools" \
    NONTON_UPDATE_URL="file://$_update_remote" \
    NONTON_LANG=en sh "$_update_tmp/nonton-cli-en" -U 2>&1)"
assert_eq "1" "$?" "updating without readlink exits non-zero"
assert_contains "readlink" "$_out" "updating without readlink explains why"
assert_eq "$(_update_local_version)" "$(_update_version)" \
    "updating without readlink leaves the target untouched"
assert_eq "yes" "$([ -L "$_update_tmp/nonton-cli-en" ] && echo yes)" \
    "updating without readlink keeps the symlink"
_update_clean

_update_new
mkdir -p "$_update_tmp/tools"
for _c in sh sed head grep awk chmod mv rm dirname readlink; do
    _p="$(command -v "$_c" 2>/dev/null)" &&
        ln -s "$_p" "$_update_tmp/tools/$_c"
done
_update_release 9.9.9
_out="$(PATH="$_update_tmp/tools" \
    NONTON_UPDATE_URL="file://$_update_remote" \
    NONTON_LANG=en sh "$_update_tmp/nonton-cli" -U 2>&1)"
assert_eq "1" "$?" "updating without curl exits non-zero"
assert_contains "curl is required" "$_out" \
    "updating without curl explains what is missing"
assert_eq "$(_update_local_version)" "$(_update_version)" \
    "updating without curl leaves the script untouched"
_update_clean

_update_new
_update_release 1.0.0
_out="$(_update_run)"
assert_eq "0" "$?" "a downgrade exits 0"
assert_contains "Already up to date" "$_out" "a downgrade is refused"
assert_eq "$(_update_local_version)" "$(_update_version)" \
    "a downgrade leaves the script untouched"
_update_clean

_update_new
_update_release 1.10.0
_out="$(_update_run)"
assert_eq "1.10.0" "$(_update_version)" \
    "versions compare numerically, not as strings"
_update_clean

_update_new
_update_release 9.9.9
_out="$(NONTON_UPDATE_URL="file://$_update_remote" NONTON_LANG=en \
    sh "$_update_tmp/nonton-cli" -U -a 2>&1)"
assert_contains "Updated nonton-cli:" "$_out" \
    "-U before -a still updates nonton-cli"
assert_eq "9.9.9" "$(_update_version)" \
    "-U before -a replaces the script"
_update_clean

_update_new
mkdir -p "$_update_tmp/tools"
cp "$(command -v sh)" "$_update_tmp/tools/sh"
chmod 755 "$_update_tmp/tools/sh"
_update_release 9.9.9
_before="$(cksum <"$_update_tmp/tools/sh")"
_out="$(PATH="$_update_tmp/tools:/usr/bin:/bin" \
    NONTON_UPDATE_URL="file://$_update_remote" \
    NONTON_LANG=en sh -s -- -U <../nonton-cli 2>&1)"
assert_eq "1" "$?" "self-update refuses a script that is not nonton-cli"
assert_contains "does not look like nonton-cli" "$_out" \
    "a foreign script is reported"
assert_eq "$_before" "$(cksum <"$_update_tmp/tools/sh")" \
    "a foreign script is left untouched"
_update_clean

_update_new
mkdir -p "$_update_tmp/ro"
cp ../nonton-cli "$_update_tmp/ro/nonton-cli"
chmod 755 "$_update_tmp/ro/nonton-cli"
chmod 555 "$_update_tmp/ro"
if [ "$(id -u 2>/dev/null || echo 0)" != 0 ]; then
    _release="$_update_remote"
    _update_release 9.9.9
    _out="$(NONTON_UPDATE_URL="file://$_release" NONTON_LANG=en \
        sh "$_update_tmp/ro/nonton-cli" -U 2>&1)"
    assert_eq "1" "$?" "an unwritable directory exits non-zero"
    assert_contains "Cannot write" "$_out" \
        "an unwritable directory reports the real problem"
    assert_eq "$(_update_local_version)" \
        "$(sed -n 's/^version_number="\([^"]*\)".*/\1/p' \
            "$_update_tmp/ro/nonton-cli" | head -n 1)" \
        "an unwritable directory leaves the script untouched"
fi
chmod 755 "$_update_tmp/ro"
_update_clean
