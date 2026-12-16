import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/paket_repository.dart';
import '../model/paket.dart';
import '../widget/status_paket_label.dart';
import 'form_paket_page.dart';

class DaftarPaketPage extends StatefulWidget {
  const DaftarPaketPage({super.key, required this.repository});

  final PaketRepository repository;

  @override
  State<DaftarPaketPage> createState() => _DaftarPaketPageState();
}

class _DaftarPaketPageState extends State<DaftarPaketPage> {
  late Future<List<Paket>> _daftarPaket;

  @override
  void initState() {
    super.initState();
    _daftarPaket = widget.repository.ambilSemuaPaket();
  }

  Future<void> _muatUlang() async {
    final daftarPaket = widget.repository.ambilSemuaPaket();
    setState(() => _daftarPaket = daftarPaket);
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
    if (berhasil == true && mounted) {
      await _muatUlang();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Paket berhasil disimpan.')),
        );
      }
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
          return _DaftarPaket(paket: paket, onRefresh: _muatUlang);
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

class _DaftarPaket extends StatelessWidget {
  const _DaftarPaket({required this.paket, required this.onRefresh});

  final List<Paket> paket;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final menunggu = paket
        .where((item) => item.status == statusMenungguDiambil)
        .length;
    final diambil = paket.length - menunggu;

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 104),
        itemCount: paket.isEmpty ? 3 : paket.length + 2,
        itemBuilder: (context, index) {
          if (index == 0) {
            return const _JudulDaftar();
          }
          if (index == 1) {
            return _RingkasanPaket(
              total: paket.length,
              menunggu: menunggu,
              diambil: diambil,
            );
          }
          if (paket.isEmpty) {
            return const _DaftarKosong();
          }

          final item = paket[index - 2];
          return _BarisPaket(paket: item, terakhir: index == paket.length + 1);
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

class _BarisPaket extends StatelessWidget {
  const _BarisPaket({required this.paket, required this.terakhir});

  final Paket paket;
  final bool terakhir;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final waktuMasuk = DateFormat('dd/MM/yyyy HH:mm').format(paket.waktuMasuk);

    return Column(
      children: [
        ListTile(
          key: ValueKey('paket_${paket.id}'),
          contentPadding: const EdgeInsets.symmetric(vertical: 5),
          minLeadingWidth: 54,
          leading: Container(
            width: 54,
            height: 54,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: tema.colorScheme.primary.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              paket.kodeRak,
              textAlign: TextAlign.center,
              style: tema.textTheme.labelMedium?.copyWith(
                color: tema.colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          title: Text(
            paket.namaPenerima,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: tema.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          subtitle: Text(
            '${paket.nomorResi} · ${paket.ekspedisi}\n$waktuMasuk',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          isThreeLine: true,
          trailing: SizedBox(
            width: 96,
            child: StatusPaketLabel(status: paket.status),
          ),
        ),
        if (!terakhir)
          const Divider(height: 1, indent: 68, color: Color(0xFFE6EAF0)),
      ],
    );
  }
}

class _DaftarKosong extends StatelessWidget {
  const _DaftarKosong();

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
            'Belum ada paket masuk',
            style: tema.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Tambahkan paket untuk mulai mencatat penerimaan.',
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
