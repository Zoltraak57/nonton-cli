# nonton-cli Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add `nonton-cli`, one entry point that lets the user pick Anime (`ani-id-cli`) or Film/Series (`lk21-cli`), then hands off to that CLI's search.

**Architecture:** A single POSIX `sh` dispatcher parses only its own flags (`-a`, `-f`, `-h`, `-V`), shows an Anime/Film menu when neither is given, resolves the backend command, and `exec`s it with the remaining arguments untouched. No backend is modified.

**Tech Stack:** POSIX `sh`, the existing `tests/run.sh`-style harness, `fzf` when available.

**Spec:** `docs/superpowers/specs/2026-12-12-nonton-cli-design.md`

## Global Constraints

- POSIX `sh` only: no bash arrays, no `local`, no `[[`.
- No `sudo`, no shell rc edits.
- Only `-a`/`--anime`, `-f`/`--film`/`--series`, `-h`/`--help`, `-V`/`--version` belong to `nonton-cli`; every other argument is forwarded verbatim.
- `nonton-cli` flags must appear before the first forwarded argument.
- Backend output, stdin, and exit status must survive the handoff (`exec`).
- No TTY and no `-a`/`-f`: print an error and exit 2.
- Missing backend: print an error and exit 1.
- Test isolation: fake backends on a temporary `PATH`; no network.
- Version starts at `1.0.0`.

## Review Focus

- Piping input without `-a`/`-f` must not hang; the menu never reads past EOF.
- Arguments with spaces or quotes must reach the backend as one argument.
- The backend's exit code must be the process exit code (a failed player/download must not look successful).
- A missing or misspelled backend must fail loudly instead of silently doing nothing.
- `-h` and `-V` before a query must print and exit, never reach the backend.

---

### Task 1: Core dispatcher with a plain menu

**Files:**
- Create: `nonton-cli`
- Create: `tests/run.sh`
- Create: `tests/test_nonton.sh`

**Interfaces:**
- Consumes: `NONTON_ANIME_CLI` (default `ani-id-cli`), `NONTON_FILM_CLI` (default `lk21-cli`), `NONTON_MENU` (`plain` or `fzf`), stdin.
- Produces: `nonton-cli` with `choose_plain()`, `main()`, `usage()`; exit codes 0 (help/version/handoff), 1 (missing backend), 2 (non-interactive without choice).

- [ ] **Step 1: Write the failing tests**

Create `tests/run.sh`:

```sh
#!/bin/sh
# Test runner: sources the CLI with NONTON_CLI_LIB=1, then runs tests/test_*.sh.
set -u

cd "$(dirname "$0")" || exit 1
unset NONTON_MENU NONTON_ANIME_CLI NONTON_FILM_CLI
NONTON_CLI_LIB=1 . ../nonton-cli || exit 1

tests=0
failures=0

assert_eq() {
    tests=$((tests + 1))
    if [ "$1" = "$2" ]; then
        printf 'ok - %s\n' "$3"
    else
        failures=$((failures + 1))
        printf 'not ok - %s\n  expected: [%s]\n  actual:   [%s]\n' "$3" "$1" "$2" >&2
    fi
}

assert_contains() {
    tests=$((tests + 1))
    case "$2" in
        *"$1"*) printf 'ok - %s\n' "$3" ;;
        *)
            failures=$((failures + 1))
            printf 'not ok - %s\n  missing: [%s]\n  in:      [%s]\n' "$3" "$1" "$2" >&2
            ;;
    esac
}

for _test_file in test_*.sh; do
    [ -f "$_test_file" ] || continue
    . "./$_test_file"
done

printf '\n%s tests, %s failures\n' "$tests" "$failures"
[ "$failures" -eq 0 ]
```

Create `tests/test_nonton.sh`:

```sh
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

_help="$(sh "$_exe" --help 2>&1)"
assert_contains "Pemakaian:" "$_help" "--help prints usage"
assert_contains "-a, --anime" "$_help" "--help documents the anime flag"
assert_eq "1.0.0" "$(sh "$_exe" -V 2>&1)" "-V prints the version"

rm -rf "$_tmp_nonton"
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `cd tests && sh run.sh`
Expected: fails because `../nonton-cli` does not exist.

- [ ] **Step 3: Implement `nonton-cli`**

Create `nonton-cli` with this shape:

```sh
#!/bin/sh
# nonton-cli — one entry point for anime (ani-id-cli) and film/series (lk21-cli).
# POSIX sh. The chosen backend is exec'd with the remaining arguments.

version_number="1.0.0"
anime_cli="${NONTON_ANIME_CLI:-ani-id-cli}"
film_cli="${NONTON_FILM_CLI:-lk21-cli}"
menu_program="${NONTON_MENU:-}"
choice=""

