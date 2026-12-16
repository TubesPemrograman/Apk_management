import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart' as sqflite;

import '../model/paket.dart';

const String namaTabelPaket = 'paket';
const String _kunciPaketLokal = 'manajemen_paket.paket.v1';
const String _kunciDataContohDitambahkan =
    'manajemen_paket.data_contoh_ditambahkan.v1';

/// Menyimpan serta mengambil paket dari database SQLite lokal.
///
/// Gunakan [instance] pada halaman aplikasi. Konstruktor menerima factory dan
/// path khusus agar operasi yang sama dapat diuji dengan SQLite in-memory.
class PaketRepository {
  PaketRepository({
    sqflite.DatabaseFactory? databaseFactory,
    String? databasePath,
    bool? gunakanPenyimpananLokal,
  }) : _databaseFactory =
           databaseFactory ??
           ((gunakanPenyimpananLokal ?? kIsWeb)
               ? null
               : sqflite.databaseFactory),
       // Keep the public named argument stable for existing callers.
       // ignore: prefer_initializing_formals
       _databasePath = databasePath,
       _gunakanPenyimpananLokal = gunakanPenyimpananLokal ?? kIsWeb;

  static final PaketRepository instance = PaketRepository();

  final sqflite.DatabaseFactory? _databaseFactory;
  final String? _databasePath;
  final bool _gunakanPenyimpananLokal;
  Future<sqflite.Database>? _databaseFuture;
  Future<SharedPreferences>? _preferencesFuture;

