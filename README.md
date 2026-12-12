# Catatkas: Keuangan Mahasiswa

Aplikasi mobile pencatat keuangan bulanan mahasiswa berbasis **Flutter & Dart (Null Safety)** untuk mata kuliah **Pengembangan Aplikasi Mobile (TIN6145)**.  
Catatkas membantu mahasiswa mencatat pemasukan dan pengeluaran, mengatur batas anggaran per kategori secara *offline-first* (SQLite + Cloud Firestore), serta mengecek dan mengonversi kurs mata uang secara *real-time* melalui REST API.

Dokumen spesifikasi lengkap (design system, skema database, kontrak model, dan kontrak navigasi) tersedia di [`prd_catatkas_modular_development.md`](prd_catatkas_modular_development.md).

---

## Fitur Utama

- **Autentikasi & Profil Pengguna:** Registrasi, login, tampilan profil, dan logout aman (beserta pembersihan cache lokal) menggunakan Firebase Authentication dan Cloud Firestore.
- **Dashboard Keuangan & Navigasi Drawer:** Ringkasan saldo utama, total pemasukan, total pengeluaran, filter periode bulanan, filter jenis transaksi, peringatan anggaran (`> 80%`), serta navigasi Drawer antarhalaman.
- **Manajemen Transaksi & Anggaran (CRUD):** Tambah, ubah, dan hapus transaksi maupun batas anggaran bulanan per kategori (`Makan`, `Kos`, `Transportasi`, `Uang Saku`, `Kuliah`, `Hiburan`, `Lainnya`) dengan indikator progres warna adaptif.
- **Arsitektur Offline-First (SQLite + Firestore):** Data dimuat instan dari cache SQLite lokal lalu disinkronkan di latar belakang dengan Cloud Firestore menggunakan ID `String` dan skema field yang identik.
- **Konversi Kurs Mata Uang Real-Time:** Mengambil data kurs berbasis HTTPS melalui REST API dengan penanganan *loading*, *error* + tombol *retry*, daftar kurs populer, serta kalkulator konversi langsung dan silang antar mata uang.
- **Preferensi Tema & Mata Uang:** Mode terang/gelap (*Light/Dark Mode*) dan kode mata uang default (ISO 4217, default `IDR`) tersimpan permanen melalui `SharedPreferences`.

---

## Pemetaan Modul, File, dan Layar

Proyek ini dikembangkan dengan **Feature-Based / Modular Architecture** agar setiap anggota dapat bekerja secara paralel pada branch masing-masing dengan minim konflik.

| Anggota / Modul | Layar dan fitur | Route | File utama |
| :--- | :--- | :--- | :--- |
| **Putra — Core, autentikasi, profil, dan pengaturan** | Splash, Login, Daftar, profil, preferensi tema/mata uang, dan Logout | `/splash`, `/login`, `/register`, `/settings` | `lib/main.dart`, `lib/config/app_theme.dart`, `lib/config/app_routes.dart`, `lib/services/auth_service.dart`, `lib/services/prefs_service.dart`, `lib/providers/auth_provider.dart`, `lib/providers/theme_provider.dart`, `lib/screens/splash_page.dart`, `lib/screens/login_page.dart`, `lib/screens/register_page.dart`, `lib/screens/settings_page.dart` |
| **Helga — Data, transaksi, dan anggaran** | Tambah/Ubah Transaksi, daftar anggaran bulanan per kategori | `/transaction-form`, `/budget` | `lib/models/transaction_model.dart`, `lib/models/budget_model.dart`, `lib/services/local_db_service.dart`, `lib/services/firestore_service.dart`, `lib/providers/finance_provider.dart`, `lib/screens/transaction_form_page.dart`, `lib/screens/budget_page.dart`, `lib/widgets/budget_progress_card.dart` |
| **Kevin — Dashboard dan kurs mata uang** | Dashboard, ringkasan/filter transaksi, kalkulator konversi dan daftar kurs | `/home`, `/currency` | `lib/config/api_config.dart`, `lib/models/currency_rate_model.dart`, `lib/services/currency_service.dart`, `lib/utils/currency_formatter.dart`, `lib/screens/home_page.dart`, `lib/screens/currency_page.dart`, `lib/widgets/summary_card.dart`, `lib/widgets/transaction_tile.dart` |

---

## Teknologi & Struktur Proyek

### Tech Stack
- **Framework:** Flutter (Material 3) & Dart (Null Safety)
- **State Management:** `provider` (`ChangeNotifier`)
- **Backend & Auth:** `firebase_core`, `firebase_auth`, `cloud_firestore`
- **Local Storage:** `sqflite`, `path`, `shared_preferences`
- **Networking & Formatting:** `http`, `intl`

### Struktur Direktori
```text
lib/
  config/       # Tema (app_theme.dart), kontrak route (app_routes.dart), endpoint API (api_config.dart)
  models/       # Shared models (TransactionModel, BudgetModel, CurrencyRateModel)
  providers/    # State management (FinanceProvider, AuthProvider, ThemeProvider)
  screens/      # Halaman UI (Login, Register, Home, TransactionForm, Budget, Currency, Settings)
  services/     # Layanan Firebase, SQLite, SharedPreferences, dan REST API Kurs
  utils/        # Helper format mata uang & tanggal (currency_formatter.dart)
  widgets/      # Komponen UI reusable (BudgetProgressCard, SummaryCard, TransactionTile)
test/           # Unit test & widget test per modul (models, services, providers, utils, widgets, screens)
```

