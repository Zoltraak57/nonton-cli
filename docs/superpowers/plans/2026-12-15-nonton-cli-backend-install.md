# One-Command Backend Install Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make `install.sh` install missing `ani-id-cli` and `lk21-cli` automatically so one curl command is enough.

**Architecture:** `install.sh` keeps installing `nonton-cli` first, then calls `install_backend <name> <url>` for each backend. Each backend installer is downloaded to a temp dir, validated, and run with the same prefix/language/flags. Existing backends are skipped. `--no-backends` restores the old behavior.

**Tech Stack:** POSIX `sh`, curl, existing shell test runner.

**Spec:** `docs/superpowers/specs/2026-12-15-nonton-cli-backend-install-design.md`

## Global Constraints

- POSIX `sh`, user-level install, no sudo, no shell rc edits.
- `install.sh` may run from a pipe; never read prompts from the script stream.
- Tests must not use the network; backend URLs use `file://`.
- Existing installer flags and messages keep working.
- Skip a backend when `command -v <name>` succeeds or `<prefix>/<name>` is executable.
- Pass `--prefix "$prefix" --lang "$lang" --yes` to backend installers, plus `--no-deps` only when the user passed `--no-deps`.
- On backend failure: continue, install the rest, print the manual command, exit 1 after the summary.

## Review Focus

- A backend present only in the target prefix (not yet on `PATH`) must count as installed.
- A failed or invalid backend download must not remove or block `nonton-cli`.
- `--no-backends` must not download or run any backend installer.
- The pre-existing installer tests must stay offline and fast (`--no-backends`).
- `--no-deps` must reach backend installers only when asked for.
- URLs must come from `NONTON_ANI_INSTALL_URL` / `NONTON_FILM_INSTALL_URL`.

---

### Task 1: Install Missing Backends

**Files:**
- Modify: `install.sh` (variables, help keys, `install_backend`, confirmation, final steps)
- Modify: `tests/test_install.sh` (fake backend fixtures and new cases)

**Interfaces:**
- Consumes: existing `prefix`, `lang`, `check_deps`, `install_backends` state and `t` message helper.
- Produces: `install_backend <name> <url>` (0 = installed or skipped, 1 = failed); env overrides `NONTON_ANI_INSTALL_URL`, `NONTON_FILM_INSTALL_URL`; flag `--no-backends`; state `backends_failed`.

- [ ] **Step 1: Add the failing backend tests**

In `tests/test_install.sh`:

- Keep the suite offline: add `--no-backends` to `_install_run` and to every
  existing test invocation that reaches the install step (download mode,
  interactive, `install.id.sh`, broken source, trailing slash, EOF, cp
  fallback, download URL). Help, missing-argument, and piped-interactive cases
  exit before installing and need no change.
- Add a helper before the new cases:

```sh
_make_fake_backend() {
    _fake_name="$1"
    _fake_dir="$2"
    mkdir -p "$_fake_dir"
    cat >"$_fake_dir/install.sh" <<EOF
#!/bin/sh
# $_fake_name installer - test fixture
name='$_fake_name'
prefix=""
lang=""
no_deps=0
while [ \$# -gt 0 ]; do
    case "\$1" in
        --prefix) prefix="\$2"; shift 2 ;;
        --prefix=*) prefix="\${1#*=}"; shift ;;
        --lang) lang="\$2"; shift 2 ;;
        --lang=*) lang="\${1#*=}"; shift ;;
        --no-deps) no_deps=1; shift ;;
        --yes) shift ;;
        *) shift ;;
    esac
done
printf '#!/bin/sh\necho fake %s\n' "\$name" > "\$prefix/\$name"
chmod 755 "\$prefix/\$name"
printf '%s lang=%s no_deps=%s\n' "\$name" "\$lang" "\$no_deps" \
    > "\$prefix/.\$name.args"
printf 'Installed: %s\n' "\$prefix/\$name"
EOF
}
```

Add these cases (each starts with `_install_new` and ends with `_install_clean`):

1. Default install with both `file://` URLs: exit 0, both backend files are executable, `nonton-cli` still reports its version, and each `.args` file equals `<name> lang=en no_deps=1` (the shared helper passes `--no-deps`).
2. Existing backend skipped: run once with both local URLs, overwrite `"$_install_tmp/bin/ani-id-cli"` with `keep`, rerun, assert the file still contains `keep` and the output contains `Already installed: ani-id-cli`.
3. `--no-backends` with URLs pointing at empty directories: exit 0, no backend files, output does not contain `Could not install`.
4. One backend fails (ani URL is an empty dir, film URL valid): exit 1, `nonton-cli` is executable, `lk21-cli` is installed, output contains `Could not install ani-id-cli` and `curl -fsSL`.
5. Invalid backend script (ani URL contains `install.sh` with `if then fi`): exit 1, `nonton-cli` installed, no `ani-id-cli` created.
6. Language and dependency forwarding: run with `--lang id` and without `--no-deps`; assert both `.args` files equal `<name> lang=id no_deps=0`.
7. `--help --lang en` contains `--no-backends`.

- [ ] **Step 2: Run the tests and verify they fail**

