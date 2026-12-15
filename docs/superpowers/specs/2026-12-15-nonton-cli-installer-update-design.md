# nonton-cli Installer & Self-Update Design

**Date:** 2026-12-15
**Status:** Approved

## Intent

Menyamakan cara pasang dan update `nonton-cli` dengan dua backend-nya,
`ani-id-cli` dan `lk21-cli`: satu perintah `curl`, installer bilingual, dan
flag `-U` yang benar-benar memperbarui skrip.

## Goals

- `install.sh` dan `install.id.sh` bisa dijalankan lewat `curl` tanpa sudo.
- Installer memasang `nonton-cli` dan symlink `nonton-cli-en`.
- `nonton-cli -U` / `--update` memperbarui skripnya sendiri dari GitHub.
- Update mengikuti symlink: `nonton-cli-en -U` mengganti target dan
  mempertahankan link.
- README EN/ID memakai perintah installer dan mendokumentasikan `-U`.
- Tes installer dan self-update, tanpa jaringan.
- Versi naik ke `1.2.0`.

## Non-goals

- `-U` tidak memperbarui backend. Itu tetap lewat `nonton-cli -a -U` dan
  `nonton-cli -f -U`.
- Tidak ada file config, flag uninstall, paket `.deb`/AUR, atau GUI.
- Tidak menggabungkan katalog atau history.
- Tidak mengubah perilaku backend dan penerusan argumen yang sudah ada.

## Constraints

- POSIX `sh`; tanpa bashism, tanpa `sudo`.
- `-U` hanya dikenali pada pemindaian flag awal. `nonton-cli -a -U` tetap
  diteruskan ke backend seperti sekarang.
- File hasil unduhan harus divalidasi sebelum menggantikan skrip berjalan.
- Mode executable dipertahankan; symlink tidak boleh berubah menjadi file
  biasa.
- Tes tidak boleh menyentuh jaringan; URL update dan installer bisa diarahkan
  ke `file://`.

## Approaches

1. **Self-update di dalam skrip + installer sendiri.** Sama seperti
   `lk21-cli`: unduh ke file sementara, validasi, bandingkan versi, lalu
   ganti. Installer terpisah hanya untuk pemasangan awal. Konsisten dengan
   dua backend dan tidak butuh alat tambahan. **Dipilih.**
2. **`-U` menjalankan `install.sh`.** Installer harus diunduh dulu, lalu
   mendeteksi prefix dan menimpa symlink. Dua unduhan, satu titik gagal
   tambahan, dan installer versi lama bisa merusak update. Ditolak.
3. **`-U` hanya mencetak perintah manual.** Tidak memperbarui apa pun dan
   berbeda dari dua backend. Ditolak.

## Decisions

- `version_number` menjadi `1.2.0`.
- Pemindaian argumen awal menambah `-U | --update`; begitu ditemukan, skrip
  memperbarui diri lalu keluar 0. Flag lain setelah argumen pertama tetap
  diteruskan.
- URL update: `NONTON_UPDATE_URL`, default
  `https://raw.githubusercontent.com/Zoltraak57/nonton-cli/main/nonton-cli`.
- Update memakai `curl`, file sementara di folder skrip, dan `mv` agar
  penggantian atomik. Path diselesaikan lewat symlink (maksimal 20 hop).
- Validasi unduhan: ada baris `version_number="..."`, shebang `#!/bin/sh`,
  header mengandung `nonton-cli`, dan lolos `sh -n`. Versi dibandingkan
  numerik per komponen.
- Pesan update memakai bahasa yang sama dengan menu (`id`/`en`) dan ditulis
  ke stderr. Sudah terbaru dan berhasil update sama-sama exit 0; gagal
  unduh/validasi/tulis exit 1.
- `install.sh` meniru installer `lk21-cli`: `--prefix`, `--lang`, `--yes`,
  `--no-deps`, `--interactive`, `-h`. Default prefix `~/.local/bin`, atau
  `$PREFIX/bin` di Termux. Sumber diambil dari checkout bila ada, selain itu
  diunduh dari `NONTON_INSTALL_URL`.
- Installer mengecek `curl`; `fzf` hanya petunjuk opsional; backend yang
  belum ada diberi peringatan tapi tidak memblokir. Setelah memasang, ia
  menjalankan `nonton-cli -V` dan `nonton-cli-en -V`, membuat symlink relatif,
  lalu memberi petunjuk `PATH` bila perlu.
- `install.id.sh` adalah pembungkus `--lang id`, termasuk saat dijalankan
  langsung lewat `curl`.
- `Makefile` menambah cek sintaks kedua installer; `make install` tetap
  membuat symlink seperti sekarang.
- README EN/ID: `Quick install` memakai `curl`, tabel opsi menambah `-U`,
  bagian `Update` menjelaskan `-U` dan `NONTON_UPDATE_URL`.

## What Is Left to the Builder

- Teks pesan update/installer dan nama variabel internal.
- Susunan tes: installer (prefix, symlink, bahasa, unduh via `file://`,
  kegagalan unduhan) dan update (versi lebih baru, sama, unduhan rusak,
  symlink).
- Penyesuaian kecil pada tes lama bila `-V`/`-h` berubah output.
