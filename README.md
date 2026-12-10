# Catatkas

Aplikasi pencatat keuangan bulanan mahasiswa. Proyek ini dibuat dengan Flutter dan dirancang dengan arsitektur modular agar anggota tim dapat mengembangkan fitur secara paralel.

## Fitur yang direncanakan

- Autentikasi dan profil pengguna dengan Firebase Authentication dan Cloud Firestore.
- Pencatatan pemasukan/pengeluaran serta anggaran per kategori.
- Cache lokal SQLite untuk mendukung penggunaan offline.
- Konversi kurs mata uang melalui REST API.
- Pengaturan tema dan mata uang dengan `SharedPreferences`.

Spesifikasi lengkap, kontrak data, desain, pembagian tugas, dan workflow ada di [`prd_catatkas_modular_development.md`](prd_catatkas_modular_development.md).

## Persiapan

Pasang:

- Flutter SDK dan Dart SDK yang memenuhi batas di `pubspec.yaml`.
- Android Studio/Android SDK atau perangkat Android untuk menjalankan aplikasi.
- Git.

Di Windows, Flutter mungkin meminta dukungan symlink saat membangun plugin. Aktifkan **Developer Mode** dari Windows Settings jika pesan tersebut muncul.

## Menjalankan proyek

Clone repository, lalu dari direktori proyek jalankan:

```bash
flutter doctor
flutter pub get
flutter devices
flutter run
```

Pilih emulator atau perangkat Android yang terdeteksi. `pubspec.lock` disertakan agar versi dependensi tetap konsisten.

## Firebase

Konfigurasi Android proyek ini menggunakan Firebase project `catat-kas-e1427`:

- `android/app/google-services.json`
- `lib/firebase_options.dart`
- `firebase.json`

Firebase diinisialisasi di `lib/main.dart` sebelum aplikasi dijalankan. Dependensi `firebase_core`, `firebase_auth`, dan `cloud_firestore` sudah ditambahkan. Auth/Firestore sudah ditambahkan di Firebase Console

Saat ini target konfigurasi Firebase yang dipastikan adalah Android dan iOS. Konfigurasi platform lain di `firebase_options.dart` belum lengkap dan tidak berarti aplikasi siap dijalankan di platform tersebut. Jika package name Android diubah, daftarkan package baru di Firebase dan buat ulang konfigurasi dengan FlutterFire CLI.

## Struktur kode

```text
lib/
  config/       # Tema dan kontrak nama route
  models/       # Model data bersama
  providers/    # State management (Provider/ChangeNotifier)
  screens/      # Halaman aplikasi
  services/     # Firebase, SQLite, preferensi, dan API
  widgets/      # Komponen UI reusable
```

Folder fitur mengikuti pembagian di PRD. Gunakan `lib/config/app_theme.dart` untuk konstanta tema dan `lib/config/app_routes.dart` untuk nama named route; jangan membuat nama route sendiri tanpa menyelaraskan dengan tim.

### Kontrak data penting

- Transaksi disimpan pada `users/{uid}/transactions/{id}` dan tabel SQLite `transactions`.
- Anggaran disimpan pada `users/{uid}/budgets/{id}` dan tabel SQLite `budgets`.
- Gunakan ID bertipe `String` yang sama di Firestore dan SQLite.
- Field Firestore dan kolom SQLite harus memiliki nama yang sama.
- Tanggal disimpan sebagai string ISO-8601; nominal uang sebagai `double`/`REAL`.
- Baca ringkasan kontrak dan alur sinkronisasi di Bagian 3–5 PRD sebelum mengimplementasikan model atau navigasi.

## Pembagian kerja

- **Putra:** core aplikasi, tema dan route, autentikasi, profil, pengaturan, dan preferensi.
- **Helga:** model transaksi/anggaran, Firestore + SQLite, sinkronisasi, dan halaman transaksi/anggaran.
- **Kevin:** dashboard, Drawer, integrasi API kurs, widget reusable, dan dokumentasi/presentasi.

Daftar file dan deliverable lengkap tersedia di Bagian 6 PRD. Sebelum mengubah kontrak bersama (model, field database, route), koordinasikan dengan anggota lain.

## Workflow Git tim

1. Kerjakan setup bersama pada `main` sesuai kesepakatan tim.
2. Untuk pengembangan paralel, gunakan branch:
   - `feat/auth-settings`
   - `feat/database-crud`
   - `feat/dashboard-api`
3. Commit perubahan kecil dengan pesan yang jelas, lalu push branch dan gabungkan ke `main` setelah ditinjau.
4. Jangan commit file lokal seperti `android/local.properties`, file build, atau secret.

## Status saat ini

Kerangka Flutter, dependensi Firebase, konfigurasi Firebase Android, tema dasar, dan konstanta route sudah tersedia. Halaman fitur dan implementasi autentikasi/database/API masih dikembangkan. Route halaman harus didaftarkan di `MaterialApp` ketika halaman terkait tersedia; konfigurasi route awal saat ini belum lengkap untuk alur aplikasi.
