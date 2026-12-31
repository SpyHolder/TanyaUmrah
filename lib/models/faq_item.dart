enum FaqCategory {
  akun('Akun & Login'),
  chat('Chat AI'),
  akademik('Akademik & Dokumen'),
  data('Data & Privasi');

  const FaqCategory(this.label);
  final String label;
}

class FaqItem {
  const FaqItem({
    required this.id,
    required this.category,
    required this.question,
    required this.answer,
  });

  final String id;
  final FaqCategory category;
  final String question;
  final String answer;
}

const List<FaqItem> kAcademicFaqs = [
  FaqItem(
    id: 'faq-login',
    category: FaqCategory.akun,
    question: 'Akun apa yang digunakan untuk masuk ke TanyaUmrah?',
    answer:
        'Gunakan akun Google kampus yang diizinkan pada aplikasi (misalnya '
        'domain @student.umrah.ac.id) agar sesi autentikasi dan profil '
        'mahasiswa dapat terhubung.',
  ),
  FaqItem(
    id: 'faq-readonly',
    category: FaqCategory.akun,
    question: 'Mengapa data mahasiswa di Profil Akademik bersifat read-only?',
    answer:
        'Data resmi mahasiswa dikelola terpusat oleh admin agar konsisten dan '
        'tidak berubah secara tidak sengaja dari sisi pengguna. Jika ada '
        'perbedaan data, laporkan melalui menu Feedback Aplikasi.',
  ),
  FaqItem(
    id: 'faq-ai-accuracy',
    category: FaqCategory.chat,
    question: 'Apakah jawaban Chat AI selalu bersifat keputusan resmi?',
    answer:
        'Tidak. Jawaban AI berfungsi membantu menelusuri informasi akademik '
        'dengan cepat. Untuk keputusan penting seperti jadwal, biaya, atau '
        'aturan resmi, tetap verifikasi ke pengumuman dan dokumen kampus.',
  ),
  FaqItem(
    id: 'faq-network',
    category: FaqCategory.chat,
    question: 'Apa yang harus dilakukan jika chat atau dokumen gagal dimuat?',
    answer:
        'Pastikan koneksi internet stabil dan server backend sedang aktif. '
        'Tunggu beberapa saat lalu coba muat ulang halaman atau kirim ulang '
        'pertanyaan.',
  ),
  FaqItem(
    id: 'faq-gpa',
    category: FaqCategory.akademik,
    question: 'Apakah Kalkulator IPK mengubah IPK resmi saya?',
    answer:
        'Tidak. Kalkulator IPK hanya melakukan simulasi perencanaan studi '
        'menggunakan skala bobot standar 4.00 dan tidak mengirim perubahan apa '
        'pun ke server akademik.',
  ),
  FaqItem(
    id: 'faq-pdf',
    category: FaqCategory.akademik,
    question: 'Mengapa saya tidak menemukan dokumen tertentu?',
    answer:
        'Pastikan kata kunci pencarian sudah tepat dan dokumen tersebut telah '
        'tersedia di basis dokumen aplikasi. Kamu juga dapat mengusulkan '
        'dokumen baru lewat menu Feedback Aplikasi.',
  ),
  FaqItem(
    id: 'faq-local-storage',
    category: FaqCategory.data,
    question: 'Di mana Feedback, Catatan Akademik, dan draf IPK disimpan?',
    answer:
        'Saat ini ketiganya disimpan secara lokal di perangkat menggunakan '
        'SharedPreferences dan belum disinkronkan ke server atau perangkat lain.',
  ),
  FaqItem(
    id: 'faq-delete-data',
    category: FaqCategory.data,
    question: 'Bagaimana cara menghapus data lokal yang sudah tersimpan?',
    answer:
        'Buka halaman fitur terkait (Feedback Aplikasi, Kalkulator IPK, atau '
        'Catatan Akademik), lalu gunakan tombol hapus per item atau tombol '
        'Hapus Semua / Reset.',
  ),
];
