# Product Requirements Document (PRD): Catatkas

**Judul Proyek:** Catatkas: Keuangan Mahasiswa
**Mata Kuliah:** Pengembangan Aplikasi Mobile (TIN6145)
**Target Platform:** Android (Flutter & Dart — Null Safety)
**Tim Pengembang:** 3 Anggota (Pengembangan Modular)

---

## 1. Gambaran Umum & Arsitektur Modular

**Catatkas** adalah aplikasi pencatat keuangan bulanan mahasiswa yang mendukung pencatatan pemasukan/pengeluaran, pengelolaan batas anggaran per kategori, serta konversi kurs mata uang secara *real-time*.

Untuk memungkinkan 3 anggota bekerja secara paralel tanpa saling mengganggu (*merge conflict*), proyek ini menggunakan **Feature-Based / Modular Architecture** dengan kontrak data, skema database, dan navigasi yang disepakati di awal.

### Tech Stack Wajib (`pubspec.yaml`)
* **State Management:** `provider` (`ChangeNotifier`)
* **Backend & Auth (BaaS):** `firebase_core`, `firebase_auth`, `cloud_firestore`
* **Local Storage:** `sqflite` + `path` (cache data utama CRUD), `shared_preferences` (pengaturan & tema)
* **Networking:** `http` (REST API Kurs Mata Uang via HTTPS)
* **Utility:** `intl` (format mata uang Rupiah & tanggal)

---

## 2. Design System & Penyelarasan UI

Seluruh anggota **wajib** menggunakan konstanta desain berikut (diletakkan di `lib/config/app_theme.dart`) agar tampilan antarhalaman seragam dan tidak terlihat seperti dibuat oleh orang berbeda.

### A. Palet Warna (`AppColors`)

| Peran | Nama Variabel | Kode Hex | Penggunaan |
| :--- | :--- | :--- | :--- |
| Primary | `primary` | `#1E88E5` | AppBar, tombol utama, ikon aktif |
| Secondary / Accent | `secondary` | `#26A69A` | Highlight, badge sekunder |
| Pemasukan (Income) | `income` | `#2E7D32` | Nominal pemasukan, ikon panah masuk |
| Pengeluaran (Expense) | `expense` | `#D32F2F` | Nominal pengeluaran, peringatan over-budget |
| Peringatan (Warning) | `warning` | `#F57C00` | Progress bar anggaran > 80% |
| Background (Light) | `bgLight` | `#F5F7FA` | Latar belakang Scaffold |
| Surface / Card | `surface` | `#FFFFFF` | Kartu transaksi, kartu ringkasan |
| Teks Utama | `textPrimary` | `#212121` | Judul, nominal utama |
| Teks Sekunder | `textSecondary` | `#757575` | Tanggal, catatan, subtitle |

### B. Tipografi & Spacing
* **Font Family:** Default Material (`Roboto`) atau `Poppins` (opsional via Google Fonts/assets).
* **Heading 1 (Saldo Utama):** `24px`, Bold.
* **Heading 2 (Judul Section/AppBar):** `18px`, SemiBold.
* **Body (Judul Transaksi):** `14px`, Medium.
* **Caption (Tanggal/Kategori):** `12px`, Regular.
* **Padding Layar Standar:** `EdgeInsets.all(16.0)`.
* **Border Radius Kartu & Tombol:** `BorderRadius.circular(12.0)`.

### C. Aturan Responsivitas (Anti-Overflow)
1. Setiap halaman wajib dibungkus `SafeArea`.
2. Halaman dengan form (`Login`, `Register`, `TransactionForm`) wajib menggunakan `SingleChildScrollView`.
3. Teks nominal atau judul di dalam `Row` wajib dibungkus `Expanded` atau `Flexible` dengan `maxLines: 1, overflow: TextOverflow.ellipsis`.

### D. Preferensi Tema & Mata Uang
1. Tema terang wajib mempertahankan palet warna `AppColors` pada Bagian 2A. Tema gelap boleh memakai palet tambahan, tetapi tidak mengubah konstanta tema terang.
2. `SharedPreferences` menyimpan mode tema dan kode mata uang default secara permanen.
3. Mata uang default aplikasi adalah **`IDR`**. Nilai disimpan sebagai kode ISO 4217 (contoh `IDR`, `USD`, `EUR`).

---

