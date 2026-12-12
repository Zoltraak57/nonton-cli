# nonton-cli Design

**Date:** 2026-12-12
**Status:** Approved

## Intent

Satu pintu masuk untuk dua CLI yang sudah ada: `ani-id-cli` (anime) dan
`lk21-cli` (film/series). Pengguna membuka `nonton-cli`, memilih mau nonton
anime atau film, lalu langsung masuk ke pencarian CLI yang dipilih.

Ini bukan pencarian gabungan. Kedua backend tetap bekerja persis seperti
sekarang; `nonton-cli` hanya memilih backend dan meneruskan argumen.

## Goals

- `nonton-cli` tanpa argumen menampilkan menu Anime / Film-Series.
- Pilihan 1 menjalankan `ani-id-cli`; pilihan 2 menjalankan `lk21-cli`.
- `-a`/`--anime` dan `-f`/`--film` melewati menu.
- Semua argumen lain diteruskan apa adanya ke backend: `-c`, `-q`, `-p`,
  `-s`, `-e`, `-S`, `--download`, `--debug`, `--vlc`, `--no-detach`, `-U`,
  dan judul pencarian.
- Menu memakai `fzf` bila tersedia; kalau tidak, input bernomor biasa.
- Tanpa TTY dan tanpa `-a`/`-f`, CLI berhenti dengan pesan jelas, tidak
  menunggu input.
- Pesan jelas bila backend tidak ditemukan.
- README bahasa Indonesia dan Inggris.

## Non-goals

- Tidak menggabungkan hasil pencarian kedua sumber.
- Tidak mengubah `ani-id-cli` atau `lk21-cli`.
- Tidak menyatukan history; `-c` tetap memakai history backend masing-masing.
- Tidak ada installer di versi pertama; pemasangan menyalin satu skrip.
- Tidak ada GUI.

## Constraints

- POSIX `sh`; tanpa bashism, tanpa `sudo`.
- Exit code dan output backend dipertahankan (pakai `exec`).
- Argumen dengan spasi atau kutip harus sampai utuh.
- Nama perintah bisa diganti lewat `NONTON_ANIME_CLI` dan `NONTON_FILM_CLI`.
- Perilaku `fzf`/plain bisa dipaksa lewat `NONTON_MENU=fzf|plain`.

## Approaches

1. **Dispatcher tipis** — satu skrip yang memilih backend lalu `exec`.
   Cepat, tidak menyentuh backend, mudah diuji. Dipilih.
2. **Pencarian gabungan** — menanyakan kedua sumber sekaligus dan
   menggabungkan hasil. Butuh mode `--json` di kedua backend dan pemetaan
   flag yang saling bertabrakan (`-q`, `-e`, `-p`). Lebih besar dari yang
   diminta.
3. **Gabung kode** — menyalin kedua scraper ke satu file. Dua kali lipat
   kode yang dirawat dan satu bug bisa merusak dua sumber. Ditolak.

## Decisions

- Repo baru `nonton-cli`, satu skrip `nonton-cli` + tes. Dua repo lama tidak
  diubah.
- Flag milik `nonton-cli` hanya `-a`, `-f`, `-h`, `-V`; sisanya diteruskan.
  Flag ini harus berada sebelum argumen pertama (mis.
  `nonton-cli -a "one piece"`). Ini mengikuti kebiasaan CLI dan menjaga
  penerusan argumen tetap aman tanpa array bash.
- Menu default memilih Anime saat Enter langsung ditekan.
- Menu bernomor menerima `1`, `2`, `a`, `f`, `anime`, `film`, `series`
  (tidak peka huruf besar/kecil untuk bentuk kata).
- Tanpa TTY dan tanpa pilihan: pesan error lalu exit 2.
- Backend tidak ditemukan: pesan error lalu exit 1.
- Versi awal `1.0.0`.

## What Is Left to the Builder

- Susunan tes dan nama fungsi persisnya ada di rencana implementasi.
- Teks bantuan dan README mengikuti gaya proyek `ani-id-cli` dan
  `lk21-cli` yang sudah ada.
