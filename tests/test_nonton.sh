# End-to-end tests for the nonton-cli dispatcher. No network.

_tmp_nonton="$(mktemp -d 2>/dev/null || mktemp -d -t nonton-cli)"
mkdir -p "$_tmp_nonton/bin"
_exe="$(cd .. && pwd)/nonton-cli"

cat >"$_tmp_nonton/bin/ani-id-cli" <<'EOF'
#!/bin/sh
printf 'anime'
for a in "$@"; do printf '<%s>' "$a"; done
printf '\n'
EOF
chmod +x "$_tmp_nonton/bin/ani-id-cli"

cat >"$_tmp_nonton/bin/lk21-cli" <<'EOF'
#!/bin/sh
printf 'film'
for a in "$@"; do printf '<%s>' "$a"; done
printf '\n'
EOF
chmod +x "$_tmp_nonton/bin/lk21-cli"

_run_menu() {
    PATH="$_tmp_nonton/bin:/usr/bin:/bin" NONTON_MENU=plain \
        sh "$_exe" "$@" 2>&1
}

_out="$(printf '1\n' | _run_menu "one piece")"
assert_contains "Mau nonton apa" "$_out" "menu is shown when no flag is given"
assert_contains "anime<one piece>" "$_out" "choice 1 runs the anime backend"

_out="$(printf '2\n' | _run_menu "one piece")"
assert_contains "film<one piece>" "$_out" "choice 2 runs the film backend"

_out="$(printf '\n' | _run_menu "one piece")"
assert_contains "anime<one piece>" "$_out" "Enter defaults to anime"

_out="$(printf '9\n2\n' | _run_menu "one piece")"
assert_contains "Pilihan tidak valid" "$_out" "an invalid choice is rejected"
assert_contains "film<one piece>" "$_out" "the menu retries after an invalid choice"

assert_eq "anime<one piece>" \
    "$(PATH="$_tmp_nonton/bin:/usr/bin:/bin" sh "$_exe" -a "one piece" 2>&1)" \
    "-a skips the menu"
assert_eq "film<-c>" \
    "$(PATH="$_tmp_nonton/bin:/usr/bin:/bin" sh "$_exe" -f -c 2>&1)" \
    "-f forwards the remaining flags"
assert_eq "anime<-q><720p><-e><5-7><naruto>" \
    "$(PATH="$_tmp_nonton/bin:/usr/bin:/bin" sh "$_exe" -a -q 720p -e 5-7 "naruto" 2>&1)" \
    "all remaining arguments are forwarded in order"
assert_eq "anime<one piece>" \
    "$(PATH="$_tmp_nonton/bin:/usr/bin:/bin" sh "$_exe" -a "one piece" 2>&1)" \
    "a query with a space stays one argument"

_status="$(PATH="$_tmp_nonton/bin:/usr/bin:/bin" sh "$_exe" query </dev/null >/dev/null 2>&1; echo $?)"
assert_eq "2" "$_status" "no TTY and no choice exits 2"
_err="$(PATH="$_tmp_nonton/bin:/usr/bin:/bin" sh "$_exe" query </dev/null 2>&1)"
assert_contains "Pilih -a" "$_err" "the non-interactive error names the flags"

_status="$(PATH="/usr/bin:/bin" NONTON_ANIME_CLI=no-such-cli \
    sh "$_exe" -a query >/dev/null 2>&1; echo $?)"
assert_eq "1" "$_status" "a missing backend exits 1"
_err="$(PATH="/usr/bin:/bin" NONTON_ANIME_CLI=no-such-cli \
    sh "$_exe" -a query 2>&1)"
assert_contains "tidak ditemukan" "$_err" "a missing backend is reported"

cat >"$_tmp_nonton/bin/fail-anime" <<'EOF'
#!/bin/sh
exit 7
EOF
chmod +x "$_tmp_nonton/bin/fail-anime"
_status="$(PATH="$_tmp_nonton/bin:/usr/bin:/bin" NONTON_ANIME_CLI=fail-anime \
    sh "$_exe" -a query >/dev/null 2>&1; echo $?)"
assert_eq "7" "$_status" "the backend exit status is preserved"

_out="$(printf '2' | _run_menu "one piece")"
assert_contains "film<one piece>" "$_out" "unterminated input still selects film"

_out="$(printf ' 2 \n' | _run_menu "one piece")"
assert_contains "film<one piece>" "$_out" "surrounding whitespace is trimmed"

_status="$(PATH="$_tmp_nonton/bin:/usr/bin:/bin" NONTON_MENU=plain \
    sh "$_exe" query </dev/null >/dev/null 2>&1; echo $?)"
assert_eq "2" "$_status" "EOF at the plain menu exits 2"
_err="$(PATH="$_tmp_nonton/bin:/usr/bin:/bin" NONTON_MENU=plain \
    sh "$_exe" query </dev/null 2>&1)"
