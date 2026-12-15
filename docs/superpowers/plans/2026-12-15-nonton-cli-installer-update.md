# nonton-cli Installer & Self-Update Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Give `nonton-cli` a bilingual `curl` installer and a real `-U` self-update, matching `ani-id-cli` and `lk21-cli`.

**Architecture:** `-U` downloads the latest script to a temporary file next to the running one, validates it, compares versions numerically, and replaces the file atomically while following symlinks. A separate `install.sh` (plus `install.id.sh`) installs the script and the `nonton-cli-en` symlink from a checkout or over `curl`.

**Tech Stack:** POSIX `sh`, `curl`, `awk`, `sed`, `grep`, `mv`, `readlink`; shell test suite in `tests/`.

**Spec:** `docs/superpowers/specs/2026-12-15-nonton-cli-installer-update-design.md`

## Global Constraints

- POSIX `sh` only; no bashism, no `sudo`.
- `version_number` becomes `1.2.0`.
- `-U` is a top-level flag only before the first forwarded argument. `nonton-cli -a -U` must still forward `-U` to the backend.
- Never replace the running script with an unvalidated download.
- Keep mode `755`; follow symlinks up to 20 hops and keep the link intact.
- Tests must not use the network: use local checkouts and `file://` URLs.
- No backend changes; `-U` never updates `ani-id-cli`/`lk21-cli`.
- User-facing text must exist in both Indonesian (`id`) and English (`en`).

## Review Focus

- `nonton-cli -a -U` forwards `-U` to the backend instead of updating itself.
- `nonton-cli-en -U` updates the symlink target and leaves `nonton-cli-en` a symlink.
- A failed or invalid download leaves the running script untouched.
- `curl … | sh` (no local file) goes through the download path, not `$0`.
- A prefix containing spaces, and a prefix missing from `PATH`, both work with a clear hint.
- `nonton-cli` invoked from `PATH` resolves and updates the real file.

---

### Task 1: Bilingual Installer

**Files:**
- Create: `install.sh`
- Create: `install.id.sh`
- Create: `tests/test_install.sh`
- Modify: `Makefile:17-20`

**Interfaces:**
- Consumes: `nonton-cli` in the repo root (already exists).
- Produces: `install.sh` accepting `--prefix DIR`, `--lang en|id`, `--yes`, `--no-deps`, `--interactive`, `-h|--help`; environment `NONTON_INSTALL_URL`; installed commands `nonton-cli` and symlink `nonton-cli-en`.

- [ ] **Step 1: Write the failing installer tests**

Create `tests/test_install.sh` with this content (helpers mirror `lk21-cli/tests/test_install.sh`):

```sh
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
    "$(NONTON_LANG=en "$_install_tmp/bin/nonton-cli-en" -V)" \
    "the English command runs through the symlink"
assert_contains "Usage:" \
    "$(NONTON_LANG=en "$_install_tmp/bin/nonton-cli-en" -h 2>&1)" \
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
for _c in sh install mkdir dirname mktemp sed grep head cat rm chmod cp env ln; do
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
```

- [ ] **Step 2: Run the tests and verify they fail**

Run: `cd tests && sh run.sh 2>&1 | tail -5`
Expected: FAIL — `sh: ../install.sh: No such file or directory`.

- [ ] **Step 3: Implement `install.sh`**

Copy the structure of `/home/zola/lk21-cli/install.sh`, changing:

- `default_url="${NONTON_INSTALL_URL:-https://raw.githubusercontent.com/Zoltraak57/nonton-cli/main}"`
- Local checkout check: `[ -f "$_dir/nonton-cli" ]`.
- Download and validate `nonton-cli` only (same `sh -n` + `grep -q 'nonton-cli'` checks).
- Dependency check: `curl`; `fzf` as an optional hint; warn (do not fail) when `ani-id-cli` or `lk21-cli` is missing from `PATH`.
- Install `nonton-cli` with `install -m 755`, then `ln -sf nonton-cli "$prefix/nonton-cli-en"`.
- Verify `"$prefix/nonton-cli" -V` and `"$prefix/nonton-cli-en" -V` are non-empty.
- Message keys: usage, prefix, lang, yes, no-deps, interactive, help, confirm (“Install nonton-cli to …” / “Pasang nonton-cli ke …”), cancelled, unknown option, lang error, download error, temp error, missing/optional dependency, install error, verify error, installed, done, PATH warning.
- No `--version`, `--list`, or config file.

