# Paket Fitur Akademik, Pengujian & Audit OWASP MASVS-lite

Modul pendukung yang ditambahkan di atas fitur Feedback pada `tanyaUMRAH` tanpa mengubah dependensi `pubspec.yaml` maupun logika autentikasi/RAG inti.

## Ringkasan Modul
- **Feedback Aplikasi** (`lib/screens/feedback_screen.dart`) — Rating bintang, validasi 10-500 karakter, ringkasan rata-rata, filter kategori, hapus satuan/semua, persistensi lokal (maks. 100 entri).
- **Kalkulator IPK** (`lib/models/gpa_course.dart`, `lib/services/gpa_service.dart`, `lib/screens/gpa_calculator_screen.dart`) — Simulasi IPS, IPK proyeksi, target IPK, Undo hapus, dan draf lokal (maks. 40 mata kuliah).
- **Catatan Akademik** (`lib/models/academic_note.dart`, `lib/services/academic_note_service.dart`, `lib/screens/academic_notes_screen.dart`) — CRUD penuh, sematan (*pin*), pencarian, filter kategori, dan konfirmasi hapus.
- **Pusat Bantuan & FAQ** (`lib/models/faq_item.dart`, `lib/screens/faq_screen.dart`) — Panduan *offline* (`ExpansionTile`), pencarian, filter kategori, dan pintasan ke Feedback.
- **Integrasi & Perbaikan UI** (`lib/screens/profile_screen.dart`) — Navigasi 3 menu baru dan pembungkus `Material` transparan untuk meredam peringatan *ink splash* `ListTile`.

## Checklist Audit Mandiri OWASP MASVS-lite (Lingkup Lokal)
- **STORAGE** — Dipenuhi sebagian: hanya menyimpan catatan/simulasi non-sensitif tanpa token atau kredensial. `SharedPreferences` tidak terenkripsi sehingga tidak dipakai untuk rahasia.
- **VALIDATION** — Dipenuhi: seluruh input di-trim dan dibatasi rentang/panjangnya di UI maupun service.
- **RESILIENCE** — Dipenuhi: parser JSON tahan terhadap format rusak dan nilai di luar batas tanpa *crash*.
- **RESOURCE BOUNDING** — Dipenuhi: Feedback dan Catatan dibatasi 100 entri; draf IPK dibatasi 40 mata kuliah.
- **PRIVACY & USER CONTROL** — Dipenuhi: pengguna bisa menghapus per item atau mereset seluruh data lokal dengan konfirmasi.
- **ACCESSIBILITY** — Dipenuhi: tersedia `tooltip`, `Semantics`, dan label ikon yang jelas.
- **AUTH & NETWORK** — Di luar cakupan modul ini (dikelola modul autentikasi dan RAG utama).

## Batasan Teknis
- Menggunakan `SharedPreferences.getInstance()` agar kompatibel dengan mock pengujian; migrasi ke `SharedPreferencesAsync` disarankan pada pembaruan SDK berikutnya.
- Kalkulator IPK memakai skala bobot 4.00 sebagai estimasi perencanaan, bukan penetapan nilai resmi.
