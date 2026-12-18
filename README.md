<p align=center>
<br>
<a href="https://github.com/Zoltraak57/nonton-cli/pulls"><img src="https://img.shields.io/badge/PRs-welcome-brightgreen.svg"></a>
<a href="#tier-1-linux-macos-android"><img src="https://img.shields.io/badge/os-linux-brightgreen"></a>
<a href="#tier-1-linux-macos-android"><img src="https://img.shields.io/badge/os-mac-brightgreen"></a>
<a href="#tier-1-linux-macos-android"><img src="https://img.shields.io/badge/os-android-yellow"></a>
<a href="https://github.com/Zoltraak57"><img src="https://img.shields.io/badge/Maintainer-Zoltraak57-blue.svg" alt="Maintainer"></a>
<a href="https://github.com/Zoltraak57/nonton-cli"><img src="https://img.shields.io/badge/Code-POSIX%20sh-blue.svg" alt="Code"></a>
<a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-blue.svg" alt="License MIT"></a>
<br>
</p>

<p align=center>
<img width="2400" height="660" alt="logo-banner-dark" src="https://github.com/user-attachments/assets/a2599cdc-bc76-4206-87b9-72419abf685f" />



<p align=center>
<b>English</b> · <a href="README.id.md">Bahasa Indonesia</a>
</p>

<h3 align="center">
One entry point for anime and film/series in the terminal.
<code>nonton-cli</code> shows a small black-and-white menu, then hands the
search to <a href="https://github.com/Zoltraak57/ani-id-cli">ani-id-cli</a> or
<a href="https://github.com/Zoltraak57/lk21-cli">lk21-cli</a>.
</h3>

<h1 align="center">
Showcase
</h1>