## 3. Kontrak Database & Sinkronisasi (Firestore & SQLite)

Untuk memastikan fitur CRUD berjalan konsisten baik secara *online* (Cloud Firestore) maupun *offline* (SQLite cache), seluruh anggota wajib mengikuti aturan penyelarasan database berikut:

### A. Aturan Penyelarasan Tipe Data & ID
1. **Satu Format Map (`toMap` & `fromMap`):** Nama *field* di Cloud Firestore **harus identik 100%** dengan nama kolom di tabel SQLite (menggunakan `snake_case` atau `camelCase` yang sama).
2. **Primary Key / Document ID (`String`):** Dilarang menggunakan *auto-increment integer* di SQLite. Gunakan ID bertipe `String` (misal hasil dari `FirebaseFirestore.instance.collection('...').doc().id` atau `DateTime.now().millisecondsSinceEpoch.toString()`) agar ID di SQLite dan Firestore selalu sama untuk operasi *Update* dan *Delete*.
3. **Format Tanggal (`TEXT` ISO-8601):** Simpan tanggal sebagai `String` ISO-8601 (`date.toIso8601String()`, contoh: `"2026-12-04T01:06:00.000"`) di Firestore maupun SQLite. Hindari tipe `Timestamp` bawaan Firestore agar tidak memicu *error* saat *parsing* ke SQLite.
4. **Nominal Uang (`double` / `REAL`):** Simpan seluruh nilai mata uang sebagai `double` (`REAL` di SQLite).

### B. Skema Koleksi Firestore & Tabel SQLite

| Entitas | Path Cloud Firestore | Nama Tabel SQLite | Daftar Field / Kolom Wajib & Tipe Data |
| :--- | :--- | :--- | :--- |
| **User Profile** | `users/{uid}` | *(Tidak perlu di SQLite, cukup Firestore + SharedPrefs)* | `uid` (`String`), `name` (`String`), `email` (`String`), `created_at` (`String` ISO-8601) |
| **Transaksi** | `users/{uid}/transactions/{id}` | `transactions` | `id` (`TEXT PRIMARY KEY`), `title` (`TEXT`), `amount` (`REAL`), `type` (`TEXT`: `'income'`/`'expense'`), `category` (`TEXT`), `date` (`TEXT` ISO-8601), `note` (`TEXT`) |
| **Anggaran** | `users/{uid}/budgets/{id}` | `budgets` | `id` (`TEXT PRIMARY KEY`, format: `"{category}_{month}_{year}"`), `category` (`TEXT`), `limit_amount` (`REAL`), `month` (`INTEGER`), `year` (`INTEGER`) |

### C. Alur Sinkronisasi (Offline-First / Hybrid Cache)
* **Saat Aplikasi Dibuka (`fetchData`):** Muat data dari **SQLite** terlebih dahulu agar UI tampil instan tanpa *loading* lama, lalu tarik data terbaru dari **Firestore** di latar belakang, perbarui SQLite, dan panggil `notifyListeners()`.
* **Saat Tambah / Ubah / Hapus (`add`, `update`, `delete`):** Jalankan penyimpanan ke **SQLite** dan **Firestore** secara bersamaan menggunakan `id` yang sama.
* **Saat Logout:** Bersihkan tabel `transactions` dan `budgets` di SQLite agar data akun sebelumnya tidak bercampur jika user berganti akun di perangkat yang sama.
* **Urutan Logout:** Panggil `LocalDbService.clearAllData()` untuk menghapus kedua tabel sebelum mengakhiri sesi Firebase. Jika pembersihan cache gagal, jangan lanjutkan logout; tampilkan pesan kegagalan agar akun berikutnya tidak membaca cache lama.

---

## 4. Kontrak Data (Shared Models)

Sebelum mulai *ngoding* UI masing-masing, seluruh model di `lib/models/` harus dibuat dan disepakati terlebih dahulu sesuai skema database di Bagian 3.

### 1. `TransactionModel` (`lib/models/transaction_model.dart`)
```dart
class TransactionModel {
  final String id;          // Document ID Firestore & Primary Key SQLite
  final String title;       // Contoh: "Makan Siang Warteg"
  final double amount;      // Nominal (positif)
  final String type;        // 'income' atau 'expense'
  final String category;    // 'Makan', 'Kos', 'Transportasi', 'Uang Saku', 'Kuliah', 'Hiburan', 'Lainnya'
  final DateTime date;      // Disimpan sebagai String ISO-8601 di DB
  final String? note;       // Catatan opsional
}
```
*Wajib memiliki:* `fromMap(Map<String, dynamic>)`, `toMap()`, `fromJson()`, dan `toJson()`.

