import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manajemen_paket/data/paket_repository.dart';
import 'package:manajemen_paket/main.dart';
import 'package:manajemen_paket/model/paket.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Directory direktoriTes;
  late PaketRepository repository;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    direktoriTes = await Directory.systemTemp.createTemp('paket-widget-');
    repository = PaketRepository(
      databaseFactory: databaseFactoryFfi,
      databasePath: '${direktoriTes.path}${Platform.pathSeparator}paket.db',
    );
  });

  tearDown(() async {
    await repository.tutup();
    await direktoriTes.delete(recursive: true);
  });

  testWidgets('validasi formulir dan simpan paket ke daftar', (tester) async {
    await tester.pumpWidget(ManajemenPaketApp(repository: repository));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada paket masuk'), findsOneWidget);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Simpan Paket'));
    await tester.tap(find.text('Simpan Paket'));
    await tester.pumpAndSettle();
    expect(find.text('Nama penerima wajib diisi.'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const ValueKey('nomorResi')));
    await tester.enterText(find.byKey(const ValueKey('nomorResi')), 'RESI-001');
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

    expect(find.text('Budi Hartono'), findsOneWidget);
    expect(find.text('Rak A'), findsOneWidget);
    final paketTersimpan = await repository.ambilSemuaPaket();
    expect(paketTersimpan, hasLength(1));
    expect(paketTersimpan.single.status, statusMenungguDiambil);

    await tester.tap(find.byKey(const ValueKey('navRekap')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Jumlah paket masuk'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('navPengaturan')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Preferensi nama petugas'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
  });
}
