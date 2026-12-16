# Sistem Manajemen Paket

Aplikasi Flutter untuk mencatat paket masuk dan lokasi rak penyimpanannya.
Bagian ini menyediakan model, SQLite lokal, formulir penerimaan, dan daftar
paket. Pencarian, filter, detail pengambilan, rekap, dan pengaturan tetap dapat
dibangun di atas `PaketRepository`.

## Menjalankan aplikasi

```sh
flutter pub get
flutter run
```

Jalankan pemeriksaan dan pengujian dengan:

```sh
flutter analyze
flutter test
```

SQLite aplikasi menggunakan plugin `sqflite`. Target operasionalnya adalah
Android dan iOS; pengujian repository memakai `sqflite_common_ffi`.
Pada Windows, pengujian FFI mengambil binary SQLite saat pertama kali jika
binary tersebut belum tersedia di cache.

## Struktur kode

```text
lib/
├── data/paket_repository.dart
├── model/paket.dart
├── tampilan/
│   ├── daftar_paket_page.dart
│   └── form_paket_page.dart
├── widget/status_paket_label.dart
└── main.dart
```

### Design Read

Dials: ENERGY 1 / RHYTHM 2 / MOTION 1. Pada daftar, ringkasan jumlah paket
mengantar mata ke data penerima; pada formulir, field dan tombol simpan menjadi
fokus. Biru menandai aksi utama serta kode rak agar lokasi mudah ditemukan.
Ikon paket, grafik, dan pengaturan menjelaskan fungsi kontrol terkait. Judul,
ringkasan, dan baris daftar dipisahkan dengan jarak; radius 8, 12, dan 14
memisahkan status, input, dan ringkasan. Tipografi Material menjaga label
terbaca, tanpa gradien atau bayangan dekoratif. Gerak dibatasi pada navigasi
bawaan Flutter.

## Data dan tabel SQLite

`Paket` berada di `lib/model/paket.dart`. Field Dart dan kolom SQLite:

| Field Dart | Kolom SQLite | Tipe |
| --- | --- | --- |
| `id` | `id` | INTEGER, otomatis |
| `nomorResi` | `nomor_resi` | TEXT, unik tanpa membedakan huruf besar/kecil |
| `namaPenerima` | `nama_penerima` | TEXT |
| `kontakPenerima` | `kontak_penerima` | TEXT |
| `ekspedisi` | `ekspedisi` | TEXT |
| `kodeRak` | `kode_rak` | TEXT |
| `status` | `status` | TEXT, `Menunggu Diambil` atau `Sudah Diambil` |
| `waktuMasuk` | `waktu_masuk` | INTEGER, epoch milidetik |
| `waktuAmbil` | `waktu_ambil` | INTEGER nullable, epoch milidetik |
| `petugasSerah` | `petugas_serah` | TEXT nullable |

Tabel bernama `paket`, berada di database lokal `manajemen_paket.db`. SQLite
menjaga keunikan nomor resi. Repository memangkas spasi nomor resi dan database
membandingkannya tanpa membedakan kapitalisasi. Paket berstatus menunggu tidak
memiliki data serah terima. Paket berstatus sudah diambil harus memiliki waktu
dan nama petugas.

## API integrasi

Halaman aplikasi memakai singleton `PaketRepository.instance`. Konstruktor
repository juga menerima `databaseFactory` dan `databasePath` untuk pengujian.

Method yang tersedia:

- `inisialisasiDatabase()` membuka database dan membuat tabel.
- `tambahPaket(Paket)` menyimpan paket baru dan mengembalikan ID database.
- `ambilSemuaPaket()` mengambil daftar paket terbaru.
- `ambilPaketById(int)` mengambil satu paket atau `null`.
- `perbaruiPaket(Paket)` memperbarui seluruh field paket.
- `perbaruiStatusPaket(int, String, {waktuAmbil, petugasSerah})` mengubah status serta data serah terima.
- `hapusPaket(int)` menghapus paket berdasarkan ID.
- `cekNomorResiDuplikat(String, {kecualiId})` memeriksa resi, termasuk saat edit.
- `tutup()` menutup koneksi database.

Contoh pencatatan paket:

```dart
final repository = PaketRepository.instance;
final id = await repository.tambahPaket(
  Paket(
    nomorResi: 'RESI-001',
    namaPenerima: 'Nama Penerima',
    kontakPenerima: '08123456789',
    ekspedisi: 'JNE',
    kodeRak: 'Rak A',
    waktuMasuk: DateTime.now(),
  ),
);
```

Contoh yang dapat dipakai Anggota 3 untuk mencatat serah terima:

```dart
await repository.perbaruiStatusPaket(
  id,
  statusSudahDiambil,
  waktuAmbil: DateTime.now(),
  petugasSerah: 'Nama Petugas',
);
```

`PaketDuplikatException` menandai resi yang sudah tersimpan dan
`PaketValidasiException` membawa pesan validasi. Filter Anggota 2 dapat
menggunakan hasil `ambilSemuaPaket()` lalu menyaring `status` atau `kodeRak`;
field tersebut tersedia langsung pada model.

## Fitur Anggota 1

- Menambah paket dengan semua field wajib, pilihan ekspedisi, dan pilihan rak.
- Waktu masuk dicatat dari waktu perangkat dan status awal menunggu.
- Resi duplikat diperiksa di formulir serta dijaga oleh constraint unik SQLite.
- Data tersimpan secara lokal dan daftar memuat ulang setelah paket disimpan.
- Ringkasan jumlah total, menunggu, dan sudah diambil.
- Navigasi placeholder untuk rekap harian dan pengaturan.