Make it executable: `chmod 755 install.sh`.

- [ ] **Step 4: Implement `install.id.sh`**

Mirror `/home/zola/lk21-cli/install.id.sh` with:

```sh
default_url="${NONTON_INSTALL_URL:-https://raw.githubusercontent.com/Zoltraak57/nonton-cli/main}"
```

When `install.sh` sits next to it, `exec sh "$_dir/install.sh" --lang id "$@"`; otherwise download `install.sh`, check `sh -n`, then run it with `--lang id`.

Make it executable: `chmod 755 install.id.sh`.

- [ ] **Step 5: Run the installer tests**

Run: `cd tests && sh run.sh 2>&1 | tail -3`
Expected: all installer tests pass; no failures.

- [ ] **Step 6: Add installer syntax checks to `make check`**

In `Makefile`, extend the `check` target:

```make
check:
	sh -n nonton-cli
	sh -n install.sh
	sh -n install.id.sh
	@test -x nonton-cli || { echo 'nonton-cli is not executable' >&2; exit 1; }
	@if command -v dash >/dev/null 2>&1; then dash -n nonton-cli; fi
	sh tests/run.sh
```

- [ ] **Step 7: Run `make check`**

Run: `make check 2>&1 | tail -3`
Expected: `… tests, 0 failures`.

- [ ] **Step 8: Commit**

```bash
git add install.sh install.id.sh tests/test_install.sh Makefile
git commit -m "feat: add bilingual curl installer"
```

---

### Task 2: Self-Update Flag

**Files:**
- Modify: `nonton-cli:5` (version), variable block, function block before `main`, `main` loop
- Modify: `tests/test_nonton.sh:111`
- Create: `tests/test_update.sh`

**Interfaces:**
- Consumes: `lang`, `die`, `version_number` from `nonton-cli`.
- Produces: `version_gt <new> <old>` (exit 0 when new is greater), `self_path <path>`, `self_update`, `msg <en> <id>`, top-level `-U|--update`, environment `NONTON_UPDATE_URL`.

- [ ] **Step 1: Write the failing self-update tests**

Create `tests/test_update.sh`:

```sh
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
```

- [ ] **Step 2: Run the tests and verify they fail**

Run: `cd tests && sh run.sh 2>&1 | tail -6`
Expected: FAIL — `-U` is treated as an unknown argument / menu path, and the output has no update messages.

- [ ] **Step 3: Add update state and URL**

In `nonton-cli`, change line 5 and add variables next to `choice`:

```sh
version_number="1.2.0"
update_url="${NONTON_UPDATE_URL:-https://raw.githubusercontent.com/Zoltraak57/nonton-cli/main/nonton-cli}"
update_now=0
```

- [ ] **Step 4: Add `msg`, `version_gt`, `self_path`, and `self_update`**

After `die()` add:

```sh
msg() {
    if [ "$lang" = id ]; then
        printf '%s\n' "$2" >&2
    else
        printf '%s\n' "$1" >&2
    fi
}
```

Before `main()`, implement:

- `version_gt() { … }` — the `awk` component comparison from `/home/zola/lk21-cli/lk21-cli:772-788`.
- `self_path() { … }` — the symlink resolver from `/home/zola/lk21-cli/lk21-cli` (20-hop cap, `readlink`, relative links resolved against `dirname`).
- `self_update()`:
  - Resolve `_path="$(self_path "$0")"`, `_dir="$(dirname "$_path")"`.
  - If `curl` is missing, `die` with: `curl is required to update.` / `curl dibutuhkan untuk memperbarui.`
  - If neither `_path` nor `_dir` is writable, die with `Cannot write %s. Reinstall with install.sh or update manually.` / `Tidak bisa menulis %s. Pasang ulang dengan install.sh atau update manual.`
  - `msg 'Checking for updates...' 'Memeriksa pembaruan...'`
  - Download to `$_dir/.nonton-cli.update.$$` with `curl -fsSL --max-time 30 "$update_url" -o "$_tmp"`; on failure remove the temp file and die with `Could not download the update from %s` / `Gagal mengunduh pembaruan dari %s`.
  - Validate: a `version_number="..."` line, first line matching `#!/bin/sh`, and a line starting `# nonton-cli`; otherwise remove and die `Downloaded file does not look like nonton-cli` / `File unduhan bukan nonton-cli`.
  - Run `sh -n "$_tmp"`; on failure remove and die `Downloaded update has syntax errors` / `Pembaruan memiliki kesalahan sintaks`.
  - If `! version_gt "$_new_version" "$version_number"`: remove and `msg "Already up to date ($version_number)." "Sudah versi terbaru ($version_number)."`; `return 0`.
  - `chmod 755 "$_tmp"`, `mv -f "$_tmp" "$_path"`; on failure remove and die `Could not replace %s` / `Gagal mengganti %s`.
  - `msg "Updated nonton-cli: $version_number -> $_new_version" "nonton-cli diperbarui: $version_number -> $_new_version"`.

