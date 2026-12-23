# Angkat: cara memasang ke iPhone dari Windows

Aplikasi iPhone hanya bisa dikompilasi di Mac. GitHub menyediakan Mac itu secara online, jadi Anda cukup memakai Windows.

Yang diperlukan: iPhone dengan iOS 17 ke atas, kabel USB, akun GitHub gratis, dan Apple ID.

## Bagian 1: membuat berkas aplikasi (sekali saja)

1. Ekstrak ZIP ini di komputer.
2. Buka github.com, masuk, lalu buat repository baru, misalnya `angkat`. Pilih **Public** supaya kompilasinya gratis.
3. Di halaman repository, klik **uploading an existing file**.
4. Buka folder hasil ekstrak, pilih **semua isinya** (termasuk folder `.github`), lalu seret ke halaman itu. Klik **Commit changes**.
5. Buka tab **Actions**. Proses "Buat aplikasi iPhone" berjalan sendiri. Tunggu sampai centang hijau.
6. Klik proses itu, lalu unduh **Angkat-ipa** di bagian Artifacts. Ekstrak, isinya `Angkat.ipa`.

Kalau hasilnya silang merah, unduh **log-kesalahan** di tempat yang sama dan kirimkan ke Claude.

Kode di repository Public bisa dilihat orang lain, tetapi catatan latihan Anda tidak ikut: catatan hanya ada di iPhone.

## Bagian 2: memasang ke iPhone

1. Pasang **Sideloadly** dari sideloadly.io. Ikuti petunjuk di situsnya soal iTunes dan iCloud versi Windows.
2. Sambungkan iPhone dengan kabel, lalu pilih Trust di iPhone.
3. Seret `Angkat.ipa` ke Sideloadly, isi Apple ID Anda, klik **Start**.
4. Di iPhone: Settings > General > VPN & Device Management, ketuk Apple ID Anda, lalu Trust.
5. Di iPhone: Settings > Privacy & Security > Developer Mode, nyalakan. iPhone akan restart.
6. Buka Angkat.

## Perpanjangan 7 hari

Dengan Apple ID gratis, Apple membatasi aplikasi semacam ini 7 hari. Setelah itu aplikasi tidak bisa dibuka sampai dipasang ulang.

- Ulangi Bagian 2 langkah 2 dan 3 dengan Apple ID yang sama. **Jangan hapus aplikasinya dulu**, karena menghapus aplikasi menghapus catatan.
- Sesekali buka Pengaturan > Simpan cadangan di aplikasi, lalu simpan ke iCloud Drive.
- Akun Apple Developer berbayar memperpanjang masa ini menjadi sekitar 1 tahun.

## Kalau ada Mac

Buka `Angkat.xcodeproj` dengan Xcode 16 atau lebih baru, pilih tim Anda di Signing & Capabilities, sambungkan iPhone, lalu tekan Run.
