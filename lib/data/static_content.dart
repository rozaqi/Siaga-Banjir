/// Konten panduan & kontak yang tertanam di aplikasi sehingga tetap
/// tersedia tanpa internet (offline-first).
/// Disarikan dari panduan umum kesiapsiagaan BNPB dan BMKG.
class GuideSection {
  final String title;
  final String icon;
  final List<String> steps;
  const GuideSection(this.title, this.icon, this.steps);
}

const guideSections = [
  GuideSection('Sebelum Banjir', '🏠', [
    'Kenali status rawan banjir di sekitar rumah/kampus dan jalur evakuasi terdekat.',
    'Bersihkan selokan dan saluran air secara rutin; jangan buang sampah sembarangan.',
    'Siapkan tas siaga (lihat menu Tas Siaga) yang mudah dibawa.',
    'Simpan dokumen penting di wadah kedap air dan simpan salinan digital.',
    'Simpan nomor darurat dan sepakati titik kumpul keluarga/kelompok kelas.',
    'Pantau peringatan dini BMKG dan informasi BPBD setempat.',
  ]),
  GuideSection('Saat Banjir', '🌊', [
    'Matikan listrik dari meteran dan tutup katup gas bila air mulai masuk.',
    'Pindahkan barang berharga & dokumen ke tempat yang lebih tinggi.',
    'Segera mengungsi ke tempat tinggi bila diminta petugas atau air terus naik.',
    'Jangan berjalan atau berkendara menerobos arus: arus 15 cm dapat menjatuhkan orang dewasa.',
    'Jauhi tiang listrik, kabel, dan gorong-gorong.',
    'Hubungi 112 bila ada orang terjebak, hanyut, atau terluka.',
  ]),
  GuideSection('Setelah Banjir', '🧹', [
    'Kembali ke rumah hanya setelah dinyatakan aman oleh petugas.',
    'Jangan menyalakan listrik sebelum instalasi diperiksa dan kering.',
    'Bersihkan rumah dengan sarung tangan & sepatu bot; disinfeksi lantai dan perabot.',
    'Buang makanan yang terendam air banjir; rebus air minum hingga mendidih.',
    'Waspadai penyakit pascabanjir (diare, leptospirosis, DBD); periksakan diri bila demam.',
    'Dokumentasikan kerusakan untuk laporan dan klaim bantuan.',
  ]),
  GuideSection('Cuaca Ekstrem & Petir', '⛈️', [
    'Saat petir, masuk ke bangunan permanen; hindari tempat terbuka dan pohon tinggi.',
    'Cabut peralatan elektronik dari stopkontak saat badai petir.',
    'Waspadai pohon dan baliho yang dapat roboh saat angin kencang.',
    'Jika berkendara, menepi di tempat aman yang jauh dari pohon/papan reklame.',
    'Di kampus, ikuti arahan petugas keamanan dan jalur evakuasi gedung.',
  ]),
];

class EmergencyContact {
  final String name;
  final String number;
  final String note;
  const EmergencyContact(this.name, this.number, this.note);
}

const emergencyContacts = [
  EmergencyContact('Panggilan Darurat', '112', 'Nomor darurat terpadu nasional (gratis)'),
  EmergencyContact('Ambulans / PSC', '119', 'Layanan gawat darurat medis'),
  EmergencyContact('Basarnas (SAR)', '115', 'Pencarian & pertolongan'),
  EmergencyContact('Pemadam Kebakaran', '113', 'Kebakaran & penyelamatan'),
  EmergencyContact('Polisi', '110', 'Keamanan & ketertiban'),
];

/// Jawaban cadangan saat AI tidak bisa dipakai (offline / tanpa API key).
class OfflineFaq {
  static const _entries = <List<String>, String>{
    ['tas', 'siaga', 'bawa', 'siapkan', 'persiapan']:
        'Siapkan tas siaga berisi air minum, makanan siap saji 3 hari, senter, power bank, '
            'dokumen penting dalam plastik kedap air, P3K, obat pribadi, pakaian ganti, '
            'peluit, dan uang tunai. Lihat menu Tas Siaga untuk checklist lengkap.',
    ['listrik', 'kabel', 'setrum']:
        'Matikan listrik dari meteran sebelum air masuk rumah. Jangan menyentuh kabel atau '
            'peralatan listrik yang basah. Nyalakan kembali hanya setelah instalasi diperiksa.',
    ['mengungsi', 'evakuasi', 'ngungsi']:
        'Mengungsilah ke tempat tinggi bila air terus naik atau diminta petugas. Bawa tas siaga, '
            'kunci rumah, dan ikuti jalur evakuasi resmi. Jangan menerobos arus.',
    ['petir', 'badai', 'angin']:
        'Saat badai petir, berlindung di bangunan permanen, jauhi pohon & tempat terbuka, '
            'dan cabut peralatan elektronik. Saat angin kencang, jauhi pohon dan baliho.',
    ['penyakit', 'diare', 'demam', 'leptospirosis', 'sehat']:
        'Setelah banjir waspadai diare, leptospirosis, dan DBD. Rebus air minum, cuci tangan '
            'dengan sabun, gunakan sepatu bot saat membersihkan, dan periksa ke fasilitas kesehatan bila demam.',
    ['bersih', 'setelah', 'pulang']:
        'Kembali ke rumah setelah dinyatakan aman. Gunakan sarung tangan & sepatu bot, '
            'buang makanan yang terendam, disinfeksi lantai, dan jangan nyalakan listrik sebelum diperiksa.',
  };

  static String answer(String question) {
    final q = question.toLowerCase();
    for (final e in _entries.entries) {
      if (e.key.any(q.contains)) {
        return '📴 (Mode offline — jawaban dari panduan tersimpan)\n\n${e.value}';
      }
    }
    return '📴 (Mode offline) Asisten AI sedang tidak tersedia (tanpa internet atau API key belum diatur). Buka menu '
        'Panduan untuk langkah sebelum/saat/setelah banjir, atau hubungi 112 bila darurat.';
  }
}
