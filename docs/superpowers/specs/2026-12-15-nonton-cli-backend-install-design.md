# nonton-cli one-command install: backends

**Status:** Approved
**Date:** 2026-12-15

## Intent

`nonton-cli` is useless without `ani-id-cli` and `lk21-cli`, but installing it
currently takes three separate curl commands. The installer should install the
missing backends itself so one command is enough.

## Goals

- `curl …/install.sh | sh` installs `nonton-cli`, `nonton-cli-en`, and any
  missing backend.
- Keep an opt-out: `--no-backends` restores the old behavior.
- Never change an existing backend setup: a backend already on `PATH` (or
  executable in the target prefix) is skipped, not reinstalled.
- Reuse the backends' own installers with the same `--prefix`, `--lang`, and
  the user's `--no-deps`; pass `--yes` so they never prompt twice.
- If a backend fails, keep going, install the rest, and explain how to install
  the failed backend manually.
- Bilingual messages and network-free tests, like the rest of the project.

## Non-goals

- Choosing an ani-id-cli source version (its installer defaults to v4).
- Updating backends that are already installed; `nonton-cli -a -U` and
  `nonton-cli -f -U` remain the update path.
- Installing system packages (`fzf`, `mpv`, `curl`) with sudo.

## Constraints

- POSIX `sh`, user-level install, no sudo, no shell rc edits.
- The installer may be piped (`sh -s`), so it must not read prompts from the
  script stream; existing `--interactive` rules stay.
- Tests must not touch the network; they use `file://` URLs.

## Approach

Extend `install.sh` (and its Indonesian wrapper) instead of adding a second
orchestrator:

1. After `nonton-cli` is installed and verified, ensure both backends.
2. Skip a backend when `command -v <name>` succeeds or `<prefix>/<name>` is
   executable.
3. Otherwise download `<url>/install.sh` into a temp dir, validate it with
   `sh -n` plus a name marker, then run it with
   `--prefix <prefix> --lang <lang> --yes [--no-deps]`.
4. URLs are overridable with `NONTON_ANI_INSTALL_URL` and
   `NONTON_FILM_INSTALL_URL`; defaults point at the current raw installers.
5. A failed backend prints a warning and the manual command; the installer
   continues and exits 1 after finishing so the failure is visible.
6. `--no-backends` skips step 2 entirely.

The alternatives were a separate `install-all.sh` (extra command, same
problem) and calling `curl … | sh` inline (no validation, prompts leak). The
chosen approach reuses the existing installer and its tests.

## Decisions left to the builder

- Exact wording of progress, skip, and failure messages.
- Where the temp dir lives and its cleanup.
- Test fixture shape for fake backend installers.