assert_contains "Tidak ada pilihan" "$_err" "EOF at the plain menu is reported"

cat >"$_tmp_nonton/bin/cat-anime" <<'EOF'
#!/bin/sh
cat
EOF
chmod +x "$_tmp_nonton/bin/cat-anime"
_out="$(printf '1\nkept\n' | PATH="$_tmp_nonton/bin:/usr/bin:/bin" \
    NONTON_ANIME_CLI=cat-anime NONTON_MENU=plain sh "$_exe")"
assert_eq "kept" "$_out" "the backend receives the rest of stdin"
_stdout="$(printf '1\n' | PATH="$_tmp_nonton/bin:/usr/bin:/bin" \
    NONTON_MENU=plain sh "$_exe" q 2>/dev/null)"
assert_eq "anime<q>" "$_stdout" "menu prompts stay off stdout"

_help="$(PATH="/usr/bin:/bin" NONTON_ANIME_CLI=no-such-cli \
    sh "$_exe" -h query 2>&1)"
assert_contains "Pemakaian:" "$_help" "-h before a query prints help"
_status="$(PATH="/usr/bin:/bin" NONTON_ANIME_CLI=no-such-cli \
    sh "$_exe" -h query >/dev/null 2>&1; echo $?)"
assert_eq "0" "$_status" "-h before a query never reaches the backend"

_help="$(sh "$_exe" --help 2>&1)"
assert_contains "Pemakaian:" "$_help" "--help prints usage"
assert_contains "-a, --anime" "$_help" "--help documents the anime flag"
assert_contains "-U, --update" "$_help" "--help documents the update flag"
assert_contains "NONTON_UPDATE_URL" "$_help" "--help documents the update URL"
assert_eq "1.2.0" "$(sh "$_exe" -V 2>&1)" "-V prints the version"

mkdir -p "$_tmp_nonton/fzfbin"
cat >"$_tmp_nonton/fzfbin/fzf" <<'EOF'
#!/bin/sh
printf '%s\n' "$@" >>"$FZF_ARGS_FILE"
cat >>"$FZF_IN_FILE"
printf 'film\n'
EOF
chmod +x "$_tmp_nonton/fzfbin/fzf"
: >"$_tmp_nonton/fzf-args"
: >"$_tmp_nonton/fzf-in"
_out="$(PATH="$_tmp_nonton/fzfbin:$_tmp_nonton/bin:/usr/bin:/bin" \
    FZF_ARGS_FILE="$_tmp_nonton/fzf-args" FZF_IN_FILE="$_tmp_nonton/fzf-in" \
    NONTON_MENU=fzf sh "$_exe" "one piece" 2>&1)"
assert_contains "film<one piece>" "$_out" "the fzf menu runs the selected backend"
_fzf_args="$(cat "$_tmp_nonton/fzf-args")"
assert_contains "--layout=reverse" "$_fzf_args" "fzf lists items top to bottom"
assert_contains "--border=rounded" "$_fzf_args" "fzf draws a bordered box"
assert_contains "--no-info" "$_fzf_args" "fzf hides the match counter"
assert_contains "--height=8" "$_fzf_args" "fzf uses a compact height"
assert_contains "1) Anime" "$(cat "$_tmp_nonton/fzf-in")" "fzf items are numbered"

cat >"$_tmp_nonton/bin/custom-anime" <<'EOF'
#!/bin/sh
printf 'custom'
for a in "$@"; do printf '<%s>' "$a"; done
printf '\n'
EOF
chmod +x "$_tmp_nonton/bin/custom-anime"
assert_eq "custom<query>" \
    "$(PATH="$_tmp_nonton/bin:/usr/bin:/bin" NONTON_ANIME_CLI=custom-anime \
        sh "$_exe" -a query 2>&1)" \
    "NONTON_ANIME_CLI overrides the anime command"

_status="$(PATH="$_tmp_nonton/bin:/usr/bin:/bin" NONTON_MENU=bogus \
    sh "$_exe" query </dev/null >/dev/null 2>&1; echo $?)"
assert_eq "1" "$_status" "an unknown menu mode exits 1"
_err="$(PATH="$_tmp_nonton/bin:/usr/bin:/bin" NONTON_MENU=bogus \
    sh "$_exe" query </dev/null 2>&1)"
assert_contains "NONTON_MENU" "$_err" "an unknown menu mode is reported"

mkdir -p "$_tmp_nonton/oldfzf"
cat >"$_tmp_nonton/oldfzf/fzf" <<'EOF'
#!/bin/sh
for _a in "$@"; do
    case "$_a" in --border=*) exit 2 ;; esac