[nonton-cli-demo.webm](https://github.com/user-attachments/assets/ea869dac-78ad-48b9-9166-a20818b095ac)

## Table of Contents

- [Something broke](#something-broke)
- [Install](#install)
  - [Quick install](#quick-install)
  - [Tier 1: Linux, macOS, Android](#tier-1-linux-macos-android)
  - [From source](#from-source)
- [Uninstall](#uninstall)
- [Update](#update)
- [Dependencies](#dependencies)
- [Usage](#usage)
- [Default backend](#default-backend)
- [Anime: ani-id-cli](#anime-ani-id-cli)
- [Film/Series: lk21-cli](#filmseries-lk21-cli)
- [FAQ](#faq)
- [Contributing](#contributing)
- [License](#license)
- [Disclaimer](#disclaimer)

## Something broke

If the menu does not appear, check that `fzf` is installed or force the plain
menu:

```sh
NONTON_MENU=plain nonton-cli
```

If the backend is not found, install it or point `nonton-cli` at the command
you do have:

```sh
NONTON_ANIME_CLI=ani-id-cli-v3 nonton-cli -a "one piece"
NONTON_FILM_CLI=/path/to/lk21-cli nonton-cli -f -c
```

If a video fails to play, the problem is in the backend, not in the menu.
Every argument is forwarded unchanged, so the backend's own `--debug` works
through `nonton-cli`:

```sh
nonton-cli -a --debug -e 1 "one piece"
nonton-cli -f --debug "avengers endgame"
```

Then open an [issue](https://github.com/Zoltraak57/nonton-cli/issues) with the
command you ran and the output.

## Install

### Quick install

```sh
curl -fsSL https://raw.githubusercontent.com/Zoltraak57/nonton-cli/main/install.sh | sh
```

That installs `nonton-cli`, the English command, and both backends
(`ani-id-cli`, `lk21-cli`) when they are missing. Backends that are already
installed are left untouched; pass `--no-backends` to install only
`nonton-cli`.

Pass installer options after `sh -s --`:

```sh
curl -fsSL https://raw.githubusercontent.com/Zoltraak57/nonton-cli/main/install.sh \
  | sh -s -- --prefix "$HOME/bin" --lang en
```

| Flag | Default | Description |
| --- | --- | --- |
| `--prefix DIR` | `~/.local/bin` | Install directory |
| `--lang en\|id` | locale | Installer language |
| `--yes` | off | Skip the confirmation |
| `--no-deps` | off | Skip dependency checks |
| `--no-backends` | off | Do not install ani-id-cli or lk21-cli |
| `--interactive` | off | Ask for confirmation when the script is run from a file |
| `-h`, `--help` | | Help |

The Indonesian installer is `install.id.sh`:

```sh
curl -fsSL https://raw.githubusercontent.com/Zoltraak57/nonton-cli/main/install.id.sh | sh
```

Or clone the repo and let `make` do it:

```sh
git clone https://github.com/Zoltraak57/nonton-cli.git
cd nonton-cli
make install PREFIX="$HOME/.local"
```

`make install` copies the script and creates the `nonton-cli-en` symlink. Make
sure `~/.local/bin` is on your `PATH`.

### Tier 1: Linux, macOS, Android

*Supported and tested platforms.*

<details><summary><b>Linux</b></summary>

Install the dependencies with your package manager, for example on
Debian/Ubuntu:

```sh
sudo apt install curl fzf mpv yt-dlp
```

Then follow [Quick install](#quick-install). `fzf` is optional; without it the
menu falls back to numbered input.

</details>

<details><summary><b>macOS</b></summary>

Install the dependencies with Homebrew:

```sh
brew install fzf mpv yt-dlp
```

Then follow [Quick install](#quick-install).

</details>

<details><summary><b>Android (Termux)</b></summary>

Install Termux, then:

```sh
pkg up -y
pkg install curl fzf mpv yt-dlp termux-am git
```

Then follow [Quick install](#quick-install). On Termux the installer detects
`$PREFIX` and installs both commands into `$PREFIX/bin` automatically.

On Android 14, `termux-am` is required so the `am` command can launch other
apps.

#### Player

Use the **mpv** or **VLC** APK from the Play Store/F-Droid, not the `mpv`
package from the Termux repo. Termux cannot see APKs, so the automatic player
check is skipped and the backend only prints a warning.

For mpv:

- Run `termux-setup-storage` and allow storage access.
- Open **MPV → Settings → Advanced → mpv.conf**, then add:

  ```txt
  include="/storage/emulated/0/mpv/mpv.config.mp4"
  ```

- Allow storage access (photos/videos on newer Android) for both Termux and mpv.

VLC needs no extra config; select it through the backend:

```sh
nonton-cli -a --vlc "one piece"
```

</details>

### From source

Good for other distros or if you want the latest version. Install the
[dependencies](#dependencies) first, including both backends.

```sh
git clone https://github.com/Zoltraak57/nonton-cli.git
cd nonton-cli
make install PREFIX="$HOME/.local"
```

Without `make`:

```sh
install -Dm755 nonton-cli ~/.local/bin/nonton-cli
ln -sf nonton-cli ~/.local/bin/nonton-cli-en
```

## Uninstall

Remove the script and the English symlink:

```sh
rm -f ~/.local/bin/nonton-cli ~/.local/bin/nonton-cli-en
```

This does not touch the backends or their watch history. For those, follow the
uninstall steps in the [ani-id-cli](https://github.com/Zoltraak57/ani-id-cli#uninstall)
and [lk21-cli](https://github.com/Zoltraak57/lk21-cli#uninstall) READMEs.

## Update

```sh
nonton-cli -U
```

`-U` downloads the newest script from `main`, checks that it looks like
`nonton-cli`, validates its syntax, and compares versions. The file is
replaced only when the remote version is newer, and the `nonton-cli-en`
symlink stays intact.

The backends update themselves, and `-U` after `-a`/`-f` is forwarded:

```sh
nonton-cli -a -U   # ani-id-cli-v4
nonton-cli -f -U   # lk21-cli
```

Set `NONTON_UPDATE_URL` to update from another copy.

## Dependencies

- POSIX `sh` and `tr`
- `curl` for `-U`; `readlink` too when the command is a symlink
- `cut` when `fzf` is used
- `fzf` optional; without it the menu uses plain numbered input
- `ani-id-cli` and `lk21-cli` in `PATH`
- each backend needs `curl` and a player (`mpv` or `vlc`); downloads use
  `yt-dlp`, with `ffmpeg` or `curl` as fallback

## Usage

```sh
nonton-cli
nonton-cli -a "one piece"
nonton-cli -f "avengers endgame"
nonton-cli -f -c
nonton-cli -a -q 720p -e 5-7 "naruto"
nonton-cli-en
```

The menu:

```text
$ nonton-cli
Mau nonton apa?
  1) Anime
  2) Film/Series
Pilihan [1]: 1

 Cari  Anime: one piece
```

```text
$ nonton-cli-en
What do you want to watch?
  1) Anime
  2) Film/Series
Choice [1]: 1

 Search  Anime: one piece
```

Pressing Enter without typing picks Anime. `-a` and `-f` skip the menu
entirely.

### Options

| Option | Description |
| --- | --- |
| `-a`, `--anime` | Go straight to `ani-id-cli` |
| `-f`, `--film`, `--series` | Go straight to `lk21-cli` |
| `-U`, `--update` | Update `nonton-cli` itself |
| `-h`, `--help` | Help |
| `-V`, `--version` | Version |

Backend flags after `-a`/`-f` are forwarded untouched, so every backend flag
works: `-c`, `-q`, `-e`, `-p`, `-s`, `-S`, `--download`, `--debug`, `--vlc`,
`--no-detach`, `-U` (backend update), and lk21-cli subcommands such as
`latest` or `play`. `nonton-cli` still handles its own `-h` and `-V`.

Put `-a`/`-f` before the first forwarded argument. `-U` before any argument
updates `nonton-cli`; `-U` after `-a`/`-f` goes to the backend.

### Environment

| Variable | Default | Description |
| --- | --- | --- |
| `NONTON_ANIME_CLI` | `ani-id-cli` | Anime command |
| `NONTON_FILM_CLI` | `lk21-cli` | Film/series command |
| `NONTON_MENU` | `fzf` when stdin/stderr are a terminal and `fzf` exists, otherwise `plain` | `fzf` or `plain` |
| `NONTON_LANG` | from the command name (`id` or `en`) | Interface language |
| `NONTON_UPDATE_URL` | GitHub raw `main` | Script URL used by `-U` |
| `NONTON_ANI_INSTALL_URL` | ani-id-cli raw `main` | Installer URL used for ani-id-cli |
| `NONTON_FILM_INSTALL_URL` | lk21-cli raw `master` | Installer URL used for lk21-cli |

When `fzf` is installed, `nonton-cli` also gives the backends' own fzf menus
(search results, episodes, quality) the same black-and-white theme. An
existing `FZF_DEFAULT_OPTS` is kept and applied after these defaults, so your
options win.

The chosen language is passed to the backends too, so their search prompt
shows `Cari Anime:` or `Search Anime:` to match.

### Exit codes

| Code | Meaning |
| --- | --- |
| 0 | Backend finished successfully (or `-h`/`-V`) |
| 1 | Backend missing, unknown `NONTON_MENU`, or menu cancelled |
| 2 | No `-a`/`-f` and no interactive input (`EOF` or no terminal) |
| other | The chosen backend's own exit status |

## Default backend

`nonton-cli` does not merge the catalogues. It shows a menu and runs one
backend, so `ani-id-cli` and `lk21-cli` behave exactly as they do on their
own. History stays separate per backend because each one keeps its own file.

```sh
nonton-cli                         # menu, Enter picks Anime
nonton-cli -a "one piece"          # ani-id-cli
nonton-cli -f "avengers endgame"   # lk21-cli
NONTON_MENU=plain nonton-cli       # numbered menu, no fzf
```

## Anime: ani-id-cli

`-a` runs `ani-id-cli`, the launcher for the recommended anime source
(mirainime.com). All flags and environment variables of the backend work:

```sh
nonton-cli -a one piece
nonton-cli -a -q 720p -e 5-7 "ao ashi season 2"
nonton-cli -a -d -e 1 "kimi no na wa"
nonton-cli -a -c
nonton-cli -a --debug -e 1 naruto
```

ani-id-cli ships several sources side by side (`ani-id-cli-v1` to `-v4`).
Choose one through `NONTON_ANIME_CLI`:

```sh
NONTON_ANIME_CLI=ani-id-cli-v3 nonton-cli -a one piece
ANI_ID_DEFAULT=v3 nonton-cli -a one piece
```

History is kept by the backend, for example
`~/.local/state/ani-id-cli-v4/history`.

## Film/Series: lk21-cli

`-f` runs `lk21-cli`. Its subcommands also pass through:

```sh
nonton-cli -f "avengers endgame"
nonton-cli -f -c
nonton-cli -f latest
nonton-cli -f series --page 2
nonton-cli -f play avengers-endgame-2019
nonton-cli -f play queen-of-tears-2024 -s 1 -e 3
```

Flags are forwarded as well: `-p`, `-s`, `-e`, `-S`, `--server`, `--player`,
`--download`, `--debug`, `--vlc`, `--no-detach`, and `-U`.

History is kept in `~/.local/state/lk21-cli/history`; override it with
`LK21_STATE_DIR`.

## FAQ

<details>

- **How do I switch to English?** Run `nonton-cli-en`, or set
  `NONTON_LANG=en`. `NONTON_LANG=id` forces Indonesian again.
- **Do I need fzf?** No. Without it the menu asks for a number.
- **Can I use only one backend?** Yes, but the installer adds both when they
  are missing. To keep just one, remove the other afterwards or install with
  `--no-backends` and add only the one you need. `-a` or `-f` never touches
  the missing one.
- **Does the menu merge search results?** No. It only picks the backend; the
  search then runs inside that backend.
- **Where is watch history stored?** In the backend's own history file
  (`~/.local/state/ani-id-cli-v4/history`, `~/.local/state/lk21-cli/history`).
- **Can I script it?** Yes: `nonton-cli -a "one piece"` and
  `nonton-cli -f -c` work without a terminal menu.
- **Why did it exit with code 2?** No `-a`/`-f` was given and there was no
  interactive input. Add a flag.
- **Can I update the backends through it?** Yes: `nonton-cli -a -U` or
  `nonton-cli -f -U`.

**Note:** every menu option is available as a flag; see `nonton-cli --help`.

</details>

## Contributing

Pull requests are welcome. For bugs or feature requests, open an
[issue](https://github.com/Zoltraak57/nonton-cli/issues).

Before sending a PR, run the tests:

```sh
sh tests/run.sh
```

or:

```sh
make check
```

The tests never touch the network; they use fake backends on a temporary
`PATH`.

## License

MIT. See [LICENSE](LICENSE).

## Disclaimer

This project is only a launcher. No video is hosted here, and no catalogue is
scraped by `nonton-cli` itself. All content comes from the backends and their
sources; use it responsibly and follow the laws that apply in your region.
