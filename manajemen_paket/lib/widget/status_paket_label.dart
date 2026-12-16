import 'package:flutter/material.dart';

import '../model/paket.dart';

/// Label ringkas yang menjaga status paket tetap terbaca di daftar maupun detail.
class StatusPaketLabel extends StatelessWidget {
  const StatusPaketLabel({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final skema = Theme.of(context).colorScheme;
    final menunggu = status == statusMenungguDiambil;
    final warnaTeks = menunggu ? skema.primary : skema.onSurfaceVariant;
    final warnaLatar = menunggu
        ? skema.primary.withValues(alpha: 0.09)
        : skema.surfaceContainerHighest;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: warnaLatar,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        child: Text(
          status,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: warnaTeks, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
