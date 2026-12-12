# nonton-cli

Satu pintu masuk untuk nonton anime atau film/series dari terminal:

- **Anime** → [`ani-id-cli`](https://github.com/Zoltraak57/ani-id-cli)
- **Film/Series** → [`lk21-cli`](https://github.com/Zoltraak57/lk21-cli)

`nonton-cli` menampilkan menu kecil, lalu meneruskan pencarian ke CLI yang
kamu pilih. Katalognya tidak digabung; kedua backend tetap bekerja seperti
biasa.

## Kebutuhan

- POSIX `sh`, `curl`
- `ani-id-cli` dan `lk21-cli` terpasang dan ada di `PATH`
- `fzf` opsional; tanpa itu menu memakai input bernomor biasa

## Instalasi

```sh
install -m 755 nonton-cli ~/.local/bin/
```

Atau:

```sh
make install            # /usr/local/bin
make install PREFIX="$HOME/.local"
```

## Pemakaian

```text
$ nonton-cli
Mau nonton apa?
  1) Anime
  2) Film/Series
Pilihan [1]: 1

Search Anime: one piece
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
| `-f`, `--film` | Langsung ke `lk21-cli` |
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
| `NONTON_MENU` | `fzf` bila ada | `fzf` atau `plain` |

## Pengembangan

```sh
make test    # jalankan tes
make check   # cek sintaks + tes
```

Tes tidak memakai jaringan; backend palsu dipasang di `PATH` sementara.
