import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:manajemen_paket/data/paket_repository.dart';
import 'package:manajemen_paket/model/paket.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Directory direktoriTes;
  late String databasePath;
  late PaketRepository repository;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    direktoriTes = await Directory.systemTemp.createTemp('paket-repository-');
    databasePath = p.join(direktoriTes.path, 'paket.db');
    repository = PaketRepository(
      databaseFactory: databaseFactoryFfi,
      databasePath: databasePath,
    );
    await repository.inisialisasiDatabase();
  });

  tearDown(() async {
    await repository.tutup();
    await direktoriTes.delete(recursive: true);
  });

  test('CRUD dan data tetap ada setelah koneksi dibuka kembali', () async {
    final waktuMasuk = DateTime.fromMillisecondsSinceEpoch(1730000000123);
    final id = await repository.tambahPaket(_paket(waktuMasuk: waktuMasuk));

    final tersimpan = await repository.ambilPaketById(id);
    expect(tersimpan, isNotNull);
    expect(tersimpan!.id, id);
    expect(tersimpan.waktuMasuk, waktuMasuk);
    expect(await repository.ambilSemuaPaket(), hasLength(1));

    final hasilEdit = await repository.perbaruiPaket(
      tersimpan.copyWith(namaPenerima: 'Nama Baru', kodeRak: 'Rak B'),
    );
    expect(hasilEdit, 1);

    await repository.tutup();
    repository = PaketRepository(
      databaseFactory: databaseFactoryFfi,
      databasePath: databasePath,
    );
    final setelahDibukaKembali = await repository.ambilPaketById(id);
    expect(setelahDibukaKembali?.namaPenerima, 'Nama Baru');
    expect(setelahDibukaKembali?.kodeRak, 'Rak B');

    expect(await repository.hapusPaket(id), 1);
    expect(await repository.ambilPaketById(id), isNull);
  });

  test(
    'penyimpanan lokal mendukung CRUD dan bertahan setelah repository baru',
    () async {
      SharedPreferences.setMockInitialValues({});
      var repositoryLokal = PaketRepository(gunakanPenyimpananLokal: true);
      final id = await repositoryLokal.tambahPaket(_paket());

      expect(await repositoryLokal.ambilPaketById(id), isNotNull);
      expect(await repositoryLokal.ambilSemuaPaket(), hasLength(1));
      await expectLater(
        repositoryLokal.tambahPaket(_paket(nomorResi: ' resi-001 ')),
        throwsA(isA<PaketDuplikatException>()),
      );

      repositoryLokal = PaketRepository(gunakanPenyimpananLokal: true);
      expect((await repositoryLokal.ambilPaketById(id))?.nomorResi, 'RESI-001');
      expect(await repositoryLokal.hapusPaket(id), 1);
      expect(await repositoryLokal.ambilPaketById(id), isNull);
    },
  );

  test('data contoh diisi sekali saat database kosong', () async {
    SharedPreferences.setMockInitialValues({});

    await repository.isiDataContohJikaKosong();
    await repository.isiDataContohJikaKosong();
    final paket = await repository.ambilSemuaPaket();

    expect(paket, hasLength(3));
    expect(
      paket.map((item) => item.status).toSet(),
      containsAll({statusMenungguDiambil, statusSudahDiambil}),
    );
    expect(paket.map((item) => item.kodeRak).toSet(), hasLength(3));
    expect(
      paket.map((item) => item.waktuMasuk),
      orderedEquals(
        paket.map((item) => item.waktuMasuk).toList()
          ..sort((a, b) => b.compareTo(a)),
      ),
    );
  });

  test('resi unik tanpa membedakan kapitalisasi, termasuk saat edit', () async {
    final id = await repository.tambahPaket(_paket(nomorResi: ' RESI-ABC '));

    expect(await repository.cekNomorResiDuplikat('resi-abc'), isTrue);
    expect(
      await repository.cekNomorResiDuplikat(' RESI-ABC ', kecualiId: id),
      isFalse,
    );
    await expectLater(
      repository.tambahPaket(_paket(nomorResi: 'resi-abc')),
      throwsA(isA<PaketDuplikatException>()),
    );

    final paket = (await repository.ambilPaketById(id))!;
    await expectLater(
      repository.perbaruiPaket(paket.copyWith(nomorResi: ' resi-abc ')),
      throwsA(isA<PaketDuplikatException>()),
    );
    expect(
      await repository.perbaruiPaket(paket.copyWith(nomorResi: 'resi-abc')),
      1,
    );
  });

  test(
    'serah terima mengisi waktu dan petugas serta dapat dibatalkan',
    () async {
      final id = await repository.tambahPaket(_paket());
      await expectLater(
        repository.perbaruiStatusPaket(id, statusSudahDiambil),
        throwsA(isA<PaketValidasiException>()),
      );

      final waktuAmbil = DateTime.fromMillisecondsSinceEpoch(1730003600123);
      expect(
        await repository.perbaruiStatusPaket(
          id,
          statusSudahDiambil,
          waktuAmbil: waktuAmbil,
          petugasSerah: ' Petugas ',
        ),
        1,
      );
      var paket = (await repository.ambilPaketById(id))!;
      expect(paket.status, statusSudahDiambil);
      expect(paket.waktuAmbil, waktuAmbil);
      expect(paket.petugasSerah, 'Petugas');

      await repository.perbaruiStatusPaket(id, statusMenungguDiambil);
      paket = (await repository.ambilPaketById(id))!;
      expect(paket.status, statusMenungguDiambil);
      expect(paket.waktuAmbil, isNull);
      expect(paket.petugasSerah, isNull);
    },
  );
}

Paket _paket({String nomorResi = 'RESI-001', DateTime? waktuMasuk}) {
  return Paket(
    nomorResi: nomorResi,
    namaPenerima: 'Nama Penerima',
    kontakPenerima: '08123456789',
    ekspedisi: 'JNE',
    kodeRak: 'Rak A',
    waktuMasuk:
        waktuMasuk ?? DateTime.fromMillisecondsSinceEpoch(1730000000123),
  );
}
