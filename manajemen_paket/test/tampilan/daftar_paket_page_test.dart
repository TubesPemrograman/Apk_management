import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manajemen_paket/data/paket_repository.dart';
import 'package:manajemen_paket/model/paket.dart';
import 'package:manajemen_paket/tampilan/daftar_paket_page.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  testWidgets('mengisi contoh awal sekali saat daftar aplikasi kosong', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final repository = _PaketRepositoryDalamMemori([]);

    await tester.pumpWidget(
      MaterialApp(
        home: DaftarPaketPage(repository: repository, isiDataContohAwal: true),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Menampilkan 3 dari 3 paket'), findsOneWidget);
    expect(find.text('Alya Putri'), findsOneWidget);
    expect(
      repository.paket.map((item) => item.nomorResi),
      orderedEquals(['DEMO-001', 'DEMO-002', 'DEMO-003']),
    );
  });

  testWidgets('menampilkan empty state jika belum ada paket', (tester) async {
    final repository = _PaketRepositoryDalamMemori([]);

    await tester.pumpWidget(
      MaterialApp(home: DaftarPaketPage(repository: repository)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Belum ada paket masuk'), findsOneWidget);
    expect(
      find.text('Tambahkan paket untuk mulai mencatat penerimaan.'),
      findsOneWidget,
    );
    expect(find.text('Menampilkan 0 dari 0 paket'), findsOneWidget);
  });

  testWidgets('pencarian dan filter status serta rak dapat digabung', (
    tester,
  ) async {
    final repository = _PaketRepositoryDalamMemori([
      _buatPaket(
        nomorResi: 'RESI-001',
        namaPenerima: 'Budi Hartono',
        kodeRak: 'Rak A',
      ),
      _buatPaket(
        nomorResi: 'RESI-002',
        namaPenerima: 'Budiman Santoso',
        kodeRak: 'Rak B',
      ),
      _buatPaket(
        nomorResi: 'RESI-003',
        namaPenerima: 'Siti Aminah',
        kodeRak: 'Rak B',
        status: statusSudahDiambil,
        waktuAmbil: DateTime(2026, 12, 16, 11),
        petugasSerah: 'Petugas',
      ),
    ]);

    await tester.pumpWidget(
      MaterialApp(home: DaftarPaketPage(repository: repository)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Menampilkan 3 dari 3 paket'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('pencarianPaket')),
      'bUdI',
    );
    await tester.pump();
    expect(find.text('Menampilkan 2 dari 3 paket'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('hapusPencarianPaket')));
    await tester.pump();
    expect(find.text('Menampilkan 3 dari 3 paket'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('pencarianPaket')),
      'resi-003',
    );
    await tester.pump();
    expect(find.text('Menampilkan 1 dari 3 paket'), findsOneWidget);

    await tester.ensureVisible(
      find.byKey(const ValueKey('filterStatusMenunggu')),
    );
    await tester.tap(find.byKey(const ValueKey('filterStatusMenunggu')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Menampilkan 0 dari 3 paket'), findsOneWidget);
    expect(find.text('Paket tidak ditemukan'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const ValueKey('filterStatusSemua')));
    await tester.tap(find.byKey(const ValueKey('filterStatusSemua')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Menampilkan 1 dari 3 paket'), findsOneWidget);
    expect(find.text('Siti Aminah'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('pencarianPaket')),
      'budi',
    );
    await tester.pump();
    expect(find.text('Menampilkan 2 dari 3 paket'), findsOneWidget);

    await tester.ensureVisible(
      find.byKey(const ValueKey('filterStatusMenunggu')),
    );
    await tester.tap(find.byKey(const ValueKey('filterStatusMenunggu')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.ensureVisible(find.byKey(const ValueKey('filterLokasiRak')));
    await tester.tap(find.byKey(const ValueKey('filterLokasiRak')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Rak B').last);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Menampilkan 1 dari 3 paket'), findsOneWidget);
    expect(find.text('Budiman Santoso'), findsOneWidget);
  });

  testWidgets('form kosongkan resi, simpan kode otomatis, dan refresh daftar', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final repository = PaketRepository(gunakanPenyimpananLokal: true);

    await tester.pumpWidget(
      MaterialApp(home: DaftarPaketPage(repository: repository)),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('pencarianPaket')),
      'tidak-cocok',
    );
    await tester.pump();
    expect(find.text('Menampilkan 0 dari 0 paket'), findsOneWidget);
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    final dekorasiResi = tester.widget<InputDecorator>(
      find.descendant(
        of: find.byKey(const ValueKey('nomorResi')),
        matching: find.byType(InputDecorator),
      ),
    );
    expect(
      dekorasiResi.decoration.labelText,
      '5 Digit Terakhir Resi / Kode Titipan (Opsional)',
    );
    expect(
      dekorasiResi.decoration.hintText,
      'Contoh: 84920 (kosongkan jika tanpa resi)',
    );
    await tester.ensureVisible(find.byKey(const ValueKey('namaPenerima')));
    await tester.enterText(
      find.byKey(const ValueKey('namaPenerima')),
      'Budi Hartono',
    );
    await tester.ensureVisible(find.byKey(const ValueKey('kontakPenerima')));
    await tester.enterText(
      find.byKey(const ValueKey('kontakPenerima')),
      '08123456789',
    );
    await tester.ensureVisible(find.byKey(const ValueKey('ekspedisi')));
    await tester.tap(find.byKey(const ValueKey('ekspedisi')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('JNE').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('kodeRak')));
    await tester.tap(find.byKey(const ValueKey('kodeRak')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rak A').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Simpan Paket'));
    await tester.tap(find.text('Simpan Paket'));
    await tester.pumpAndSettle();

    final paketTersimpan = await repository.ambilSemuaPaket();
    expect(paketTersimpan, hasLength(1));
    expect(paketTersimpan.single.nomorResi, matches(RegExp(r'^TTP-\d{4}$')));
    expect(find.text('Menampilkan 1 dari 1 paket'), findsOneWidget);
    expect(find.text('Budi Hartono'), findsOneWidget);
    expect(find.text(paketTersimpan.single.nomorResi), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('pencarianPaket')),
      paketTersimpan.single.nomorResi,
    );
    await tester.pump();
    expect(find.text('Menampilkan 1 dari 1 paket'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('paket_1')),
        matching: find.text(paketTersimpan.single.nomorResi),
      ),
      findsOneWidget,
    );
  });
}

class _PaketRepositoryDalamMemori extends PaketRepository {
  _PaketRepositoryDalamMemori(this.paket)
    : super(databaseFactory: databaseFactoryFfi);

  final List<Paket> paket;
  var _nextId = 1;

  @override
  Future<List<Paket>> ambilSemuaPaket() async =>
      List<Paket>.unmodifiable(paket);

  @override
  Future<bool> cekNomorResiDuplikat(String nomorResi, {int? kecualiId}) async {
    final resi = nomorResi.trim().toLowerCase();
    return paket.any(
      (item) =>
          item.id != kecualiId && item.nomorResi.trim().toLowerCase() == resi,
    );
  }

  @override
  Future<int> tambahPaket(Paket paketBaru) async {
    final id = _nextId++;
    paket.add(paketBaru.copyWith(id: id));
    return id;
  }
}

Paket _buatPaket({
  required String nomorResi,
  required String namaPenerima,
  required String kodeRak,
  String status = statusMenungguDiambil,
  DateTime? waktuAmbil,
  String? petugasSerah,
}) {
  return Paket(
    nomorResi: nomorResi,
    namaPenerima: namaPenerima,
    kontakPenerima: '08123456789',
    ekspedisi: 'JNE',
    kodeRak: kodeRak,
    status: status,
    waktuMasuk: DateTime(2026, 12, 16, 10),
    waktuAmbil: waktuAmbil,
    petugasSerah: petugasSerah,
  );
}
