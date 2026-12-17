# Warungku — Aplikasi Mobile

Aplikasi kasir dan manajemen warung berbasis Flutter. Aplikasi Android terhubung ke REST API Warungku.

- **Repository:** <https://github.com/yovie21/frontend>
- **API production:** <https://warungku-brown.vercel.app/api>
- **Backend:** <https://github.com/yovie21/warungku> (`master`)

## Fitur

- Login dengan peran admin, kasir, dan gudang.
- Dashboard omzet, transaksi, status stok, serta utang pemasok.
- Kelola produk, kategori, satuan, barcode, dan stok.
- Kasir, pembayaran, struk, serta riwayat penjualan.
- Pembelian, pemasok, retur, promosi, rekonsiliasi kas, dan laporan.

Fitur yang terlihat dapat berbeda sesuai peran akun.

## Teknologi

- Flutter, Dart
- Provider untuk state management
- HTTP REST API
- Shared Preferences untuk penyimpanan token sesi
- `mobile_scanner`, `pdf`, dan `printing`

## Menjalankan lokal

Persyaratan: Flutter SDK yang mendukung Dart `^3.5.4` dan Android SDK untuk build Android.

```bash
flutter pub get
flutter run
```

Base URL API production diatur pada `lib/core/constants.dart`. Pastikan API dapat diakses sebelum login.

## Build APK

```bash
flutter build apk --release
```

APK tersedia di `build/app/outputs/flutter-apk/app-release.apk`.

## Pemeriksaan

```bash
flutter analyze
flutter test
```

## Struktur utama

```text
lib/
  core/       Konfigurasi, HTTP client, tema, utilitas
  data/       Model, DTO, dan layanan API
  providers/  State management
  ui/         Halaman admin, kasir, gudang, dan autentikasi
assets/       Aset aplikasi
```

Jangan commit token, kata sandi, atau rahasia environment ke repository.