done
cat >/dev/null
printf 'anime\n'
EOF
chmod +x "$_tmp_nonton/oldfzf/fzf"
_out="$(PATH="$_tmp_nonton/oldfzf:$_tmp_nonton/bin:/usr/bin:/bin" \
    NONTON_MENU=fzf sh "$_exe" "one piece" 2>&1)"
assert_contains "anime<one piece>" "$_out" "an old fzf without borders still works"

mkdir -p "$_tmp_nonton/badfzf"
cat >"$_tmp_nonton/badfzf/fzf" <<'EOF'
#!/bin/sh
cat >/dev/null
printf 'Anime\n'
EOF
chmod +x "$_tmp_nonton/badfzf/fzf"
_err="$(PATH="$_tmp_nonton/badfzf:$_tmp_nonton/bin:/usr/bin:/bin" \
    NONTON_MENU=fzf sh "$_exe" query 2>&1)"
assert_contains "Tidak ada pilihan" "$_err" "an invalid fzf selection is rejected"
assert_not_contains "Perintah ''" "$_err" "an invalid fzf selection never execs an empty command"

ln -s "$_exe" "$_tmp_nonton/bin/nonton-cli-en"
_out="$(printf '2\n' | PATH="$_tmp_nonton/bin:/usr/bin:/bin" NONTON_MENU=plain \
    sh "$_tmp_nonton/bin/nonton-cli-en" "one piece" 2>&1)"
assert_contains "What do you want to watch" "$_out" "nonton-cli-en speaks English"
assert_contains "film<one piece>" "$_out" "nonton-cli-en runs the film backend"

_out="$(printf '\n' | PATH="$_tmp_nonton/bin:/usr/bin:/bin" NONTON_LANG=en \
    NONTON_MENU=plain sh "$_exe" "one piece" 2>&1)"
assert_contains "What do you want to watch" "$_out" "NONTON_LANG=en switches to English"
assert_contains "anime<one piece>" "$_out" "the English menu still defaults to anime"

_out="$(printf '\n' | PATH="$_tmp_nonton/bin:/usr/bin:/bin" NONTON_LANG=id \
    NONTON_MENU=plain sh "$_tmp_nonton/bin/nonton-cli-en" "one piece" 2>&1)"
assert_contains "Mau nonton apa" "$_out" "NONTON_LANG=id overrides the command name"

_err="$(PATH="$_tmp_nonton/bin:/usr/bin:/bin" NONTON_LANG=en \
    sh "$_exe" query </dev/null 2>&1)"
assert_contains "Use -a" "$_err" "the English error names the flags"

_status="$(PATH="$_tmp_nonton/bin:/usr/bin:/bin" NONTON_LANG=fr \
    sh "$_exe" -V >/dev/null 2>&1; echo $?)"
assert_eq "2" "$_status" "an unknown language exits 2"
_err="$(PATH="$_tmp_nonton/bin:/usr/bin:/bin" NONTON_LANG=fr \
    sh "$_exe" -V 2>&1)"
assert_contains "NONTON_LANG" "$_err" "an unknown language is reported"

cat >"$_tmp_nonton/bin/env-anime" <<'EOF'
#!/bin/sh
printf 'lang=%s\n%s\n' "${NONTON_LANG:-}" "${FZF_DEFAULT_OPTS:-}"
EOF
chmod +x "$_tmp_nonton/bin/env-anime"
_out="$(PATH="$_tmp_nonton/bin:/usr/bin:/bin" NONTON_ANIME_CLI=env-anime \
    sh "$_exe" -a query)"
assert_contains "bg:#000000" "$_out" "backend fzf menus inherit the black theme"
assert_not_contains "#ce1126" "$_out" "the red theme is gone"
assert_contains "--border=rounded" "$_out" "backend fzf menus get a border"
assert_contains "--height=" "$_out" "backend fzf menus get an adaptive height"
assert_contains "lang=id" "$_out" "backends receive the language"

_out="$(PATH="$_tmp_nonton/bin:/usr/bin:/bin" FZF_DEFAULT_OPTS='--height=20' \
    NONTON_ANIME_CLI=env-anime sh "$_exe" -a query)"
assert_contains "bg:#000000" "$_out" "the theme is still applied with user options"
assert_contains "--height=20" "$_out" "existing FZF_DEFAULT_OPTS is preserved"

_out="$(PATH="$_tmp_nonton/bin:/usr/bin:/bin" NONTON_LANG=en \
    NONTON_ANIME_CLI=env-anime sh "$_exe" -a query)"
assert_contains "lang=en" "$_out" "NONTON_LANG reaches the backend"

_out="$(PATH="$_tmp_nonton/bin" NONTON_ANIME_CLI=env-anime \
    /bin/sh "$_exe" -a query 2>&1)"
assert_eq "lang=id" "$_out" "no fzf options are exported when fzf is absent"

rm -rf "$_tmp_nonton"
