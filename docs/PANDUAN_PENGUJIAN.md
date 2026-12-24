# Panduan Pengujian dan Rilis (Tahap 12)

Simpan tangkapan layar setiap langkah untuk laporan. Jangan menampilkan kata
sandi, isi `key.properties`, atau token FCM secara utuh (tutupi sebagian).

## A. Firestore Security Rules

1. Firebase Console, project `cookingtime-fe1cf`, Firestore Database, tab Rules.
2. Salin dulu rules lama sebagai cadangan.
3. Ganti dengan isi berkas `firestore.rules`, lalu klik **Publish**.
4. Buka **Rules Playground**. `UID_A` = User UID akunmu (menu Authentication),
   `UID_B` = teks lain.

| No | Operasi | Path | Login sebagai | Hasil yang diharapkan |
|----|---------|------|---------------|-----------------------|
| 1 | get | /users/UID_A/favorites/1 | UID_A | Allow |
| 2 | get | /users/UID_A/favorites/1 | UID_B | Deny |
| 3 | get | /users/UID_A/notes/n1 | tidak login | Deny |
| 4 | delete | /users/UID_A/favorites/1 | UID_A | Deny (aplikasi memakai soft delete) |
| 5 | create | /users/UID_A/notes/n1 | UID_A | Allow dengan data di bawah |
| 6 | create | /users/UID_A/notes/n1 | UID_A | Deny bila `content` dikosongkan |

Data untuk nomor 5 (pakai `n1` yang belum ada): `id` = "n1", `recipeId` = "1",
`recipeName` = "Uji", `content` = "tes" (string); `createdAt` = 1, `updatedAt`
= 1 (number); `deleted` = false (boolean).

5. Di HP: tambah favorit dan catatan, buka Profil, pastikan sinkronisasi tidak
   gagal, dan dokumennya muncul di Firestore.

## B. FCM (tiga kondisi)

Jalankan `flutter run`, login, izinkan notifikasi, lalu salin teks setelah `Token FCM:` di terminal (hanya tercetak pada mode debug).
Di Console: Messaging, buat notifikasi, **Send test message**, tempel token.

| Kondisi | Cara | Hasil yang diharapkan |
|---------|------|-----------------------|
| Foreground | Aplikasi sedang dibuka | Banner di dalam aplikasi, masuk riwayat |
| Background | Tekan Home | Notifikasi sistem; diketuk membuka aplikasi, masuk riwayat |
| Terminated | Geser dari daftar aplikasi terakhir (jangan "Force stop") | Notifikasi sistem; diketuk membuka aplikasi, masuk riwayat |

## C. Offline dan sinkronisasi

1. Saat online: simpan favorit, lakukan satu pencarian di tab Cari.
2. Aktifkan mode pesawat.
3. Buka tab Favorit dan detail favorit: harus tampil (foto bisa kosong bila
   belum pernah dimuat).
4. Tab Cari: cari lagi, hasil terakhir dari cache ditampilkan.
5. Tambah catatan, lihat Profil: ada perubahan yang menunggu.
6. Matikan mode pesawat: catatan terkirim dan muncul di Firestore.

Beranda tidak memiliki cache offline. Saat offline ia menampilkan pesan
kesalahan dan "Coba lagi". Jangan mendemokan mode offline dari Beranda.

## D. Overflow

Periksa semua halaman (Welcome, Masuk, Daftar, Beranda, Cari, Favorit, Profil,
Detail, Catatan, Catatan Saya, Notifikasi) pada: posisi mendatar, ukuran huruf
HP paling besar, dan keyboard terbuka. Garis kuning-hitam berarti overflow:
catat halaman dan salin pesan dari terminal.

## E. DevTools

Jalankan, lalu buka tautan DevTools yang muncul di terminal.

| Panel | Mode | Yang dilakukan | Yang dicatat |
|-------|------|----------------|--------------|
| Inspector | `flutter run` | Pilih satu kartu resep | Susunan widget dan ukurannya |
| Network | `flutter run` | Buka Beranda, cari resep, kirim masukan | URL, metode, status, durasi (GET dan POST) |
| Performance | `flutter run --profile` | Gulir Beranda dan Cari | Waktu frame, ada tidaknya jank |
| Memory | `flutter run --profile` | Buka-tutup Detail 10 kali, lalu GC | Apakah memori turun kembali |

Tulis temuan sesuai angka yang benar-benar terlihat.

## F. Keystore, APK, dan AAB (PowerShell, di folder project)

1. Buat keystore (sekali saja), di luar folder project:

       keytool -genkey -v -keystore $env:USERPROFILE\dapurkos-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias dapurkos

   Bila `keytool` tidak dikenali, jalankan `flutter doctor -v`, cari baris
   "Java binary at", dan pakai `keytool.exe` di folder yang sama.
2. Salin `android/key.properties.example` menjadi `android/key.properties`,
   isi kata sandi dan lokasi keystore (pakai garis miring `/`). Kata sandi key
   sama dengan kata sandi keystore.
3. Cadangkan keystore dan kata sandinya di tempat aman.
4. Build:

       flutter build apk --release
       flutter build appbundle --release

   APK: `build/app/outputs/flutter-apk/app-release.apk`
   AAB: `build/app/outputs/bundle/release/app-release.aab`
5. Pastikan bukan kunci debug:

       keytool -printcert -jarfile build\app\outputs\bundle\release\app-release.aab

   "Owner" harus berisi nama yang kamu isikan, bukan "Android Debug".
6. Hapus aplikasi versi debug dari HP sebelum memasang APK rilis (tanda
   tangannya berbeda; data lokal yang belum tersinkron ikut terhapus).
7. Uji APK rilis: login, daftar resep, favorit, notifikasi, ikon, dan splash.
8. Sebelum commit, jalankan `git status`: `key.properties` dan berkas `.jks`
   tidak boleh muncul.
