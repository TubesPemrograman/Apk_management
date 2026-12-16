const String statusMenungguDiambil = 'Menunggu Diambil';
const String statusSudahDiambil = 'Sudah Diambil';

/// Satu paket yang dicatat oleh petugas.
///
/// [id] dibuat oleh SQLite. Waktu disimpan sebagai milidetik Unix agar dapat
/// diurutkan dengan konsisten di database.
class Paket {
  const Paket({
    this.id,
    required this.nomorResi,
    required this.namaPenerima,
    required this.kontakPenerima,
    required this.ekspedisi,
    required this.kodeRak,
    this.status = statusMenungguDiambil,
    required this.waktuMasuk,
    this.waktuAmbil,
    this.petugasSerah,
  });

  final int? id;
  final String nomorResi;
  final String namaPenerima;
  final String kontakPenerima;
  final String ekspedisi;
  final String kodeRak;
  final String status;
  final DateTime waktuMasuk;
  final DateTime? waktuAmbil;
  final String? petugasSerah;

  /// Mengubah paket menjadi kolom tabel `paket`.
  Map<String, Object?> toMap() {
    final map = <String, Object?>{
      'nomor_resi': nomorResi,
      'nama_penerima': namaPenerima,
      'kontak_penerima': kontakPenerima,
      'ekspedisi': ekspedisi,
      'kode_rak': kodeRak,
      'status': status,
      'waktu_masuk': waktuMasuk.millisecondsSinceEpoch,
      'waktu_ambil': waktuAmbil?.millisecondsSinceEpoch,
      'petugas_serah': petugasSerah,
    };

    if (id != null) {
      map['id'] = id;
    }
    return map;
  }

  /// Membuat model dari satu baris hasil query SQLite.
  factory Paket.fromMap(Map<String, Object?> map) {
    final waktuMasuk = (map['waktu_masuk'] as num).toInt();
    final waktuAmbil = map['waktu_ambil'] as num?;

    return Paket(
      id: (map['id'] as num?)?.toInt(),
      nomorResi: map['nomor_resi'] as String,
      namaPenerima: map['nama_penerima'] as String,
      kontakPenerima: map['kontak_penerima'] as String,
      ekspedisi: map['ekspedisi'] as String,
      kodeRak: map['kode_rak'] as String,
      status: map['status'] as String,
      waktuMasuk: DateTime.fromMillisecondsSinceEpoch(waktuMasuk),
      waktuAmbil: waktuAmbil == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(waktuAmbil.toInt()),
      petugasSerah: map['petugas_serah'] as String?,
    );
  }

  /// Membuat salinan dengan nilai yang dipilih diubah.
  Paket copyWith({
    int? id,
    String? nomorResi,
    String? namaPenerima,
    String? kontakPenerima,
    String? ekspedisi,
    String? kodeRak,
    String? status,
    DateTime? waktuMasuk,
    DateTime? waktuAmbil,
    bool hapusWaktuAmbil = false,
    String? petugasSerah,
    bool hapusPetugasSerah = false,
  }) {
    return Paket(
      id: id ?? this.id,
      nomorResi: nomorResi ?? this.nomorResi,
      namaPenerima: namaPenerima ?? this.namaPenerima,
      kontakPenerima: kontakPenerima ?? this.kontakPenerima,
      ekspedisi: ekspedisi ?? this.ekspedisi,
      kodeRak: kodeRak ?? this.kodeRak,
      status: status ?? this.status,
      waktuMasuk: waktuMasuk ?? this.waktuMasuk,
      waktuAmbil: hapusWaktuAmbil ? null : waktuAmbil ?? this.waktuAmbil,
      petugasSerah: hapusPetugasSerah
          ? null
          : petugasSerah ?? this.petugasSerah,
    );
  }
}
