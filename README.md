<p align="center">
  <img src="assets/images/logo.png" alt="UwitKu Logo" width="120" />
</p>

<h1 align="center">UwitKu</h1>

Aplikasi pencatatan keuangan pribadi local-first untuk Android dan Web. UwitKu mendukung mata uang IDR dan JPY, tema terang dan gelap, serta penyimpanan lokal tanpa ketergantungan server.

Versi saat ini: `1.1.1+3`.

## Fitur utama

- **Beranda (Overview):** Ringkasan saldo aktif, batas aman belanja harian, pencatatan cepat satu klik, pengaturan siklus gajian (tanggal gajian atau rentang tanggal khusus) dengan opsi carry-over, dan deteksi lonjakan pengeluaran dibanding rata-rata 3 bulan.
- **Riwayat Transaksi:** Pengelompokan transaksi harian, filter berdasarkan tipe dan kategori, pencarian berdasarkan kategori, catatan, atau nominal, serta impor dan ekspor CSV UTF-8 siap buka di Excel.
- **Budget:** Anggaran bulanan atau periode khusus per kategori, sub-kategori, rollover, dan log audit perubahan anggaran.
- **Goals dan Tabungan:** Target tabungan dengan catatan setoran atau penarikan, setoran otomatis terjadwal, serta kalkulator simulasi pencapaian target.
- **Transaksi Rutin:** Pengelolaan tagihan rutin, langganan, dan cicilan bertenor lengkap dengan kalender jatuh tempo dan pencatatan satu klik.
- **Laporan:** Grafik arus kas dan saldo (mingguan, 6 bulan, 12 bulan, multi-tahun), perbandingan periode, heatmap transaksi 90 hari, ringkasan tahunan, serta ekspor CSV/cetak.
- **Keamanan dan Multi-Akun:** Beberapa akun terpisah dengan mata uang masing-masing, kunci PIN, log aktivitas, backup JSON, serta backup dan restore terenkripsi passphrase.

## Arsitektur dan penyimpanan

UwitKu menggunakan arsitektur berlapis dengan `AppController` (`ChangeNotifier`) di atas abstraksi `FinanceStorage`:

- **Android (`lib/data/storage_io.dart`):** Menggunakan SQLite (`sqflite`) dengan mode `WAL` dan foreign keys aktif di penyimpanan internal aplikasi (`uwitku.db` untuk data global/akun utama dan `accounts/<id>.db` untuk akun tambahan). Data tetap tersimpan permanen saat aplikasi ditutup atau perangkat di-restart, dan hanya terhapus jika data aplikasi dibersihkan atau aplikasi di-uninstall.
- **Web (`lib/data/storage_web.dart`):** Menggunakan `SharedPreferences` (`localStorage` browser).

Struktur direktori utama:

- `lib/models/`: Model data domain (`AccountModel`, `TransactionModel`, `CategoryModel`, `GoalModel`, `RecurringModel`, `InsightsModel`).
- `lib/data/`: Antarmuka `FinanceStorage` dan implementasi SQLite serta Web.
- `lib/state/`: `AppController` untuk state aplikasi, siklus gajian, CSV, enkripsi backup, dan insight.
- `lib/screens/`: Enam layar utama (`OverviewScreen`, `TransactionsScreen`, `BudgetsScreen`, `GoalsScreen`, `RecurringScreen`, `ReportsScreen`) dan `HomeShell`.
- `lib/widgets/`: Komponen UI bersama (`QuickAddBar`, `AddTransactionSheet`, `AccountSheet`, `CalculatorDialog`, `SecurityDialog`, `SakuraPetals`, `WagaraWidgets`).
- `lib/theme/` & `lib/utils/`: Tema aplikasi (`UwitKuColors`), formatter angka/tanggal, dan utilitas transfer file per platform.

## Pengembangan dan build

Persyaratan: Flutter SDK (Dart `^3.12.2`), dan Android SDK + JDK 17 untuk build Android.

```bash
flutter pub get
flutter analyze
flutter test
```

Build Web:

```bash
flutter build web
```

Build Android APK rilis terpisah per arsitektur (`arm64-v8a`, `armeabi-v7a`, `x86_64`):

```bash
flutter build apk --split-per-abi
```

Output APK berada di `build/app/outputs/flutter-apk/`.
