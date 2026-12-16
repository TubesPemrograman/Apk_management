import 'dart:math';

import 'package:flutter/material.dart';

import '../data/paket_repository.dart';
import '../model/paket.dart';

class FormPaketPage extends StatefulWidget {
  FormPaketPage({super.key, PaketRepository? repository})
    : repository = repository ?? PaketRepository.instance;

  final PaketRepository repository;

  @override
  State<FormPaketPage> createState() => _FormPaketPageState();
}

class _FormPaketPageState extends State<FormPaketPage> {
  static const _pilihanEkspedisi = [
    'JNE',
    'J&T',
    'SiCepat',
    'Shopee Express',
    'Anteraja',
    'Lainnya',
  ];
  static const _pilihanRak = ['Rak A', 'Rak B', 'Rak C', 'Rak D', 'Rak E'];

  final _formKey = GlobalKey<FormState>();
  final _nomorResiController = TextEditingController();
  final _namaPenerimaController = TextEditingController();
  final _kontakPenerimaController = TextEditingController();

  String? _ekspedisi;
  String? _kodeRak;
  String? _pesanKesalahan;
  bool _menyimpan = false;

  @override
  void dispose() {
    _nomorResiController.dispose();
    _namaPenerimaController.dispose();
    _kontakPenerimaController.dispose();
    super.dispose();
  }

  Future<void> _simpanPaket() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _menyimpan = true;
      _pesanKesalahan = null;
    });

    try {
      final nomorResiDiisi = _nomorResiController.text.trim();
      final resi = nomorResiDiisi.isEmpty
          ? await _buatNomorResiUnik()
          : nomorResiDiisi;
      if (await widget.repository.cekNomorResiDuplikat(resi)) {
        throw const PaketDuplikatException();
      }

      await widget.repository.tambahPaket(
        Paket(
          nomorResi: resi,
          namaPenerima: _namaPenerimaController.text.trim(),
          kontakPenerima: _kontakPenerimaController.text.trim(),
          ekspedisi: _ekspedisi!,
          kodeRak: _kodeRak!,
          waktuMasuk: DateTime.now(),
        ),
      );

      _kosongkanForm();
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } on PaketDuplikatException {
      if (mounted) {
        setState(() => _pesanKesalahan = 'Nomor resi sudah terdaftar.');
      }
    } on PaketValidasiException catch (error) {
      if (mounted) {
        setState(() => _pesanKesalahan = error.pesan);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _pesanKesalahan = 'Paket gagal disimpan. Coba kembali.');
      }
    } finally {
      if (mounted) {
        setState(() => _menyimpan = false);
      }
    }
  }

  Future<String> _buatNomorResiUnik() async {
    const angka = '0123456789';
    final acak = Random.secure();
    for (var percobaan = 0; percobaan < 100; percobaan++) {
      final kode =
          'TTP-${List.generate(4, (_) => angka[acak.nextInt(angka.length)]).join()}';
      if (!await widget.repository.cekNomorResiDuplikat(kode)) {
        return kode;
      }
    }
    throw const PaketValidasiException(
      'Kode titipan unik gagal dibuat. Silakan coba kembali.',
    );
  }

  void _kosongkanForm() {
    _nomorResiController.clear();
    _namaPenerimaController.clear();
    _kontakPenerimaController.clear();
    _ekspedisi = null;
    _kodeRak = null;
  }

  String? _wajibDiisi(String? value, String namaKolom) {
    if (value == null || value.trim().isEmpty) {
      return '$namaKolom wajib diisi.';
    }
    return null;
  }

  InputDecoration _dekorasiInput({required String label, String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFD9E0EA)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFD9E0EA)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: Theme.of(context).colorScheme.primary,
          width: 1.5,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Tambah Paket')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: tema.colorScheme.primary.withValues(alpha: 0.09),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.inventory_2_outlined,
                      color: tema.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Catat paket masuk',
                          style: tema.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Isi data penerima dan lokasi penyimpanan.',
                          style: tema.textTheme.bodyMedium?.copyWith(
                            color: tema.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              IgnorePointer(
                ignoring: _menyimpan,
                child: Column(
                  children: [
                    TextFormField(
                      key: const ValueKey('nomorResi'),
                      controller: _nomorResiController,
                      textCapitalization: TextCapitalization.characters,
                      textInputAction: TextInputAction.next,
                      decoration: _dekorasiInput(
                        label:
                            '5 Digit Terakhir Resi / Kode Titipan (Opsional)',
                        hint: 'Contoh: 84920 (kosongkan jika tanpa resi)',
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      key: const ValueKey('namaPenerima'),
                      controller: _namaPenerimaController,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: _dekorasiInput(
                        label: 'Nama Penerima',
                        hint: 'Masukkan nama penerima',
                      ),
                      validator: (value) => _wajibDiisi(value, 'Nama penerima'),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      key: const ValueKey('kontakPenerima'),
                      controller: _kontakPenerimaController,
                      textInputAction: TextInputAction.next,
                      decoration: _dekorasiInput(
                        label: 'Kontak Penerima',
                        hint: 'Nomor HP atau nomor kamar',
                      ),
                      validator: (value) =>
                          _wajibDiisi(value, 'Kontak penerima'),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      key: const ValueKey('ekspedisi'),
                      initialValue: _ekspedisi,
                      decoration: _dekorasiInput(label: 'Jasa Ekspedisi'),
                      items: _pilihanEkspedisi
                          .map(
                            (pilihan) => DropdownMenuItem(
                              value: pilihan,
                              child: Text(pilihan),
                            ),
                          )
                          .toList(growable: false),
                      onChanged: (value) => setState(() => _ekspedisi = value),
                      validator: (value) =>
                          _wajibDiisi(value, 'Jasa ekspedisi'),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      key: const ValueKey('kodeRak'),
                      initialValue: _kodeRak,
                      decoration: _dekorasiInput(label: 'Lokasi Rak'),
                      items: _pilihanRak
                          .map(
                            (pilihan) => DropdownMenuItem(
                              value: pilihan,
                              child: Text(pilihan),
                            ),
                          )
                          .toList(growable: false),
                      onChanged: (value) => setState(() => _kodeRak = value),
                      validator: (value) => _wajibDiisi(value, 'Lokasi rak'),
                    ),
                  ],
                ),
              ),
              if (_pesanKesalahan != null) ...[
                const SizedBox(height: 16),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _pesanKesalahan!,
                    style: tema.textTheme.bodyMedium?.copyWith(
                      color: tema.colorScheme.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 24),
              SizedBox(
                height: 52,
                child: FilledButton.icon(
                  onPressed: _menyimpan ? null : _simpanPaket,
                  icon: _menyimpan
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(_menyimpan ? 'Menyimpan…' : 'Simpan Paket'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