- [ ] **Step 5: Parse `-U` in `main`**

Add to the leading-flag loop before the `*) break` case:

```sh
-U | --update)
    if [ -z "$choice" ]; then
        update_now=1
        shift
    else
        break
    fi
    ;;
```

After the loop and before the menu:

```sh
if [ "$update_now" = 1 ]; then
    self_update
    exit 0
fi
```

- [ ] **Step 6: Update the existing version assertion**

In `tests/test_nonton.sh:111`, change the expected value to `1.2.0`.

- [ ] **Step 7: Run the tests**

Run: `cd tests && sh run.sh 2>&1 | tail -6`
Expected: all tests pass, including the new update cases.

- [ ] **Step 8: Commit**

```bash
git add nonton-cli tests/test_update.sh tests/test_nonton.sh
git commit -m "feat: add -U self-update"
```

---

### Task 3: Documentation and Final Verification

**Files:**
- Modify: `README.md` (Quick install, Options, Environment, Update)
- Modify: `README.id.md` (same sections)
- Modify: `docs/superpowers/specs/2026-12-15-nonton-cli-installer-update-design.md:4` (Status)

**Interfaces:**
- Consumes: installed commands, `-U`, `NONTON_UPDATE_URL`, installer flags from Tasks 1–2.
- Produces: documentation consistent with the shipped behavior.

- [ ] **Step 1: Update the English README**

Replace the manual `curl`/`chmod`/`ln` block in `Quick install` with:

```sh
curl -fsSL https://raw.githubusercontent.com/Zoltraak57/nonton-cli/main/install.sh | sh
```

Add this installer-options table after the command:

```markdown
| Flag | Default | Description |
| --- | --- | --- |
| `--prefix DIR` | `~/.local/bin` | Install directory |
| `--lang en\|id` | locale | Installer language |
| `--yes` | off | Skip the confirmation |
| `--no-deps` | off | Skip dependency checks |
| `--interactive` | off | Ask for confirmation even when piped |
| `-h`, `--help` | | Help |
```

Add to `Options`:

```markdown
| `-U`, `--update` | Update nonton-cli itself |
```

Replace the `Update` body with:

```sh
nonton-cli -U
```

plus one paragraph: `-U` downloads the newest script from `main`, validates it,
compares versions, and replaces the file only when newer; the English symlink
stays intact. Backends still update through `nonton-cli -a -U` and
`nonton-cli -f -U`. Set `NONTON_UPDATE_URL` to use another copy.

Add to `Environment`:

```markdown
| `NONTON_UPDATE_URL` | GitHub raw `main` | Script URL used by `-U` |
```

- [ ] **Step 2: Update the Indonesian README**

Apply the same four changes with the Indonesian text already used by
`lk21-cli`/`ani-id-cli` terminology: `Folder instalasi`, `Bahasa installer`,
`Lewati konfirmasi`, `Lewati pemeriksaan dependensi`, `Minta konfirmasi`,
`Bantuan`, `Perbarui nonton-cli`, and:

```sh
curl -fsSL https://raw.githubusercontent.com/Zoltraak57/nonton-cli/main/install.id.sh | sh
```

for the Indonesian installer, plus `nonton-cli -U` and `NONTON_UPDATE_URL`.

- [ ] **Step 3: Mark the design approved**

Change `**Status:** Proposed` to `**Status:** Approved` in the spec.

- [ ] **Step 4: Run the full verification**

Run:

```sh
make check
cd tests && sh run.sh
```

Expected: syntax checks pass and the suite reports `0 failures`.

- [ ] **Step 5: Commit**

```bash
git add README.md README.id.md docs/superpowers/specs/2026-12-15-nonton-cli-installer-update-design.md
git commit -m "docs: document installer and -U update"
```
