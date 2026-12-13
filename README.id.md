# nonton-cli

[English](README.md) · Bahasa Indonesia

Satu pintu masuk untuk nonton anime atau film/series dari terminal:

- **Anime** → [`ani-id-cli`](https://github.com/Zoltraak57/ani-id-cli)
- **Film/Series** → [`lk21-cli`](https://github.com/Zoltraak57/lk21-cli)

`nonton-cli` menampilkan menu hitam-putih minimalis, lalu meneruskan
pencarian ke CLI yang kamu pilih. Katalognya tidak digabung; kedua backend
tetap bekerja seperti biasa.

Dua perintah memakai skrip yang sama:

- `nonton-cli` — antarmuka Indonesia
- `nonton-cli-en` — antarmuka Inggris

## Kebutuhan

- POSIX `sh` dengan `tr` (dan `cut` bila memakai `fzf`)
- `ani-id-cli` dan `lk21-cli` terpasang dan ada di `PATH`; keduanya butuh
  `curl` dan pemutar (`mpv` atau `vlc`)
- `fzf` opsional; tanpa itu menu memakai input bernomor biasa

## Instalasi

```sh
install -Dm755 nonton-cli ~/.local/bin/nonton-cli
ln -sf nonton-cli ~/.local/bin/nonton-cli-en
```

Atau:

```sh
make install            # /usr/local/bin
make install PREFIX="$HOME/.local"
```

## Pemakaian

```text
$ nonton-cli                  # Indonesia
Mau nonton apa?
  1) Anime
  2) Film/Series
Pilihan [1]: 1

 Cari  Anime: one piece
```

```text
$ nonton-cli-en               # Inggris
What do you want to watch?
  1) Anime
  2) Film/Series
Choice [1]: 1

 Search  Anime: one piece
```

Lewati menu:

```sh
nonton-cli -a "one piece"        # anime
nonton-cli -f "avengers"         # film/series
nonton-cli -f -c                 # lanjut film terakhir
nonton-cli -a -q 720p -e 5-7 "naruto"
```

| Opsi | Keterangan |
| --- | --- |
| `-a`, `--anime` | Langsung ke `ani-id-cli` |
| `-f`, `--film`, `--series` | Langsung ke `lk21-cli` |
| `-h`, `--help` | Tampilkan bantuan |
| `-V`, `--version` | Tampilkan versi |

Argumen lain diteruskan apa adanya ke backend yang dipilih, termasuk `-c`,
`-q`, `-p`, `-s`, `-e`, `-S`, `--download`, `--debug`, `--vlc`,
`--no-detach`, dan `-U`.

Letakkan `-a`/`-f` sebelum argumen pertama. `-c` membaca history backend yang
dipilih, jadi history anime dan film tetap terpisah.

## Lingkungan

| Variabel | Default | Keterangan |
| --- | --- | --- |
| `NONTON_ANIME_CLI` | `ani-id-cli` | Perintah anime |
| `NONTON_FILM_CLI` | `lk21-cli` | Perintah film/series |
| `NONTON_MENU` | `fzf` bila stdin/stderr terminal dan `fzf` ada, selain itu `plain` | `fzf` atau `plain` |
| `NONTON_LANG` | dari nama perintah (`id` atau `en`) | Bahasa antarmuka |

Bila `fzf` terpasang, `nonton-cli` juga memberi menu fzf milik backend
(hasil pencarian, episode, kualitas) tema hitam-putih yang sama.
`FZF_DEFAULT_OPTS` yang sudah kamu set tetap dipakai dan diterapkan setelah
default ini, jadi opsimu menang.

Bahasa yang dipilih juga diteruskan ke backend, jadi prompt pencariannya
menjadi `Cari Anime:` atau `Search Anime:` sesuai bahasa.

## Kode keluar

| Kode | Arti |
| --- | --- |
| 0 | Backend selesai dengan sukses (atau `-h`/`-V`) |
| 1 | Backend tidak ada, `NONTON_MENU` tidak dikenal, atau menu dibatalkan |
| 2 | Tanpa `-a`/`-f` dan tanpa input interaktif (`EOF` atau bukan terminal) |
| lainnya | Kode keluar backend yang dipilih |

## Pengembangan

```sh
make test    # jalankan tes
make check   # cek sintaks + tes
```

Tes tidak memakai jaringan; backend palsu dipasang di `PATH` sementara.