die() {
    printf '%s\n' "$*" >&2
    exit 1
}
```

Then:

1. `usage()` prints the Indonesian help block: usage line, the four flags,
   a sentence that other arguments are forwarded and that `-a`/`-f` go
   before them, four examples, and the three environment variables.
2. `choose_plain()` loops: print `Mau nonton apa?`, the two numbered
   options, and `Pilihan [1]: ` to stderr; `IFS= read -r _answer` with
   `|| _answer=""`; empty means `1`; accept `1`/`a`/`anime` (any case) as
   `anime`, `2`/`f`/`film`/`series` (any case) as `film`; anything else
   prints `Pilihan tidak valid.` and loops.
3. `choose_fzf()` pipes `anime<TAB>Anime` and `film<TAB>Film/Series` into
   `fzf --delimiter=<TAB> --with-nth=2 --prompt='Mau nonton apa? '`, takes
   the first field of the selection, and returns 1 on an empty selection.
4. `main()` parses only leading `-a|--anime`, `-f|--film|--series`,
   `-h|--help`, `-V|--version`; the first other argument ends parsing.
5. When no choice was given: if `NONTON_MENU=plain`, run `choose_plain`;
   if `NONTON_MENU=fzf`, require `fzf` then run `choose_fzf`; otherwise use
   `fzf` only when stdin and stderr are terminals and `fzf` exists, else
   `choose_plain` when stdin is a terminal, else
   `die "Pilih -a (anime) atau -f (film) saat tidak interaktif."`.
6. Resolve `anime` → `$anime_cli`, `film` → `$film_cli`; if
   `command -v "$backend"` fails, die with
   `Perintah '<backend>' tidak ditemukan. Pasang dulu atau set NONTON_ANIME_CLI/NONTON_FILM_CLI.`
7. `exec "$backend" "$@"`.

End the file with the test guard:

```sh
if [ "${NONTON_CLI_LIB:-0}" != 1 ]; then
    main "$@"
fi
```

- [ ] **Step 4: Run the tests to verify they pass**

Run: `cd tests && sh run.sh`
Expected: all tests pass, `0 failures`.

Run: `sh -n ../nonton-cli`
Expected: no output.

- [ ] **Step 5: Commit**

```bash
git add nonton-cli tests/run.sh tests/test_nonton.sh
git commit -m "feat: add nonton-cli dispatcher with anime/film menu"
```

---

### Task 2: fzf menu, environment overrides, and documentation

**Files:**
- Modify: `nonton-cli`
- Modify: `tests/test_nonton.sh`
- Create: `README.md`
- Create: `README.id.md`
- Create: `Makefile`
- Create: `LICENSE`

**Interfaces:**
- Consumes: Task 1's `main()`, `choose_plain()`, backend resolution.
- Produces: working `NONTON_MENU=fzf`, `NONTON_ANIME_CLI`/`NONTON_FILM_CLI` overrides; install and test targets; bilingual docs.

- [ ] **Step 1: Write the failing tests**

Append to `tests/test_nonton.sh` **before** the final `rm -rf "$_tmp_nonton"`:

```sh
mkdir -p "$_tmp_nonton/fzfbin"
cat >"$_tmp_nonton/fzfbin/fzf" <<'EOF'
#!/bin/sh
cat >/dev/null
printf 'film\n'
EOF
chmod +x "$_tmp_nonton/fzfbin/fzf"
_out="$(PATH="$_tmp_nonton/fzfbin:$_tmp_nonton/bin:/usr/bin:/bin" \
    NONTON_MENU=fzf sh "$_exe" "one piece" 2>&1)"
assert_contains "film<one piece>" "$_out" "the fzf menu runs the selected backend"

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
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `cd tests && sh run.sh`
Expected: the fzf and unknown-menu tests fail; the override test may pass
because Task 1 already reads `NONTON_ANIME_CLI`.

- [ ] **Step 3: Implement the fzf path and document it**

In `nonton-cli`:

- Ensure `NONTON_MENU` accepts exactly `plain` and `fzf`; any other
  non-empty value prints `NONTON_MENU harus fzf atau plain.` to stderr and
  exits 1.
- In the `fzf` path, die with `fzf tidak ditemukan.` when the command is
  absent, and die with `Tidak ada pilihan.` when fzf returns an empty
  selection.
- Keep the Task 1 plain path unchanged.

Create `README.md` (English) and `README.id.md` (Indonesian) with:

- One-line description.
- Install: `install -m 755 nonton-cli ~/.local/bin/` (and `make install`).
- Usage block showing the menu, `-a`, `-f`, passthrough examples.
- Flags table for `-a`, `-f`, `-h`, `-V`.
- Environment table for `NONTON_ANIME_CLI`, `NONTON_FILM_CLI`, `NONTON_MENU`.
- A note that `-a`/`-f` must come first, that `-c` uses the chosen backend's
  own history, and that dependencies are `ani-id-cli` and `lk21-cli`.
- Development: `make test`, `make check`.

Create `Makefile`:

```make
PREFIX ?= /usr/local
BINDIR ?= $(PREFIX)/bin
DESTDIR ?=

.PHONY: install uninstall test check

install:
	install -d "$(DESTDIR)$(BINDIR)"
	install -m 755 nonton-cli "$(DESTDIR)$(BINDIR)/nonton-cli"

uninstall:
	rm -f "$(DESTDIR)$(BINDIR)/nonton-cli"

test:
	sh tests/run.sh

check:
	sh -n nonton-cli
	sh tests/run.sh
```

Create `LICENSE` with the MIT license text, copyright
`2026 nonton-cli contributors`.

- [ ] **Step 4: Run the full suite and syntax checks**

Run: `make check`
Expected: all tests pass, `0 failures`.

- [ ] **Step 5: Commit**

```bash
git add nonton-cli tests/test_nonton.sh README.md README.id.md Makefile LICENSE
git commit -m "feat: add fzf menu, env overrides, and docs"
```
