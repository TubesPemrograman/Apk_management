import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../model/paket.dart';

class KartuPaket extends StatelessWidget {
  const KartuPaket({super.key, required this.paket, required this.onTap});

  final Paket paket;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final warnaRak = tema.colorScheme.primary;
    final warnaStatus = switch (paket.status) {
      statusMenungguDiambil => (
        latar: Colors.orange.shade100,
        teks: Colors.orange.shade900,
      ),
      statusSudahDiambil => (
        latar: Colors.green.shade100,
        teks: Colors.green.shade900,
      ),
      _ => (
        latar: tema.colorScheme.surfaceContainerHighest,
        teks: tema.colorScheme.onSurfaceVariant,
      ),
    };
    final waktuMasuk = DateFormat('dd/MM/yyyy HH:mm').format(paket.waktuMasuk);

    return Card(
      clipBehavior: Clip.antiAlias,
      color: tema.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: tema.colorScheme.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 58,
                height: 58,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: warnaRak.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  paket.kodeRak,
                  textAlign: TextAlign.center,
                  style: tema.textTheme.labelLarge?.copyWith(
                    color: warnaRak,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      paket.namaPenerima,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tema.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _DetailPaket(
                      ikon: Icons.confirmation_number_outlined,
                      teks: paket.nomorResi,
                    ),
                    const SizedBox(height: 4),
                    _DetailPaket(
                      ikon: Icons.local_shipping_outlined,
                      teks: paket.ekspedisi,
                    ),
                    const SizedBox(height: 4),
                    _DetailPaket(
                      ikon: Icons.schedule_outlined,
                      teks: waktuMasuk,
                    ),
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerRight,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: warnaStatus.latar,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          child: Text(
                            paket.status,
                            style: tema.textTheme.labelSmall?.copyWith(
                              color: warnaStatus.teks,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailPaket extends StatelessWidget {
  const _DetailPaket({required this.ikon, required this.teks});

  final IconData ikon;
  final String teks;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Row(
      children: [
        Icon(ikon, size: 15, color: tema.colorScheme.onSurfaceVariant),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            teks,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: tema.textTheme.bodySmall?.copyWith(
              color: tema.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
