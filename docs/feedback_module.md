# Modul Feedback Aplikasi (`tanyaUMRAH`)

Modul mandiri untuk menerima penilaian, laporan bug, dan saran fitur dari pengguna dengan penyimpanan lokal permanen per perangkat.

## Arsitektur Berkas
- `lib/models/feedback_entry.dart` — Model `FeedbackEntry`, enum `FeedbackCategory`, serta helper serialisasi `encodeList()` dan `decodeList()` yang tahan terhadap data JSON rusak.
- `lib/services/feedback_service.dart` — Kontrak `FeedbackRepository`, implementasi pengujian `LocalFeedbackService`, dan implementasi penyimpanan lokal permanen `SharedPreferencesFeedbackService` (key `tanya_umrah_feedback_entries_v1`, batas maksimum 100 entri).
- `lib/widgets/star_rating_input.dart` — Widget input rating 1–5 bintang yang sudah mendukung aksesibilitas (`Semantics` dan `Tooltip`).
- `lib/screens/feedback_screen.dart` — Form kirim feedback dengan validasi, ringkasan jumlah dan rata-rata rating, filter kategori, hapus satu entri, serta hapus semua riwayat dengan dialog konfirmasi.
- `lib/screens/profile_screen.dart` — Titik masuk navigasi menuju `FeedbackScreen` pada halaman Profil Akademik.
- `test/feedback_feature_test.dart` — 16 pengujian unit dan widget mencakup serialisasi, validasi, persistensi lokal, ketahanan JSON rusak, filter, dan konfirmasi hapus.

## Keputusan Teknis & Batasan
- Menggunakan abstraksi `FeedbackRepository` dengan constructor injection agar mudah diuji dan siap disambungkan ke REST API/Firestore di iterasi berikutnya.
- Seluruh pesan input di-trim dan dibatasi 10–500 karakter di UI maupun service layer; jumlah entri lokal dibatasi maksimum 100 untuk mencegah pertumbuhan penyimpanan tak terbatas.
- Data saat ini disimpan lokal di perangkat menggunakan `shared_preferences` (belum disinkronkan ke server backend).

## Cara Menjalankan Pengujian
Jalankan perintah berikut dari root proyek:

    flutter test test/feedback_feature_test.dart
