import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart' as sqflite;

import '../model/paket.dart';

const String namaTabelPaket = 'paket';

/// Menyimpan serta mengambil paket dari database SQLite lokal.
///
/// Gunakan [instance] pada halaman aplikasi. Konstruktor menerima factory dan
/// path khusus agar operasi yang sama dapat diuji dengan SQLite in-memory.
class PaketRepository {
  PaketRepository({
    sqflite.DatabaseFactory? databaseFactory,
    String? databasePath,
  }) : _databaseFactory = databaseFactory ?? sqflite.databaseFactory,
       _databasePath = databasePath;

  static final PaketRepository instance = PaketRepository();

  final sqflite.DatabaseFactory _databaseFactory;
  final String? _databasePath;
  Future<sqflite.Database>? _databaseFuture;

  Future<sqflite.Database> get _database async {
    final databaseFuture = _databaseFuture;
    if (databaseFuture != null) {
      return databaseFuture;
    }

    final opening = _bukaDatabase();
    _databaseFuture = opening;
    try {
      return await opening;
    } catch (_) {
      if (identical(_databaseFuture, opening)) {
        _databaseFuture = null;
      }
      rethrow;
    }
  }

  /// Membuka database dan membuat tabel pada pemakaian pertama.
  Future<void> inisialisasiDatabase() async {
    await _database;
  }

  Future<sqflite.Database> _bukaDatabase() async {
    final databasePath =
        _databasePath ??
        p.join(await _databaseFactory.getDatabasesPath(), 'manajemen_paket.db');

    return _databaseFactory.openDatabase(
      databasePath,
      options: sqflite.OpenDatabaseOptions(
        version: 1,
        onCreate: (database, version) async {
          await database.execute('''
            CREATE TABLE $namaTabelPaket (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              nomor_resi TEXT NOT NULL COLLATE NOCASE UNIQUE
                CHECK (length(trim(nomor_resi)) > 0),
              nama_penerima TEXT NOT NULL,
              kontak_penerima TEXT NOT NULL,
              ekspedisi TEXT NOT NULL,
              kode_rak TEXT NOT NULL,
              status TEXT NOT NULL DEFAULT '$statusMenungguDiambil'
                CHECK (status IN ('$statusMenungguDiambil', '$statusSudahDiambil')),
              waktu_masuk INTEGER NOT NULL,
              waktu_ambil INTEGER,
              petugas_serah TEXT,
              CHECK (
                (status = '$statusMenungguDiambil'
                  AND waktu_ambil IS NULL AND petugas_serah IS NULL)
                OR
                (status = '$statusSudahDiambil'
                  AND waktu_ambil IS NOT NULL AND petugas_serah IS NOT NULL
                  AND length(trim(petugas_serah)) > 0)
              )
            )
          ''');
        },
      ),
    );
  }

  /// Menambah paket dan mengembalikan ID yang dibuat SQLite.
  Future<int> tambahPaket(Paket paket) async {
    if (paket.id != null) {
      throw ArgumentError('Paket baru tidak boleh memiliki ID.');
    }
    final paketValid = _validasiDanNormalisasi(paket);
    final database = await _database;

    try {
      return await database.insert(namaTabelPaket, _kolomTanpaId(paketValid));
    } on sqflite.DatabaseException catch (error) {
      if (_adalahResiDuplikat(error)) {
        throw const PaketDuplikatException();
      }
      rethrow;
    }
  }

  /// Mengambil semua paket, dimulai dari waktu kedatangan terbaru.
  Future<List<Paket>> ambilSemuaPaket() async {
    final rows = await (await _database).query(
      namaTabelPaket,
      orderBy: 'waktu_masuk DESC, id DESC',
    );
    return rows.map(Paket.fromMap).toList(growable: false);
  }

