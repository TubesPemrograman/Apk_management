import 'package:flutter/material.dart';

import '../data/paket_repository.dart';
import '../model/paket.dart';
import '../widget/kartu_paket.dart';
import 'form_paket_page.dart';

class DaftarPaketPage extends StatefulWidget {
  const DaftarPaketPage({
    super.key,
    required this.repository,
    this.isiDataContohAwal = false,
  });

  final PaketRepository repository;
  final bool isiDataContohAwal;

  @override
  State<DaftarPaketPage> createState() => _DaftarPaketPageState();
}

class _DaftarPaketPageState extends State<DaftarPaketPage> {
  late Future<List<Paket>> _daftarPaket;
  int _versiDaftar = 0;

  @override
  void initState() {
    super.initState();
    _daftarPaket = _muatAwal();
  }

  Future<List<Paket>> _muatAwal() async {
    if (widget.isiDataContohAwal) {
      await widget.repository.isiDataContohJikaKosong();
    }
    return widget.repository.ambilSemuaPaket();
  }

  Future<void> _muatUlang({bool resetFilter = false}) async {
    final daftarPaket = widget.repository.ambilSemuaPaket();
    setState(() {
      _daftarPaket = daftarPaket;
      if (resetFilter) {
        _versiDaftar++;
      }
    });
    try {
      await daftarPaket;
    } catch (_) {
      // FutureBuilder menampilkan pesan dan tombol coba lagi.
    }
  }

  Future<void> _bukaForm() async {
    final berhasil = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => FormPaketPage(repository: widget.repository),
      ),
    );
    if (!mounted) {
      return;
    }

    await _muatUlang(resetFilter: berhasil == true);
    if (berhasil == true && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Paket berhasil disimpan.')));
    }
  }

  void _bukaPlaceholder(String judul, String pesan, IconData ikon) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) =>
            _HalamanPlaceholder(judul: judul, pesan: pesan, ikon: ikon),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Manajemen Paket',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            key: const ValueKey('navRekap'),
            tooltip: 'Rekap harian',
            onPressed: () => _bukaPlaceholder(
              'Rekap Harian',
              'Jumlah paket masuk dan paket yang sudah diambil akan tampil di sini.',
              Icons.bar_chart_rounded,
            ),
            icon: const Icon(Icons.bar_chart_rounded),
          ),
          IconButton(
            key: const ValueKey('navPengaturan'),
            tooltip: 'Pengaturan',
            onPressed: () => _bukaPlaceholder(
              'Pengaturan',
              'Preferensi nama petugas dan tema akan tampil di sini.',
              Icons.tune_rounded,
            ),
            icon: const Icon(Icons.tune_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: FutureBuilder<List<Paket>>(
        future: _daftarPaket,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _PesanDaftarPaketGagal(onCobaLagi: _muatUlang);
          }

          final paket = snapshot.data ?? const <Paket>[];
          return _DaftarPaket(
            key: ValueKey(_versiDaftar),
            paket: paket,
            onRefresh: _muatUlang,
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _bukaForm,
        icon: const Icon(Icons.add),
        label: const Text('Tambah Paket'),
      ),
    );
  }
}

class _DaftarPaket extends StatefulWidget {
  const _DaftarPaket({super.key, required this.paket, required this.onRefresh});

  final List<Paket> paket;
  final Future<void> Function() onRefresh;

  @override
  State<_DaftarPaket> createState() => _DaftarPaketState();
}

class _DaftarPaketState extends State<_DaftarPaket> {
  static const _pilihanRak = [
    'Semua Rak',
    'Rak A',
    'Rak B',
    'Rak C',
    'Rak D',
    'Rak E',
  ];

  final _pencarianController = TextEditingController();
  String _kataKunci = '';
  String? _statusTerpilih;
  String _rakTerpilih = _pilihanRak.first;

