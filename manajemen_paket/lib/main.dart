import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'data/paket_repository.dart';
import 'tampilan/daftar_paket_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) {
    sqflite.databaseFactory = databaseFactoryFfiWeb;
  }
  runApp(const ManajemenPaketApp());
}

class ManajemenPaketApp extends StatelessWidget {
  const ManajemenPaketApp({super.key, this.repository});

  final PaketRepository? repository;

  @override
  Widget build(BuildContext context) {
    const warnaLatar = Color(0xFFF5F7FB);
    final skemaWarna = ColorScheme.fromSeed(
      seedColor: const Color(0xFF2457C5),
      brightness: Brightness.light,
    );

    return MaterialApp(
      title: 'Manajemen Paket',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: skemaWarna,
        scaffoldBackgroundColor: warnaLatar,
        appBarTheme: const AppBarTheme(
          backgroundColor: warnaLatar,
          foregroundColor: Color(0xFF18243A),
          elevation: 0,
          scrolledUnderElevation: 0,
        ),
      ),
      home: DaftarPaketPage(repository: repository ?? PaketRepository.instance),
    );
  }
}