### Kontrak Data & Navigasi Penting
- **Transaksi:** Cloud Firestore `users/{uid}/transactions/{id}` dan tabel SQLite `transactions`.
- **Anggaran:** Cloud Firestore `users/{uid}/budgets/{id}` dan tabel SQLite `budgets` (format ID: `"{category}_{month}_{year}"`).
- **Penyelarasan Tipe:** ID bertipe `String` yang identik di SQLite & Firestore, nama field 100% sama, tanggal disimpan sebagai string ISO-8601, dan nominal uang sebagai `double`/`REAL`.
- **Named Routes:** Seluruh perpindahan halaman wajib menggunakan konstanta di `lib/config/app_routes.dart` (`/login`, `/register`, `/home`, `/transaction-form`, `/budget`, `/currency`, `/settings`).

---

## Langkah Menjalankan Proyek

### 1. Prasyarat
Pastikan perangkat sudah memasang:
- **Flutter SDK** dan **Dart SDK** sesuai constraint pada `pubspec.yaml`.
- **Android Studio / Android SDK** beserta emulator Android atau perangkat fisik Android (USB Debugging aktif).
- **Git**.

> **Catatan Windows:** Flutter memerlukan dukungan *symlink* saat membangun plugin. Jika muncul peringatan terkait symlink, aktifkan **Developer Mode** melalui *Windows Settings* (`start ms-settings:developers`).

### 2. Jalankan Aplikasi

Jalankan perintah berikut dari direktori proyek (direktori yang berisi `pubspec.yaml`):

```bash
flutter doctor
flutter pub get
flutter devices
flutter run
```
Pilih emulator atau perangkat Android yang terdeteksi. File `pubspec.lock` disertakan di repository agar versi dependensi tetap konsisten di seluruh perangkat tim.

### 3. Akun Uji

Gunakan akun berikut untuk mencoba alur login:

| Email | Kata sandi |
| :--- | :--- |
| `test02@gmail.com` | `12345678` |

Akun ini hanya untuk demonstrasi/pengujian aplikasi. Jangan gunakan kata sandi tersebut untuk akun pribadi atau layanan lain. Login dan data cloud memerlukan konfigurasi Firebase proyek yang aktif.

### 4. Analisis Kode & Pengujian
Untuk memastikan tidak ada error lint dan seluruh unit/widget test berjalan normal:
```bash
flutter analyze
flutter test
```

### 5. Screenshot Pengujian

Folder [`screenshots/`](screenshots/) berisi tangkapan layar dari pengujian black-box pada alur utama, termasuk autentikasi, transaksi, anggaran, konversi kurs, pengaturan, dan logout. Nama berkas diawali ID skenario `BB-XX`.

---

## Konfigurasi Firebase

Proyek ini terhubung ke Firebase project **`catat-kas-e1427`** melalui file berikut:
- `android/app/google-services.json`
- `lib/firebase_options.dart`
- `firebase.json`

Firebase diinisialisasi di `lib/main.dart` sebelum aplikasi dijalankan, dengan layanan **Firebase Authentication** dan **Cloud Firestore** yang telah diaktifkan di Firebase Console.

> **Catatan Platform:** Target utama proyek ini adalah **Android** (beserta konfigurasi dasar iOS). Konfigurasi platform desktop/web pada `firebase_options.dart` belum lengkap. Jika `applicationId` / package name Android diubah, daftarkan ulang aplikasi di Firebase Console dan jalankan ulang FlutterFire CLI.

---

## Daftar Sumber Luar & Referensi

Proyek ini memanfaatkan layanan API eksternal, pustaka sumber terbuka (*open-source*), dan dokumentasi resmi berikut:

### 1. REST API Eksternal
- **Open ExchangeRate-API v6** — `https://open.er-api.com/v6/latest/{base}`  
  Layanan REST API HTTPS gratis tanpa API key yang digunakan oleh `CurrencyService` untuk mengambil data kurs mata uang terbaru (default base `IDR`).  
  Dokumentasi: https://www.exchangerate-api.com/docs/free

### 2. Backend-as-a-Service (BaaS)
- **Firebase (Google)** — Firebase Authentication & Cloud Firestore melalui plugin resmi FlutterFire (`firebase_core`, `firebase_auth`, `cloud_firestore`).  
  Dokumentasi: https://firebase.flutter.dev/

### 3. Pustaka / Package (`pub.dev`)
- [`provider`](https://pub.dev/packages/provider) — State management berbasis `ChangeNotifier`.
- [`sqflite`](https://pub.dev/packages/sqflite) & [`path`](https://pub.dev/packages/path) — Basis data lokal SQLite untuk cache *offline-first*.
- [`sqflite_common_ffi`](https://pub.dev/packages/sqflite_common_ffi) — Dukungan pengujian unit SQLite pada lingkungan desktop/CI (`dev_dependencies`).
- [`shared_preferences`](https://pub.dev/packages/shared_preferences) — Penyimpanan preferensi tema dan mata uang default secara lokal.
- [`http`](https://pub.dev/packages/http) — Klien HTTP untuk konsumsi REST API kurs mata uang.
- [`intl`](https://pub.dev/packages/intl) — Pemformatan nominal mata uang dan tanggal.
- [`flutter_lints`](https://pub.dev/packages/flutter_lints) — Aturan analisis statis standar Flutter.

### 4. Referensi Dokumentasi & Desain
- **Flutter Documentation:** https://docs.flutter.dev/
- **Material Design 3 Guidelines:** https://m3.material.io/
- **Dart Language Documentation:** https://dart.dev/guides