  @override
  void dispose() {
    _pencarianController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final kataKunci = _kataKunci.trim().toLowerCase();
    final paketTersaring = widget.paket
        .where((item) {
          final cocokTeks =
              kataKunci.isEmpty ||
              item.namaPenerima.toLowerCase().contains(kataKunci) ||
              item.nomorResi.toLowerCase().contains(kataKunci);
          final cocokStatus =
              _statusTerpilih == null || item.status == _statusTerpilih;
          final cocokRak =
              _rakTerpilih == _pilihanRak.first || item.kodeRak == _rakTerpilih;

          return cocokTeks && cocokStatus && cocokRak;
        })
        .toList(growable: false);
    final menunggu = widget.paket
        .where((item) => item.status == statusMenungguDiambil)
        .length;
    final diambil = widget.paket.length - menunggu;

    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 104),
        itemCount: paketTersaring.isEmpty ? 3 : paketTersaring.length + 2,
        itemBuilder: (context, index) {
          if (index == 0) {
            return const _JudulDaftar();
          }
          if (index == 1) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Column(
                children: [
                  TextField(
                    key: const ValueKey('pencarianPaket'),
                    controller: _pencarianController,
                    onChanged: (value) => setState(() => _kataKunci = value),
                    decoration: InputDecoration(
                      hintText: 'Cari nama penerima atau nomor resi',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _kataKunci.isEmpty
                          ? null
                          : IconButton(
                              key: const ValueKey('hapusPencarianPaket'),
                              tooltip: 'Hapus pencarian',
                              onPressed: () {
                                _pencarianController.clear();
                                setState(() => _kataKunci = '');
                              },
                              icon: const Icon(Icons.clear),
                            ),
                      filled: true,
                      fillColor: Theme.of(context).colorScheme.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(
                          color: Theme.of(context).colorScheme.outlineVariant,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(
                          color: Theme.of(context).colorScheme.outlineVariant,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ChoiceChip(
                          key: const ValueKey('filterStatusSemua'),
                          label: const Text('Semua'),
                          selected: _statusTerpilih == null,
                          onSelected: (_) =>
                              setState(() => _statusTerpilih = null),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          key: const ValueKey('filterStatusMenunggu'),
                          label: const Text(statusMenungguDiambil),
                          selected: _statusTerpilih == statusMenungguDiambil,
                          onSelected: (_) => setState(
                            () => _statusTerpilih = statusMenungguDiambil,
                          ),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          key: const ValueKey('filterStatusDiambil'),
                          label: const Text(statusSudahDiambil),
                          selected: _statusTerpilih == statusSudahDiambil,
                          onSelected: (_) => setState(
                            () => _statusTerpilih = statusSudahDiambil,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    key: const ValueKey('filterLokasiRak'),
                    initialValue: _rakTerpilih,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: 'Lokasi rak',
                      prefixIcon: const Icon(Icons.inventory_2_outlined),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    items: _pilihanRak
                        .map(
                          (rak) =>
                              DropdownMenuItem(value: rak, child: Text(rak)),
                        )
                        .toList(growable: false),
                    onChanged: (rak) {
                      if (rak != null) {
                        setState(() => _rakTerpilih = rak);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Menampilkan ${paketTersaring.length} dari '
                      '${widget.paket.length} paket',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _RingkasanPaket(
                    total: widget.paket.length,
                    menunggu: menunggu,
                    diambil: diambil,
                  ),
                ],
              ),
            );
          }
          if (paketTersaring.isEmpty) {
            return _DaftarKosong(daftarAwalKosong: widget.paket.isEmpty);
          }

          final item = paketTersaring[index - 2];
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: KartuPaket(
              key: ValueKey('paket_${item.id}'),
              paket: item,
              onTap: () {
                // TODO(Anggota 3): Navigasi ke DetailPaketPage untuk paket ini.
              },
            ),
          );
        },
      ),
    );
  }
}

class _JudulDaftar extends StatelessWidget {
  const _JudulDaftar();

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Paket tersimpan',
            style: tema.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Data paket tersimpan di perangkat ini.',
            style: tema.textTheme.bodyMedium?.copyWith(
              color: tema.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _RingkasanPaket extends StatelessWidget {
  const _RingkasanPaket({
    required this.total,
    required this.menunggu,
    required this.diambil,
  });

  final int total;
  final int menunggu;
  final int diambil;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE1E7F0)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _AngkaRingkasan(label: 'Total', nilai: total),
          ),
          const _PemisahRingkasan(),
          Expanded(
            child: _AngkaRingkasan(label: 'Menunggu', nilai: menunggu),
          ),
          const _PemisahRingkasan(),
          Expanded(
            child: _AngkaRingkasan(label: 'Diambil', nilai: diambil),
          ),
        ],
      ),
    );
  }
}

class _AngkaRingkasan extends StatelessWidget {
  const _AngkaRingkasan({required this.label, required this.nilai});

  final String label;
  final int nilai;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Column(
      children: [
        Text(
          '$nilai',
          style: tema.textTheme.titleLarge?.copyWith(
            color: tema.colorScheme.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          textAlign: TextAlign.center,
          style: tema.textTheme.labelMedium?.copyWith(
            color: tema.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _PemisahRingkasan extends StatelessWidget {
  const _PemisahRingkasan();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 38,
      color: const Color(0xFFE1E7F0),
      margin: const EdgeInsets.symmetric(horizontal: 8),
    );
  }
}

class _DaftarKosong extends StatelessWidget {
  const _DaftarKosong({required this.daftarAwalKosong});

  final bool daftarAwalKosong;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 52),
      child: Column(
        children: [
          Icon(
            Icons.inventory_2_outlined,
            size: 36,
            color: tema.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Text(
            daftarAwalKosong
                ? 'Belum ada paket masuk'
                : 'Paket tidak ditemukan',
            style: tema.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            daftarAwalKosong
                ? 'Tambahkan paket untuk mulai mencatat penerimaan.'
                : 'Coba ubah kata pencarian atau filter yang dipilih.',
            textAlign: TextAlign.center,
            style: tema.textTheme.bodyMedium?.copyWith(
              color: tema.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _PesanDaftarPaketGagal extends StatelessWidget {
  const _PesanDaftarPaketGagal({required this.onCobaLagi});

  final VoidCallback onCobaLagi;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded, size: 36),
            const SizedBox(height: 12),
            const Text('Data paket gagal dimuat.'),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: onCobaLagi,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}

class _HalamanPlaceholder extends StatelessWidget {
  const _HalamanPlaceholder({
    required this.judul,
    required this.pesan,
    required this.ikon,
  });

  final String judul;
  final String pesan;
  final IconData ikon;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(judul)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(ikon, size: 36, color: tema.colorScheme.primary),
              const SizedBox(height: 16),
              Text(pesan, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}