### 2. `BudgetModel` (`lib/models/budget_model.dart`)
```dart
class BudgetModel {
  final String id;          // Format: "${category}_${month}_${year}"
  final String category;    // Kategori pengeluaran
  final double limitAmount; // Key di DB: 'limit_amount'
  final int month;          // 1 - 12
  final int year;           // Contoh: 2026
}
```

### 3. `CurrencyRateModel` (`lib/models/currency_rate_model.dart`)
```dart
class CurrencyRateModel {
  final String baseCode;              // 'IDR'
  final String lastUpdate;            // Tanggal pembaruan API
  final Map<String, double> rates;    // {'USD': 0.000063, 'EUR': ..., 'JPY': ...}
}
```

---

## 5. Kontrak Navigasi (Route Contracts)

Semua perpindahan halaman **wajib** menggunakan **Named Routes** yang didaftarkan di `lib/config/app_routes.dart` dan dipanggil melalui `main.dart`.

| Nama Route (`AppRoutes`) | Halaman Tujuan | Parameter Masuk (`arguments`) | Nilai Kembali (`Navigator.pop`) | Keterangan |
| :--- | :--- | :--- | :--- | :--- |
| `/login` | `LoginPage` | `null` | `null` | Halaman awal jika belum login |
| `/register` | `RegisterPage` | `null` | `bool?` (`true` jika berhasil daftar) | Kembali ke login atau langsung ke home |
| `/home` | `HomePage` | `null` | `null` | Dashboard utama + Drawer navigasi |
| `/transaction-form` | `TransactionFormPage` | `TransactionModel?` (`null` = Mode Tambah, `ada data` = Mode Edit) | `String?` (Pesan sukses, misal: `"Transaksi disimpan"`) | Menampilkan SnackBar di `HomePage` berdasarkan nilai kembali |
| `/budget` | `BudgetPage` | `Map<String, int>?` (`{'month': 12, 'year': 2026}`) | `null` | Mengatur batas anggaran bulan aktif |
| `/currency` | `CurrencyPage` | `null` | `null` | Integrasi REST API Kurs Mata Uang |
| `/settings` | `SettingsPage` | `null` | `null` | Profil Firestore, Dark Mode (`SharedPreferences`), Logout |

### Aturan Startup & Sesi
* Setelah Firebase diinisialisasi, gunakan status sesi Firebase saat ini untuk menentukan halaman awal: `/login` bila belum ada pengguna, atau `/home` bila sesi masih aktif.
* Registrasi menyimpan profil di `users/{uid}` dengan field `uid`, `name`, `email`, dan `created_at` (string ISO-8601). Halaman Register mengembalikan `true` saat berhasil; pengguna kembali ke Login untuk masuk.
* Semua route pada tabel di atas harus tetap terdaftar. Route halaman yang belum siap dapat dihubungkan saat integrasi fitur, tanpa mengubah nama route atau kontrak argumennya.

### Contoh Implementasi Kontrak Pemanggilan (Home -> Form)
```dart
// Mengirim data (Mode Edit) & menerima kembalian data
final result = await Navigator.pushNamed(
  context,
  AppRoutes.transactionForm,
  arguments: transactionItem, // kirim null jika Mode Tambah
);

if (result != null && result is String && context.mounted) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result)));
}
```

---

## 6. Pembagian Tugas Modular (3 Anggota Kelompok)

Pembagian ini dirancang agar setiap anggota memiliki **folder/file kerja yang terpisah** sehingga meminimalisir konflik saat *merge* di Git.

### Putra : Core, Autentikasi, Profil & Pengaturan
**Fokus Modul:** Job 1, Job 4, Job 8 (Setup Route), Job 10 (`SharedPreferences`), Job 12 (Firebase Auth & Profil).
* **Tanggung Jawab File:**
  * `lib/main.dart` (Setup `MultiProvider`, `MaterialApp`, tema)
  * `lib/config/app_theme.dart` & `lib/config/app_routes.dart`
  * `lib/services/auth_service.dart` (Firebase Auth + simpan profil ke Firestore `users/{uid}`)
  * `lib/services/prefs_service.dart` (`SharedPreferences` untuk tema & mata uang default)
  * `lib/providers/auth_provider.dart` & `lib/providers/theme_provider.dart`
  * `lib/screens/login_page.dart`
  * `lib/screens/register_page.dart`
  * `lib/screens/settings_page.dart`
