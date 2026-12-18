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
<a href="README.md">English</a> · <b>Bahasa Indonesia</b>
</p>

<h3 align="center">
Satu pintu masuk untuk anime dan film/series di terminal.
<code>nonton-cli</code> menampilkan menu hitam-putih kecil, lalu meneruskan
pencarian ke <a href="https://github.com/Zoltraak57/ani-id-cli">ani-id-cli</a>
atau <a href="https://github.com/Zoltraak57/lk21-cli">lk21-cli</a>.
</h3>

<h1 align="center">
Showcase
</h1>

[nonton-cli-demo.webm](https://github.com/user-attachments/assets/ea869dac-78ad-48b9-9166-a20818b095ac)

## Table of Contents

- [Kalau ada error](#kalau-ada-error)
- [Install](#install)
  - [Quick install](#quick-install)
  - [Tier 1: Linux, macOS, Android](#tier-1-linux-macos-android)
  - [Dari source](#dari-source)
- [Uninstall](#uninstall)
- [Update](#update)
- [Dependensi](#dependensi)
- [Penggunaan](#penggunaan)
- [Backend default](#backend-default)
- [Anime: ani-id-cli](#anime-ani-id-cli)
- [Film/Series: lk21-cli](#filmseries-lk21-cli)
- [FAQ](#faq)
- [Kontribusi](#kontribusi)
- [Lisensi](#lisensi)
- [Disclaimer](#disclaimer)

## Kalau ada error

Kalau menu tidak muncul, cek apakah `fzf` terpasang atau paksa menu biasa:

```sh
NONTON_MENU=plain nonton-cli
```

Kalau backend tidak ditemukan, pasang dulu atau arahkan `nonton-cli` ke
perintah yang ada:

```sh
NONTON_ANIME_CLI=ani-id-cli-v3 nonton-cli -a "one piece"
NONTON_FILM_CLI=/path/to/lk21-cli nonton-cli -f -c
```

Kalau video gagal diputar, masalahnya ada di backend, bukan di menu. Semua
argumen diteruskan apa adanya, jadi `--debug` milik backend juga jalan lewat
`nonton-cli`:

```sh
nonton-cli -a --debug -e 1 "one piece"
nonton-cli -f --debug "avengers endgame"
```

Lalu buka [issue](https://github.com/Zoltraak57/nonton-cli/issues) dengan
perintah yang kamu jalankan dan keluarannya.

## Install

### Quick install

```sh
curl -fsSL https://raw.githubusercontent.com/Zoltraak57/nonton-cli/main/install.id.sh | sh
```

Perintah itu memasang `nonton-cli`, perintah bahasa Inggrisnya, dan kedua
backend (`ani-id-cli`, `lk21-cli`) kalau belum ada. Backend yang sudah
terpasang tidak diubah; pakai `--no-backends` kalau hanya ingin memasang
`nonton-cli`.

Opsi installer ditulis setelah `sh -s --`:

```sh
curl -fsSL https://raw.githubusercontent.com/Zoltraak57/nonton-cli/main/install.id.sh \
  | sh -s -- --prefix "$HOME/bin" --lang id
```

| Opsi | Default | Keterangan |
| --- | --- | --- |
| `--prefix DIR` | `~/.local/bin` | Folder instalasi |
| `--lang en\|id` | locale | Bahasa installer |
| `--yes` | mati | Lewati konfirmasi |
| `--no-deps` | mati | Lewati pemeriksaan dependensi |
| `--no-backends` | mati | Jangan pasang ani-id-cli atau lk21-cli |
| `--interactive` | mati | Minta konfirmasi saat skrip dijalankan dari file |
| `-h`, `--help` | | Bantuan |

Installer bahasa Inggris ada di `install.sh`:

```sh
curl -fsSL https://raw.githubusercontent.com/Zoltraak57/nonton-cli/main/install.sh | sh
```

Atau clone repo dan biarkan `make` yang memasang:

```sh
git clone https://github.com/Zoltraak57/nonton-cli.git
cd nonton-cli
make install PREFIX="$HOME/.local"
```

`make install` menyalin skrip dan membuat symlink `nonton-cli-en`. Pastikan
`~/.local/bin` ada di `PATH`.

### Tier 1: Linux, macOS, Android

*Platform yang didukung dan diuji.*

<details><summary><b>Linux</b></summary>

Pasang dependensi lewat package manager, misalnya di Debian/Ubuntu:

```sh
sudo apt install curl fzf mpv yt-dlp
```

Lalu ikuti [Quick install](#quick-install). `fzf` opsional; tanpa itu menu
memakai input bernomor.

</details>

<details><summary><b>macOS</b></summary>

Pasang dependensi dengan Homebrew:

```sh
brew install fzf mpv yt-dlp
```

Lalu ikuti [Quick install](#quick-install).

</details>

<details><summary><b>Android (Termux)</b></summary>

Pasang Termux, lalu:

```sh
pkg up -y
pkg install curl fzf mpv yt-dlp termux-am git
```

Ikuti [Quick install](#quick-install). Di Termux installer mendeteksi
`$PREFIX` dan memasang kedua perintah ke `$PREFIX/bin` otomatis.

Di Android 14, `termux-am` diperlukan agar perintah `am` bisa membuka aplikasi
lain.

#### Player

Pakai APK **mpv** atau **VLC** dari Play Store/F-Droid, bukan paket `mpv` dari
repo Termux. Termux tidak bisa melihat APK, jadi pengecekan player otomatis
dilewati dan backend hanya mencetak peringatan.

Untuk mpv:

- Jalankan `termux-setup-storage` dan izinkan akses penyimpanan.
- Buka **MPV → Settings → Advanced → mpv.conf**, lalu tambahkan:

  ```txt
  include="/storage/emulated/0/mpv/mpv.config.mp4"
  ```

- Izinkan akses penyimpanan (foto/video di Android baru) untuk Termux dan mpv.

VLC tidak butuh konfigurasi tambahan; pilih lewat backend:

```sh
nonton-cli -a --vlc "one piece"
```

</details>

### Dari source

Cocok untuk distro lain atau kalau mau versi terbaru. Pasang
[dependensi](#dependensi) dulu, termasuk kedua backend.

```sh
git clone https://github.com/Zoltraak57/nonton-cli.git
cd nonton-cli
make install PREFIX="$HOME/.local"
```

Tanpa `make`:

```sh
install -Dm755 nonton-cli ~/.local/bin/nonton-cli
ln -sf nonton-cli ~/.local/bin/nonton-cli-en
```

## Uninstall

Hapus skrip dan symlink bahasa Inggrisnya:

```sh
rm -f ~/.local/bin/nonton-cli ~/.local/bin/nonton-cli-en
```

Ini tidak menyentuh backend atau riwayat tontonannya. Untuk itu, ikuti langkah
uninstall di README [ani-id-cli](https://github.com/Zoltraak57/ani-id-cli#uninstall)
dan [lk21-cli](https://github.com/Zoltraak57/lk21-cli#uninstall).

## Update

```sh
nonton-cli -U
```

`-U` mengunduh skrip terbaru dari `main`, memeriksa bahwa isinya memang
`nonton-cli`, mengecek sintaksnya, lalu membandingkan versi. File hanya
diganti bila versi remote lebih baru, dan symlink `nonton-cli-en` tetap utuh.

Backend bisa update sendiri, dan `-U` setelah `-a`/`-f` diteruskan:

```sh
nonton-cli -a -U   # ani-id-cli-v4
nonton-cli -f -U   # lk21-cli
```

Set `NONTON_UPDATE_URL` untuk update dari salinan lain.

## Dependensi

- POSIX `sh` dan `tr`
- `curl` untuk `-U`; `readlink` juga bila perintahnya berupa symlink
- `cut` bila memakai `fzf`
- `fzf` opsional; tanpa itu menu memakai input bernomor biasa
- `ani-id-cli` dan `lk21-cli` di `PATH`
- tiap backend butuh `curl` dan player (`mpv` atau `vlc`); download memakai
  `yt-dlp`, dengan `ffmpeg` atau `curl` sebagai cadangan

## Penggunaan

```sh
nonton-cli
nonton-cli -a "one piece"
nonton-cli -f "avengers endgame"
nonton-cli -f -c
nonton-cli -a -q 720p -e 5-7 "naruto"
nonton-cli-en
```

Menunya:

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

Tekan Enter tanpa mengetik apa pun untuk memilih Anime. `-a` dan `-f`
melewati menu sepenuhnya.

### Opsi

| Opsi | Keterangan |
| --- | --- |
| `-a`, `--anime` | Langsung ke `ani-id-cli` |
| `-f`, `--film`, `--series` | Langsung ke `lk21-cli` |
| `-U`, `--update` | Perbarui `nonton-cli` sendiri |
| `-h`, `--help` | Tampilkan bantuan |
| `-V`, `--version` | Tampilkan versi |

Flag backend setelah `-a`/`-f` diteruskan apa adanya, jadi seluruh flag backend
bekerja: `-c`, `-q`, `-e`, `-p`, `-s`, `-S`, `--download`, `--debug`, `--vlc`,
`--no-detach`, `-U` (update backend), dan subcommand lk21-cli seperti `latest`
atau `play`. `nonton-cli` tetap menangani `-h` dan `-V` miliknya sendiri.

Letakkan `-a`/`-f` sebelum argumen pertama. `-U` sebelum argumen apa pun
memperbarui `nonton-cli`; `-U` setelah `-a`/`-f` diteruskan ke backend.

### Environment

| Variabel | Default | Keterangan |
| --- | --- | --- |
| `NONTON_ANIME_CLI` | `ani-id-cli` | Perintah anime |
| `NONTON_FILM_CLI` | `lk21-cli` | Perintah film/series |
| `NONTON_MENU` | `fzf` bila stdin/stderr terminal dan `fzf` ada, selain itu `plain` | `fzf` atau `plain` |
| `NONTON_LANG` | dari nama perintah (`id` atau `en`) | Bahasa antarmuka |
| `NONTON_UPDATE_URL` | GitHub raw `main` | URL skrip untuk `-U` |
| `NONTON_ANI_INSTALL_URL` | ani-id-cli raw `main` | URL installer untuk ani-id-cli |
| `NONTON_FILM_INSTALL_URL` | lk21-cli raw `master` | URL installer untuk lk21-cli |

Bila `fzf` terpasang, `nonton-cli` juga memberi menu fzf milik backend
(hasil pencarian, episode, kualitas) tema hitam-putih yang sama.
`FZF_DEFAULT_OPTS` yang sudah kamu set tetap dipakai dan diterapkan setelah
default ini, jadi opsimu menang.

Bahasa yang dipilih juga diteruskan ke backend, jadi prompt pencariannya
menjadi `Cari Anime:` atau `Search Anime:` sesuai bahasa.

### Kode keluar

| Kode | Arti |
| --- | --- |
| 0 | Backend selesai dengan sukses (atau `-h`/`-V`) |
| 1 | Backend tidak ada, `NONTON_MENU` tidak dikenal, atau menu dibatalkan |
| 2 | Tanpa `-a`/`-f` dan tanpa input interaktif (`EOF` atau bukan terminal) |
| lainnya | Kode keluar backend yang dipilih |

## Backend default

`nonton-cli` tidak menggabungkan katalog. Ia menampilkan menu dan menjalankan
satu backend, jadi `ani-id-cli` dan `lk21-cli` bekerja persis seperti saat
dipakai sendiri. Riwayat tetap terpisah karena tiap backend menyimpan
filenya sendiri.

```sh
nonton-cli                         # menu, Enter memilih Anime
nonton-cli -a "one piece"          # ani-id-cli
nonton-cli -f "avengers endgame"   # lk21-cli
NONTON_MENU=plain nonton-cli       # menu bernomor, tanpa fzf
```

## Anime: ani-id-cli

`-a` menjalankan `ani-id-cli`, launcher untuk sumber anime rekomendasi
(mirainime.com). Semua flag dan environment backend bekerja:

```sh
nonton-cli -a one piece
nonton-cli -a -q 720p -e 5-7 "ao ashi season 2"
nonton-cli -a -d -e 1 "kimi no na wa"
nonton-cli -a -c
nonton-cli -a --debug -e 1 naruto
```

ani-id-cli menyediakan beberapa sumber berdampingan (`ani-id-cli-v1` sampai
`-v4`). Pilih lewat `NONTON_ANIME_CLI`:

```sh
NONTON_ANIME_CLI=ani-id-cli-v3 nonton-cli -a one piece
ANI_ID_DEFAULT=v3 nonton-cli -a one piece
```

Riwayat disimpan oleh backend, misalnya
`~/.local/state/ani-id-cli-v4/history`.

## Film/Series: lk21-cli

`-f` menjalankan `lk21-cli`. Subcommand-nya juga diteruskan:

```sh
nonton-cli -f "avengers endgame"
nonton-cli -f -c
nonton-cli -f latest
nonton-cli -f series --page 2
nonton-cli -f play avengers-endgame-2019
nonton-cli -f play queen-of-tears-2024 -s 1 -e 3
```

Flag juga diteruskan: `-p`, `-s`, `-e`, `-S`, `--server`, `--player`,
`--download`, `--debug`, `--vlc`, `--no-detach`, dan `-U`.

Riwayat disimpan di `~/.local/state/lk21-cli/history`; ganti dengan
`LK21_STATE_DIR`.

## FAQ

<details>

- **Bagaimana pindah ke bahasa Inggris?** Jalankan `nonton-cli-en`, atau set
  `NONTON_LANG=en`. `NONTON_LANG=id` memaksa Indonesia lagi.
- **Perlu fzf?** Tidak. Tanpa fzf menu meminta nomor.
- **Bisa pakai satu backend saja?** Bisa, tapi installer memasang keduanya
  kalau belum ada. Untuk menyisakan satu, hapus yang lain setelahnya atau
  pasang dengan `--no-backends` lalu tambahkan sendiri yang dibutuhkan.
  `-a` atau `-f` tidak menyentuh backend yang tidak dipakai.
- **Apakah hasil pencariannya digabung?** Tidak. Menu hanya memilih backend;
  pencarian lalu berjalan di dalam backend itu.
- **Riwayat tontonan disimpan di mana?** Di file milik backend
  (`~/.local/state/ani-id-cli-v4/history`,
  `~/.local/state/lk21-cli/history`).
- **Bisa dipakai untuk skrip?** Bisa: `nonton-cli -a "one piece"` dan
  `nonton-cli -f -c` jalan tanpa menu terminal.
- **Kenapa keluar dengan kode 2?** Tidak ada `-a`/`-f` dan tidak ada input
  interaktif. Tambahkan flag-nya.
- **Bisa update backend lewat sini?** Bisa: `nonton-cli -a -U` atau
  `nonton-cli -f -U`.

**Catatan:** semua opsi menu tersedia sebagai flag; lihat
`nonton-cli --help`.

</details>

## Kontribusi

Pull request terbuka. Untuk bug atau permintaan fitur, buka
[issue](https://github.com/Zoltraak57/nonton-cli/issues).

Sebelum mengirim PR, jalankan tes:

```sh
sh tests/run.sh
```

atau:

```sh
make check
```

Tes tidak menyentuh jaringan; backend palsu dipasang di `PATH` sementara.

## Lisensi

MIT. Lihat [LICENSE](LICENSE).

## Disclaimer

Proyek ini hanya launcher. Tidak ada video yang di-host di sini, dan tidak ada
katalog yang di-scrape oleh `nonton-cli` sendiri. Seluruh konten berasal dari
backend dan sumbernya; gunakan dengan bijak dan patuhi hukum yang berlaku di
wilayah Anda.