  Future<SharedPreferences> get _preferences =>
      _preferencesFuture ??= SharedPreferences.getInstance();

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
    if (_gunakanPenyimpananLokal) {
      await _preferences;
    } else {
      await _database;
    }
  }

  /// Mengisi data contoh sekali saja jika penyimpanan paket masih kosong.
  Future<void> isiDataContohJikaKosong() async {
    final preferences = await _preferences;
    if (preferences.getBool(_kunciDataContohDitambahkan) ?? false) {
      return;
    }

    if ((await ambilSemuaPaket()).isEmpty) {
      final sekarang = DateTime.now();
      final contoh = [
        Paket(
          nomorResi: 'DEMO-001',
          namaPenerima: 'Alya Putri',
          kontakPenerima: '081234567801',
          ekspedisi: 'JNE',
          kodeRak: 'Rak A',
          waktuMasuk: sekarang.subtract(const Duration(minutes: 5)),
        ),
        Paket(
          nomorResi: 'DEMO-002',
          namaPenerima: 'Bima Saputra',
          kontakPenerima: '081234567802',
          ekspedisi: 'SiCepat',
          kodeRak: 'Rak B',
          waktuMasuk: sekarang.subtract(const Duration(minutes: 10)),
        ),
        Paket(
          nomorResi: 'DEMO-003',
          namaPenerima: 'Citra Lestari',
          kontakPenerima: '081234567803',
          ekspedisi: 'J&T',
          kodeRak: 'Rak C',
          status: statusSudahDiambil,
          waktuMasuk: sekarang.subtract(const Duration(minutes: 20)),
          waktuAmbil: sekarang.subtract(const Duration(minutes: 2)),
          petugasSerah: 'Petugas Demo',
        ),
      ];
      for (final paket in contoh) {
        await tambahPaket(paket);
      }
    }

    final berhasil = await preferences.setBool(
      _kunciDataContohDitambahkan,
      true,
    );
    if (!berhasil) {
      throw StateError('Penanda data contoh gagal disimpan.');
    }
  }

  Future<sqflite.Database> _bukaDatabase() async {
    final databaseFactory = _databaseFactory;
    if (databaseFactory == null) {
      throw StateError('Factory SQLite tidak tersedia untuk repository ini.');
    }
    final databasePath =
        _databasePath ??
        p.join(await databaseFactory.getDatabasesPath(), 'manajemen_paket.db');

    return databaseFactory.openDatabase(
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
    if (_gunakanPenyimpananLokal) {
      final paketTersimpan = await _ambilPaketLokal();
      if (_adaResiDuplikat(paketTersimpan, paketValid.nomorResi)) {
        throw const PaketDuplikatException();
      }

      final id =
          paketTersimpan.fold<int>(
            0,
            (terbesar, item) =>
                item.id != null && item.id! > terbesar ? item.id! : terbesar,
          ) +
          1;
      await _simpanPaketLokal([...paketTersimpan, paketValid.copyWith(id: id)]);
      return id;
    }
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
    if (_gunakanPenyimpananLokal) {
      final paket = await _ambilPaketLokal();
      paket.sort((a, b) {
        final urutanWaktu = b.waktuMasuk.compareTo(a.waktuMasuk);
        if (urutanWaktu != 0) {
          return urutanWaktu;
        }
        return (b.id ?? 0).compareTo(a.id ?? 0);
      });
      return List<Paket>.unmodifiable(paket);
    }

    final rows = await (await _database).query(
      namaTabelPaket,
      orderBy: 'waktu_masuk DESC, id DESC',
    );
    return rows.map(Paket.fromMap).toList(growable: false);
  }

  /// Mengambil satu paket. Mengembalikan null jika ID tidak ditemukan.
  Future<Paket?> ambilPaketById(int id) async {
    if (_gunakanPenyimpananLokal) {
      for (final paket in await _ambilPaketLokal()) {
        if (paket.id == id) {
          return paket;
        }
      }
      return null;
    }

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
    if (_gunakanPenyimpananLokal) {
      final semuaPaket = await _ambilPaketLokal();
      if (_adaResiDuplikat(semuaPaket, paketValid.nomorResi, kecualiId: id)) {
        throw const PaketDuplikatException();
      }

      final index = semuaPaket.indexWhere((item) => item.id == id);
      if (index == -1) {
        return 0;
      }
      semuaPaket[index] = paketValid;
      await _simpanPaketLokal(semuaPaket);
      return 1;
    }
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
    final waktuSerah = status == statusSudahDiambil
        ? waktuAmbil ?? DateTime.now()
        : null;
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
        'waktu_ambil': waktuSerah!.millisecondsSinceEpoch,
        'petugas_serah': petugas,
      };
    } else {
      throw const PaketValidasiException('Status paket tidak dikenal.');
    }

    if (_gunakanPenyimpananLokal) {
      final semuaPaket = await _ambilPaketLokal();
      final index = semuaPaket.indexWhere((paket) => paket.id == id);
      if (index == -1) {
        return 0;
      }
      semuaPaket[index] = status == statusMenungguDiambil
          ? semuaPaket[index].copyWith(
              status: statusMenungguDiambil,
              hapusWaktuAmbil: true,
              hapusPetugasSerah: true,
            )
          : semuaPaket[index].copyWith(
              status: statusSudahDiambil,
              waktuAmbil: waktuSerah,
              petugasSerah: perubahan['petugas_serah'] as String,
            );
      await _simpanPaketLokal(semuaPaket);
      return 1;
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
    if (_gunakanPenyimpananLokal) {
      final semuaPaket = await _ambilPaketLokal();
      final jumlahSebelum = semuaPaket.length;
      semuaPaket.removeWhere((paket) => paket.id == id);
      final jumlahDihapus = jumlahSebelum - semuaPaket.length;
      if (jumlahDihapus > 0) {
        await _simpanPaketLokal(semuaPaket);
      }
      return jumlahDihapus;
    }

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

    if (_gunakanPenyimpananLokal) {
      return _adaResiDuplikat(
        await _ambilPaketLokal(),
        resi,
        kecualiId: kecualiId,
      );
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
    if (_gunakanPenyimpananLokal) {
      return;
    }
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

  Future<List<Paket>> _ambilPaketLokal() async {
    final encoded = (await _preferences).getString(_kunciPaketLokal);
    if (encoded == null) {
      return [];
    }

    final decoded = jsonDecode(encoded);
    if (decoded is! List) {
      throw const FormatException('Data paket lokal tidak valid.');
    }
    return decoded.map((row) {
      if (row is! Map) {
        throw const FormatException('Baris paket lokal tidak valid.');
      }
      return Paket.fromMap(Map<String, Object?>.from(row));
    }).toList();
  }

  Future<void> _simpanPaketLokal(List<Paket> paket) async {
    final berhasil = await (await _preferences).setString(
      _kunciPaketLokal,
      jsonEncode(paket.map((item) => item.toMap()).toList()),
    );
    if (!berhasil) {
      throw StateError('Data paket gagal disimpan ke penyimpanan lokal.');
    }
  }

  bool _adaResiDuplikat(List<Paket> paket, String nomorResi, {int? kecualiId}) {
    final resiNormal = nomorResi.trim().toLowerCase();
    return paket.any(
      (item) =>
          item.id != kecualiId &&
          item.nomorResi.trim().toLowerCase() == resiNormal,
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