* **Deliverable:** User bisa daftar, login, logout (beserta pembersihan cache SQLite), ubah tema (tersimpan permanen), dan melihat profilnya.

### Helga : Engine Data (CRUD Firestore + SQLite) & Fitur Transaksi/Anggaran
**Fokus Modul:** Job 2, Job 3, Job 9 (`Provider`), Job 10 (`sqflite`), Job 12 (Firestore CRUD).
* **Tanggung Jawab File:**
  * `lib/models/transaction_model.dart` & `lib/models/budget_model.dart`
  * `lib/services/local_db_service.dart` (SQLite: buat tabel `transactions` & `budgets` sesuai skema Bagian 3, CRUD lokal, fungsi `clearAllData()` saat logout)
  * `lib/services/firestore_service.dart` (CRUD ke koleksi `users/{uid}/transactions` & `budgets` sesuai skema Bagian 3)
  * `lib/providers/finance_provider.dart` (Sinkronisasi Firestore + Cache SQLite, hitung total saldo/pemasukan/pengeluaran, filter bulan)
  * `lib/screens/transaction_form_page.dart` (Tambah & Edit Transaksi)
  * `lib/screens/budget_page.dart` (Daftar & form batas anggaran per kategori)
  * `lib/widgets/budget_progress_card.dart` (Custom Widget Reusable #1)
* **Deliverable:** Seluruh operasi CRUD berjalan lancar, skema Firestore dan SQLite selaras 100%, serta data tetap muncul saat offline.

### Kevin : Dashboard UI, Integrasi REST API Kurs & Dokumentasi
**Fokus Modul:** Job 5 (Layout Dasar), Job 6 (Responsif & Custom Widget), Job 8 (Drawer), Layanan Cloud & REST API.
* **Tanggung Jawab File:**
  * `lib/config/api_config.dart` (Endpoint HTTPS API Kurs, misal Frankfurter API / ExchangeRate-API)
  * `lib/models/currency_rate_model.dart`
  * `lib/services/currency_service.dart` (`http.get`, `try-catch`, `.timeout(Duration(seconds: 10))`)
  * `lib/utils/currency_formatter.dart` (Fungsi bantu format Rp & tanggal)
  * `lib/screens/home_page.dart` (Dashboard ringkasan saldo, filter bulan, `ListView.builder` transaksi, `Drawer`)
  * `lib/screens/currency_page.dart` (`FutureBuilder` dengan state loading, error + tombol retry, dan kalkulator konversi)
  * `lib/widgets/summary_card.dart` (Custom Widget Reusable #2 - menggunakan `Stack`/`Expanded`/`MediaQuery`)
  * `lib/widgets/transaction_tile.dart` (Custom Widget Reusable #3)
* **Deliverable:** Halaman utama responsif tanpa overflow, integrasi API kurs berjalan aman, serta penyusunan `README.md` & struktur PPT.

---

## 7. Urutan Eksekusi Tim (Workflow)
1. **Fase 1 (Setup Bersama - Hari 1):** Putra membuat kerangka proyek Flutter, setup Firebase (`google-services.json` & `firebase_options.dart`), `app_theme.dart`, dan `app_routes.dart`. Helga membuat seluruh file di `lib/models/` sesuai skema Bagian 3 & 4. Keduanya di-*push* ke branch `main`.
2. **Fase 2 (Pengembangan Paralel - Hari 2–4):** Putra, Helga, dan Kevin bekerja di branch fitur masing-masing (`feat/auth-settings`, `feat/database-crud`, `feat/dashboard-api`) dengan mengacu pada kontrak di PRD ini.
3. **Fase 3 (Integrasi & Uji Coba - Hari 5):** Gabungkan semua branch ke `main`, uji alur end-to-end (Register -> Tambah Transaksi -> Cek Offline SQLite -> Atur Anggaran -> Cek Kurs API -> Logout), buat akun uji, dan jalankan `flutter clean` sebelum pengumpulan ZIP.
