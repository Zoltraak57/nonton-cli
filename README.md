# nonton-cli

English · [Bahasa Indonesia](README.id.md)

One entry point for watching anime or film/series from the terminal:

- **Anime** → [`ani-id-cli`](https://github.com/Zoltraak57/ani-id-cli)
- **Film/Series** → [`lk21-cli`](https://github.com/Zoltraak57/lk21-cli)

`nonton-cli` shows a small menu, then hands the search over to the CLI you
picked. It does not merge the catalogues; both backends keep working exactly
as they do on their own.

## Requirements

- POSIX `sh` with `tr` (and `cut` when `fzf` is used)
- `ani-id-cli` and `lk21-cli` installed and in `PATH`; they need `curl` and a
  player (`mpv` or `vlc`)
- `fzf` optional; without it the menu uses plain numbered input

## Install

```sh
install -Dm755 nonton-cli ~/.local/bin/nonton-cli
```

Or:

```sh
make install            # /usr/local/bin
make install PREFIX="$HOME/.local"
```

## Usage

```text
$ nonton-cli
Mau nonton apa?
  1) Anime
  2) Film/Series
Pilihan [1]: 1

Search Anime: one piece
```

Skip the menu:

```sh
nonton-cli -a "one piece"        # anime
nonton-cli -f "avengers"         # film/series
nonton-cli -f -c                 # continue the last film
nonton-cli -a -q 720p -e 5-7 "naruto"
```

| Flag | Description |
| --- | --- |
| `-a`, `--anime` | Go straight to `ani-id-cli` |
| `-f`, `--film`, `--series` | Go straight to `lk21-cli` |
| `-h`, `--help` | Show help |
| `-V`, `--version` | Show version |

Every other argument is forwarded untouched to the chosen backend, including
`-c`, `-q`, `-p`, `-s`, `-e`, `-S`, `--download`, `--debug`, `--vlc`,
`--no-detach`, and `-U`.

Put `-a`/`-f` before the first forwarded argument. `-c` reads the history of
the chosen backend, so anime and film histories stay separate.

## Environment

| Variable | Default | Description |
| --- | --- | --- |
| `NONTON_ANIME_CLI` | `ani-id-cli` | Anime command |
| `NONTON_FILM_CLI` | `lk21-cli` | Film/series command |
| `NONTON_MENU` | `fzf` when stdin/stderr are a terminal and `fzf` exists, otherwise `plain` | `fzf` or `plain` |

When `fzf` is installed, `nonton-cli` also gives the backends' own fzf menus
(search results, episodes, quality) the same red-and-white theme. An existing
`FZF_DEFAULT_OPTS` is kept and applied after these defaults, so your options
win.

## Exit codes

| Code | Meaning |
| --- | --- |
| 0 | Backend finished successfully (or `-h`/`-V`) |
| 1 | Backend missing, unknown `NONTON_MENU`, or menu cancelled |
| 2 | No `-a`/`-f` and no interactive input (`EOF` or no terminal) |
| other | The chosen backend's own exit status |

## Development

```sh
make test    # run the test suite
make check   # syntax check + tests
```

The tests are network-free; they use fake backends on a temporary `PATH`.
