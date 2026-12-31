import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants.dart';
import '../providers/auth_provider.dart';
import 'academic_notes_screen.dart';
import 'faq_screen.dart';
import 'feedback_screen.dart';
import 'gpa_calculator_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Future<void> _refreshProfile(BuildContext context, AuthProvider auth) async {
    final messenger = ScaffoldMessenger.of(context);
    final success = await auth.refreshProfile();
    if (!context.mounted) return;
    if (!success && auth.errorMessage != null) {
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          content: Text(auth.errorMessage!),
        ),
      );
    }
  }

  Future<void> _confirmLogout(BuildContext context, AuthProvider auth) async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.logout_rounded, color: Colors.red, size: 24),
            SizedBox(width: 10),
            Text(
              'Konfirmasi Keluar',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: const Text(
          'Apakah Anda yakin ingin keluar dari akun mahasiswa UMRAH Anda?',
          style: TextStyle(fontSize: 13, color: AppConstants.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ya, Keluar'),
          ),
        ],
      ),
    );

    if (shouldLogout == true && mounted) {
      await auth.logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final student = auth.currentStudent;

    return Scaffold(
      backgroundColor: AppConstants.surfaceLight,
      appBar: AppBar(
        title: const Text(
          'Profil Akademik',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Muat ulang data dari server',
            onPressed: auth.isLoading ? null : () => _refreshProfile(context, auth),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _refreshProfile(context, auth),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
          children: [
            // Digital Student ID Card (KTM Digital)
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppConstants.borderLight),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Card Header Banner
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: const BoxDecoration(
                      color: AppConstants.primaryNavy,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(19),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Icon(
                            Icons.school_rounded,
                            color: AppConstants.accentGold,
                            size: 16,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'UNIVERSITAS MARITIM RAJA ALI HAJI',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 10.5,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: AppConstants.accentGold.withValues(
                              alpha: 0.2,
                            ),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'KTM DIGITAL',
                            style: TextStyle(
                              color: AppConstants.accentGold,
                              fontWeight: FontWeight.bold,
                              fontSize: 9,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Card Content
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        // Avatar & Name
                        Container(
                          width: 68,
                          height: 68,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [AppConstants.primaryNavy, AppConstants.primaryBlue],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: AppConstants.primaryBlue.withValues(alpha: 0.25),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              student?.nama.isNotEmpty == true
                                  ? student!.nama[0].toUpperCase()
                                  : 'M',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 28,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          student?.nama ?? 'Mahasiswa UMRAH',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: AppConstants.textDark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          student?.email ?? '-',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppConstants.textMuted,
                          ),
                        ),
                        const SizedBox(height: 10),
                        // Status Badge
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: (student?.status != null
                                    ? AppConstants.stateSuccess
                                    : AppConstants.textMuted)
                                .withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: (student?.status != null
                                      ? AppConstants.stateSuccess
                                      : AppConstants.textMuted)
                                  .withValues(alpha: 0.3),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                student?.status != null
                                    ? Icons.check_circle_rounded
                                    : Icons.hourglass_empty_rounded,
                                size: 12,
                                color: student?.status != null
                                    ? AppConstants.stateSuccess
                                    : AppConstants.textMuted,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                student?.status != null
                                    ? student!.status!.toUpperCase()
                                    : 'BELUM DIISI ADMIN',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: student?.status != null
                                      ? AppConstants.stateSuccess
                                      : AppConstants.textMuted,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Divider(height: 1, color: AppConstants.borderLight),
                        const SizedBox(height: 14),

                        // Academic Info Grid
                        Row(
                          children: [
                            _buildInfoColumn('NIM', student?.nim ?? '-'),
                            Container(height: 28, width: 1, color: AppConstants.borderLight),
                            _buildInfoColumn('Program Studi', student?.prodi ?? '-'),
                            Container(height: 28, width: 1, color: AppConstants.borderLight),
                            _buildInfoColumn(
                              'Semester',
                              student?.semester != null
                                  ? 'Sem. ${student!.semester}'
                                  : '-',
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            _buildInfoColumn('Fakultas', student?.fakultas ?? '-'),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                          decoration: BoxDecoration(
                            color: AppConstants.surfaceLight,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppConstants.borderLight),
                          ),
                          child: Row(
                            children: [
                              _buildMetricTile(
                                label: 'Total SKS Lulus',
                                value: student?.totalSks != null
                                    ? '${student!.totalSks} SKS'
                                    : '-',
                                icon: Icons.school_rounded,
                                color: AppConstants.primaryBlue,
                              ),
                              Container(height: 30, width: 1, color: AppConstants.borderLight),
                              _buildMetricTile(
                                label: 'IPK Kumulatif',
                                value: student?.ipk != null
                                    ? student!.ipk!.toStringAsFixed(2)
                                    : '-',
                                icon: Icons.grade_rounded,
                                color: (student?.ipk ?? 0) >= 3.5
                                    ? AppConstants.stateSuccess
                                    : AppConstants.primaryNavy,
                              ),
                            ],
                          ),
                        ),
                        if (student?.mkLulus.isNotEmpty == true) ...[
                          const SizedBox(height: 14),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'Mata Kuliah Lulus (${student!.mkLulus.length})',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppConstants.textMuted,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: student.mkLulus
                                  .map(
                                    (mk) => Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppConstants.softBlue,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        mk,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppConstants.primaryNavy,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppConstants.surfaceLight,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppConstants.borderLight),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.lock_outline_rounded,
                                size: 15,
                                color: AppConstants.textMuted,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  student?.hasAcademicData == true
                                      ? 'Data akademik dikelola oleh admin dan hanya dapat dilihat.'
                                      : 'Data akademik belum diisi. Silakan hubungi admin untuk melengkapi data Anda.',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppConstants.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Settings & Actions Card
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppConstants.borderLight),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Material(
                type: MaterialType.transparency,
                borderRadius: BorderRadius.circular(16),
                clipBehavior: Clip.antiAlias,
                child: Column(
                children: [
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppConstants.softBlue,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.feedback_outlined,
                        color: AppConstants.primaryBlue,
                        size: 20,
                      ),
                    ),
                    title: const Text(
                      'Feedback Aplikasi',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppConstants.textDark,
                      ),
                    ),
                    subtitle: const Text(
                      'Kirim saran, penilaian jawaban AI, atau laporan bug',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppConstants.textMuted,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: AppConstants.textMuted,
                    ),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const FeedbackScreen(),
                        ),
                      );
                    },
                  ),
                  const Divider(height: 1, color: AppConstants.borderLight),
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppConstants.primaryNavy.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.calculate_outlined, color: AppConstants.primaryNavy, size: 20),
                    ),
                    title: const Text('Kalkulator IPK', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    subtitle: const Text('Simulasi IPS, IPK kumulatif & target', style: TextStyle(fontSize: 12)),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GpaCalculatorScreen())),
                  ),
                  const Divider(height: 1, color: AppConstants.borderLight),
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppConstants.primaryNavy.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.note_alt_outlined, color: AppConstants.primaryNavy, size: 20),
                    ),
                    title: const Text('Catatan Akademik', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    subtitle: const Text('Catat tugas, kuliah, dan rencana KRS', style: TextStyle(fontSize: 12)),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AcademicNotesScreen())),
                  ),
                  const Divider(height: 1, color: AppConstants.borderLight),
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppConstants.primaryNavy.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.help_outline_rounded, color: AppConstants.primaryNavy, size: 20),
                    ),
                    title: const Text('Pusat Bantuan & FAQ', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    subtitle: const Text('Panduan singkat penggunaan TanyaUmrah', style: TextStyle(fontSize: 12)),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const FaqScreen())),
                  ),
                  const Divider(height: 1, color: AppConstants.borderLight),
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppConstants.softGold,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.info_outline_rounded,
                        color: AppConstants.accentGold,
                        size: 20,
                      ),
                    ),
                    title: const Text(
                      'Tentang tanyaUMRAH',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppConstants.textDark,
                      ),
                    ),
                    subtitle: const Text(
                      'Sistem Informasi & Asisten AI Akademik v1.0.0',
                      style: TextStyle(fontSize: 11, color: AppConstants.textMuted),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: AppConstants.textMuted,
                    ),
                    onTap: () {
                      showAboutDialog(
                        context: context,
                        applicationName: 'tanyaUMRAH',
                        applicationVersion: '1.0.0 (PPB 2026)',
                        applicationLegalese:
                            'Universitas Maritim Raja Ali Haji (UMRAH)\nTanjungpinang, Kepulauan Riau',
                        children: const [
                          SizedBox(height: 12),
                          Text(
                            'tanyaUMRAH adalah asisten kecerdasan buatan berbasis Retrieval-Augmented Generation (RAG) '
                            'dan model Gemini yang terintegrasi dengan pedoman akademik serta kalender resmi UMRAH.',
                            style: TextStyle(fontSize: 12, height: 1.4),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Dikembangkan oleh Tim Mahasiswa Teknik Informatika UMRAH untuk mempermudah akses informasi perkuliahan.',
                            style: TextStyle(fontSize: 11, color: AppConstants.textSecondary),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              )
              ),
            ),
            const SizedBox(height: 24),

            // Logout Button with Safe Confirmation Dialog
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.logout_rounded, color: Color(0xFFDC2626), size: 18),
                label: const Text(
                  'Keluar dari Akun',
                  style: TextStyle(
                    color: Color(0xFFDC2626),
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: const Color(0xFFDC2626).withValues(alpha: 0.3)),
                  backgroundColor: const Color(0xFFFEF2F2),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: auth.isLoading ? null : () => _confirmLogout(context, auth),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildInfoColumn(String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12,
              color: AppConstants.textDark,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(fontSize: 10, color: AppConstants.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricTile({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Expanded(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: color,
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppConstants.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