Run: `cd tests && sh run.sh 2>&1 | tail -5`

Expected: FAIL for the new cases (backends are not installed; `--no-backends` is rejected as unknown).

- [ ] **Step 3: Add installer state, messages, and help**

In `install.sh`:

- Add variables: `install_backends=1`, `backends_failed=0`, `ani_install_url="${NONTON_ANI_INSTALL_URL:-https://raw.githubusercontent.com/Zoltraak57/ani-id-cli/main}"`, `film_install_url="${NONTON_FILM_INSTALL_URL:-https://raw.githubusercontent.com/Zoltraak57/lk21-cli/master}"`.
- Parse `--no-backends) install_backends=0 ; shift ;;`.
- Add help key `help_nobackends`:
  - en: `  --no-backends             Do not install ani-id-cli or lk21-cli`
  - id: `  --no-backends             Jangan pasang ani-id-cli atau lk21-cli`
- Add message keys:
  - `backend_check`: `Checking backends...` / `Memeriksa backend...`
  - `backend_present`: `Already installed:` / `Sudah terpasang:`
  - `backend_installing`: `Installing` / `Memasang`
  - `backend_failed`: `Could not install` / `Gagal memasang`
  - `confirm_backends`: `Install nonton-cli and its backends` / `Pasang nonton-cli dan backend-nya`
- In `usage`, print `help_nobackends`.

- [ ] **Step 4: Implement `install_backend`**

Add before the argument parser:

```sh
backend_installed() {
    command -v "$1" >/dev/null 2>&1 && return 0
    [ -x "$prefix/$1" ] && return 0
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
            --yes --no-deps
    else
        sh "$_tmp_backend/install.sh" --prefix "$prefix" --lang "$lang" --yes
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
```

Declare `_tmp_backend=""` next to `_tmp_src`/`_stage` before the cleanup trap, and remove `"$_tmp_backend"` in `cleanup` when non-empty.

- [ ] **Step 5: Wire backends into the install flow**

- Change the confirmation wording to `confirm_backends` when `install_backends=1`.
- After the `nonton-cli-en` verification and before the PATH warning:

```sh
if [ "$install_backends" = 1 ]; then
    printf '%s\n' "$(t backend_check)"
    install_backend ani-id-cli "$ani_install_url" || {
        backends_failed=1
        printf '%s %s\n' "$(t backend_failed)" ani-id-cli >&2
        printf '  curl -fsSL %s/install.sh | sh\n' "$ani_install_url" >&2
    }
    install_backend lk21-cli "$film_install_url" || {
        backends_failed=1
        printf '%s %s\n' "$(t backend_failed)" lk21-cli >&2
        printf '  curl -fsSL %s/install.sh | sh\n' "$film_install_url" >&2
    }
fi
```

- After the `Done.` line, `exit 1` when `backends_failed=1`, otherwise finish with success.

- [ ] **Step 6: Run the tests and verify they pass**

Run: `cd tests && sh run.sh 2>&1 | tail -5`

Expected: `… tests, 0 failures`.

- [ ] **Step 7: Run the full check**

Run: `make check 2>&1 | tail -3`

Expected: `… tests, 0 failures`.

- [ ] **Step 8: Commit**

```bash
git add install.sh tests/test_install.sh
git commit -m "feat: install missing backends automatically"
```

---

### Task 2: Document the One-Command Install

**Files:**
- Modify: `README.md` (Quick install, Options, Environment)
- Modify: `README.id.md` (same sections)

**Interfaces:**
- Consumes: behavior from Task 1 (`--no-backends`, URL overrides, skip/failure behavior).
- Produces: docs that match the installer.

- [ ] **Step 1: Update the English README**

In Quick install:
- Replace the two backend `curl` commands and the "Then install" lead-in with one command:
  `curl -fsSL https://raw.githubusercontent.com/Zoltraak57/nonton-cli/main/install.sh | sh`
- Add one sentence: the installer also installs `ani-id-cli` and `lk21-cli` when missing, skips ones already installed, and `--no-backends` skips them.

In the installer flags table add:
`| `--no-backends` | off | Do not install ani-id-cli or lk21-cli |`

In Environment add:
`| `NONTON_ANI_INSTALL_URL` | ani-id-cli raw `main` | Installer URL used for ani-id-cli |`
`| `NONTON_FILM_INSTALL_URL` | lk21-cli raw `master` | Installer URL used for lk21-cli |`

- [ ] **Step 2: Update the Indonesian README**

Apply the same changes with `Folder instalasi`-style terminology:
- One-command install using `install.id.sh`, plus one sentence that the backends are installed when missing and `--no-backends` skips them.
- `| `--no-backends` | mati | Jangan pasang ani-id-cli atau lk21-cli |`
- `NONTON_ANI_INSTALL_URL` and `NONTON_FILM_INSTALL_URL` rows with Indonesian descriptions.

- [ ] **Step 3: Run the full check**

Run: `make check 2>&1 | tail -3`

Expected: `… tests, 0 failures`.

- [ ] **Step 4: Commit**

```bash
git add README.md README.id.md
git commit -m "docs: one command installs the backends"
```
