# DapurKos (CookingTime)

Katalog resep hemat untuk mahasiswa kos. Pengguna dapat mencari resep, melihat bahan dan langkah, menyimpan favorit, dan menulis catatan modifikasi. Proyek Akhir Pemrograman Mobile, Soal E. Versi 1.0.0.

## Anggota dan pembagian tugas

| Nama | NIM | Tugas |
|---|---|---|
| Aprilianti Saputri | 241011005 | Unit, widget, dan integration test; desain ulang beranda, kartu resep, kategori, dan halaman cari; revisi notifikasi, profil, dan cari; laporan akhir dan SRS |
| Fuji Aprian M | 241011017 | Konfigurasi rilis, ikon, splash, Security Rules, panduan pengujian; desain ulang beranda, detail resep, dan profil; laporan akhir dan SRS |
| Nurul A’inun Qalbiy H | 241011022 | Inisialisasi proyek, tema, autentikasi, navigasi; API TheMealDB dan provider; pencarian dan cache SQLite; favorit dan catatan; sinkronisasi Firestore; FCM; laporan akhir dan SRS |

## Fitur

- Daftar, masuk, reset kata sandi (Firebase Authentication), sesi tetap aktif
- Beranda dengan kategori dan resep pilihan
- Pencarian berdasarkan nama atau kategori, dengan riwayat
- Detail resep: foto, asal, bahan, takaran, langkah
- Favorit dan catatan modifikasi per pengguna
- Offline: favorit, catatan, dan hasil pencarian terakhir
- Sinkronisasi ke Cloud Firestore
- Notifikasi (Firebase Cloud Messaging)
- Tema terang, gelap, atau mengikuti sistem
- Kirim masukan (API simulasi)
- Edit profil: ubah nama dan foto profil (foto tampil di Profil dan Beranda)

## Cara menjalankan

Kebutuhan: Flutter 3.50.1 (Dart 3.14), perangkat atau emulator Android dengan Google Play Services, dan `android/app/google-services.json` dari proyek Firebase.

```
flutter pub get
flutter run
```

Aktifkan provider Email/Password di Firebase Authentication, buat database Firestore, lalu publikasikan `firestore.rules`.

### Build release

Salin `android/key.properties.example` menjadi `android/key.properties`, isi dengan data keystore sendiri, lalu:

```
flutter build apk --release
flutter build appbundle --release
```

`key.properties` dan berkas keystore tidak boleh masuk repository.

## Cara menjalankan test

```
flutter analyze
flutter test
flutter test integration_test/app_test.dart
```

Integration test memerlukan perangkat atau emulator Android. Langkah uji manual ada di `docs/PANDUAN_PENGUJIAN.md`.

## Endpoint API

| Metode | Endpoint | Fungsi |
|--------|----------|--------|
| GET | `https://www.themealdb.com/api/json/v1/1/search.php?s={nama}` | Cari resep |
| GET | `.../filter.php?c={kategori}` | Resep per kategori |
| GET | `.../lookup.php?i={id}` | Detail resep |
| GET | `.../categories.php` | Daftar kategori |
| POST | `https://jsonplaceholder.typicode.com/posts` | Kirim masukan (simulasi, tidak disimpan) |

Kategori: Breakfast (Sarapan), Beef (Makan Siang), Chicken (Makan Malam), Dessert (Dessert), Vegan (Diet).

## Struktur data Firestore

| Path | Isi |
|------|-----|
| `users/{uid}` | fcmToken, fcmTokenUpdatedAt, platform, photo |
| `users/{uid}/favorites/{recipeId}` | recipeId, recipe, savedAt, updatedAt, deleted |
| `users/{uid}/notes/{noteId}` | id, recipeId, recipeName, content, createdAt, updatedAt, deleted |

## Struktur data SQLite (`cookingtime.db`, versi 3)

| Tabel | Kunci utama | Kolom lain |
|-------|-------------|------------|
| recipe_cache | id | position, json, search_query, search_category, cached_at |
| favorites | (user_id, recipe_id) | recipe_json, saved_at, updated_at, is_synced, is_deleted |
| notes | id | user_id, recipe_id, recipe_name, content, created_at, updated_at, is_synced, is_deleted |

SharedPreferences: `search_history`, `theme_mode`.

## Struktur folder

```
lib/        main.dart, auth_gate.dart, models, state, services, storage, pages, widgets, theme, utils
test/       helpers, unit, widget
integration_test/
docs/
```

## Penggunaan alat bantu AI

Sebagian kode (sampai tahap 11 pengembangan) dibuat dengan bantuan asisten AI lain. Claude (Anthropic) dipakai untuk audit kode, perbaikan bug, penulisan test, konfigurasi rilis, desain ulang tampilan, dan penyusunan dokumen.

## Sumber data

Data resep dan gambar: [TheMealDB](https://www.themealdb.com).