  /// Mengambil satu paket. Mengembalikan null jika ID tidak ditemukan.
  Future<Paket?> ambilPaketById(int id) async {
    final rows = await (await _database).query(
      namaTabelPaket,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : Paket.fromMap(rows.first);
  }

  /// Memperbarui data paket dan mengembalikan jumlah baris yang berubah.
  Future<int> perbaruiPaket(Paket paket) async {
    final id = paket.id;
    if (id == null) {
      throw ArgumentError('Paket yang diperbarui harus memiliki ID.');
    }
    final paketValid = _validasiDanNormalisasi(paket);
    final database = await _database;

    try {
      return await database.update(
        namaTabelPaket,
        _kolomTanpaId(paketValid),
        where: 'id = ?',
        whereArgs: [id],
      );
    } on sqflite.DatabaseException catch (error) {
      if (_adalahResiDuplikat(error)) {
        throw const PaketDuplikatException();
      }
      rethrow;
    }
  }

  /// Mengubah status paket.
  ///
  /// Saat status berubah menjadi [statusSudahDiambil], waktu otomatis diisi
  /// jika tidak diberikan dan nama petugas wajib disertakan. Saat status
  /// dikembalikan ke [statusMenungguDiambil], data serah terima dihapus.
  Future<int> perbaruiStatusPaket(
    int id,
    String status, {
    DateTime? waktuAmbil,
    String? petugasSerah,
  }) async {
    if (id <= 0) {
      throw ArgumentError.value(id, 'id', 'ID paket harus lebih dari nol.');
    }

    final Map<String, Object?> perubahan;
    if (status == statusMenungguDiambil) {
      perubahan = {
        'status': statusMenungguDiambil,
        'waktu_ambil': null,
        'petugas_serah': null,
      };
    } else if (status == statusSudahDiambil) {
      final petugas = petugasSerah?.trim() ?? '';
      if (petugas.isEmpty) {
        throw const PaketValidasiException(
          'Nama petugas serah terima wajib diisi.',
        );
      }
      perubahan = {
        'status': statusSudahDiambil,
        'waktu_ambil': (waktuAmbil ?? DateTime.now()).millisecondsSinceEpoch,
        'petugas_serah': petugas,
      };
    } else {
      throw const PaketValidasiException('Status paket tidak dikenal.');
    }

    return (await _database).update(
      namaTabelPaket,
      perubahan,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Menghapus paket berdasarkan ID dan mengembalikan jumlah baris yang dihapus.
  Future<int> hapusPaket(int id) async {
    return (await _database).delete(
      namaTabelPaket,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Memeriksa resi, dengan opsi mengecualikan ID saat paket sedang diedit.
  Future<bool> cekNomorResiDuplikat(String nomorResi, {int? kecualiId}) async {
    final resi = nomorResi.trim();
    if (resi.isEmpty) {
      throw const PaketValidasiException('Nomor resi wajib diisi.');
    }

    final rows = await (await _database).query(
      namaTabelPaket,
      columns: ['id'],
      where: kecualiId == null
          ? 'nomor_resi = ?'
          : 'nomor_resi = ? AND id != ?',
      whereArgs: kecualiId == null ? [resi] : [resi, kecualiId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  /// Menutup koneksi, berguna saat pengujian atau pengelolaan siklus hidup.
  Future<void> tutup() async {
    final databaseFuture = _databaseFuture;
    if (databaseFuture == null) {
      return;
    }
    await (await databaseFuture).close();
    if (identical(_databaseFuture, databaseFuture)) {
      _databaseFuture = null;
    }
  }

  Paket _validasiDanNormalisasi(Paket paket) {
    final resi = paket.nomorResi.trim();
    final nama = paket.namaPenerima.trim();
    final kontak = paket.kontakPenerima.trim();
    final ekspedisi = paket.ekspedisi.trim();
    final rak = paket.kodeRak.trim();

    if (resi.isEmpty) {
      throw const PaketValidasiException('Nomor resi wajib diisi.');
    }
    if (nama.isEmpty) {
      throw const PaketValidasiException('Nama penerima wajib diisi.');
    }
    if (kontak.isEmpty) {
      throw const PaketValidasiException('Kontak penerima wajib diisi.');
    }
    if (ekspedisi.isEmpty) {
      throw const PaketValidasiException('Ekspedisi wajib diisi.');
    }
    if (rak.isEmpty) {
      throw const PaketValidasiException('Kode rak wajib diisi.');
    }

    var valid = paket.copyWith(
      nomorResi: resi,
      namaPenerima: nama,
      kontakPenerima: kontak,
      ekspedisi: ekspedisi,
      kodeRak: rak,
    );

    if (valid.status == statusMenungguDiambil) {
      return valid.copyWith(hapusWaktuAmbil: true, hapusPetugasSerah: true);
    }
    if (valid.status != statusSudahDiambil) {
      throw const PaketValidasiException('Status paket tidak dikenal.');
    }
    final petugas = valid.petugasSerah?.trim() ?? '';
    if (valid.waktuAmbil == null || petugas.isEmpty) {
      throw const PaketValidasiException(
        'Waktu dan petugas serah terima wajib diisi untuk paket yang sudah diambil.',
      );
    }

    valid = valid.copyWith(petugasSerah: petugas);
    return valid;
  }

  Map<String, Object?> _kolomTanpaId(Paket paket) {
    final map = paket.toMap()..remove('id');
    return map;
  }

  bool _adalahResiDuplikat(sqflite.DatabaseException error) {
    final pesan = error.toString().toLowerCase();
    return pesan.contains(
      'unique constraint failed: $namaTabelPaket.nomor_resi',
    );
  }
}

class PaketDuplikatException implements Exception {
  const PaketDuplikatException();

  @override
  String toString() => 'Nomor resi sudah terdaftar.';
}

class PaketValidasiException implements Exception {
  const PaketValidasiException(this.pesan);

  final String pesan;

  @override
  String toString() => pesan;
}
