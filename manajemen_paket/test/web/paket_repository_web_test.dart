import 'package:flutter_test/flutter_test.dart';
import 'package:manajemen_paket/data/paket_repository.dart';
import 'package:manajemen_paket/model/paket.dart';

void main() {
  test('repository web menyimpan dan membaca paket dari penyimpanan lokal', () async {
    final repository = PaketRepository();
    final paket = Paket(
      nomorResi: 'TTP-WEB1',
      namaPenerima: 'Penerima Web',
      kontakPenerima: '08123456789',
      ekspedisi: 'JNE',
      kodeRak: 'Rak A',
      waktuMasuk: DateTime(2026, 12, 16, 10),
    );

    final id = await repository.tambahPaket(paket);
    final tersimpan = await repository.ambilPaketById(id);

    expect(tersimpan?.nomorResi, 'TTP-WEB1');
    expect(await repository.ambilSemuaPaket(), hasLength(1));
  });
}
