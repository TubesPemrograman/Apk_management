import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manajemen_paket/model/paket.dart';
import 'package:manajemen_paket/widget/kartu_paket.dart';

void main() {
  testWidgets('menampilkan detail paket dan memanggil onTap', (tester) async {
    var diketuk = false;
    final paket = Paket(
      nomorResi: 'RESI-123',
      namaPenerima: 'Budi Hartono',
      kontakPenerima: '08123456789',
      ekspedisi: 'JNE',
      kodeRak: 'Rak C',
      waktuMasuk: DateTime(2026, 12, 16, 10, 30),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: KartuPaket(paket: paket, onTap: () => diketuk = true),
        ),
      ),
    );

    expect(find.text('Rak C'), findsOneWidget);
    expect(find.text('Budi Hartono'), findsOneWidget);
    expect(find.text('RESI-123'), findsOneWidget);
    expect(find.text('JNE'), findsOneWidget);
    expect(find.text('16/12/2026 10:30'), findsOneWidget);
    final teksStatus = find.text(statusMenungguDiambil);
    expect(teksStatus, findsOneWidget);
    final lencana = tester.widget<DecoratedBox>(
      find.ancestor(of: teksStatus, matching: find.byType(DecoratedBox)).first,
    );
    final dekorasi = lencana.decoration as BoxDecoration;
    expect(dekorasi.color, Colors.orange.shade100);

    await tester.tap(find.byType(KartuPaket));
    expect(diketuk, isTrue);
  });

  testWidgets('membedakan warna lencana untuk status paket', (tester) async {
    final paket = Paket(
      nomorResi: 'RESI-456',
      namaPenerima: 'Siti Aminah',
      kontakPenerima: '08123456789',
      ekspedisi: 'J&T',
      kodeRak: 'Rak A',
      status: statusSudahDiambil,
      waktuMasuk: DateTime(2026, 12, 16),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: KartuPaket(paket: paket, onTap: () {}),
        ),
      ),
    );

    final teksStatus = find.text(statusSudahDiambil);
    final lencana = tester.widget<DecoratedBox>(
      find.ancestor(of: teksStatus, matching: find.byType(DecoratedBox)).first,
    );
    final dekorasi = lencana.decoration as BoxDecoration;
    expect(dekorasi.color, Colors.green.shade100);
  });
}
