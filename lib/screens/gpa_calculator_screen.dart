import 'package:flutter/material.dart';

import '../models/gpa_course.dart';
import '../services/gpa_service.dart';

class GpaCalculatorScreen extends StatefulWidget {
  const GpaCalculatorScreen({
    super.key,
    this.repository,
    this.initialCredits,
    this.initialGpa,
  });

  final GpaRepository? repository;
  final int? initialCredits;
  final double? initialGpa;

  @override
  State<GpaCalculatorScreen> createState() => _GpaCalculatorScreenState();
}

class _GpaCalculatorScreenState extends State<GpaCalculatorScreen> {
  final _prevCreditsCtrl = TextEditingController();
  final _prevGpaCtrl = TextEditingController();
  final _targetGpaCtrl = TextEditingController();
  final _plannedCreditsCtrl = TextEditingController(text: '20');

  late final GpaRepository _repo;
  List<GpaCourse> _courses = const [];
  bool _loading = true;
  String? _loadErr;
  String? _inputErr;
  String? _targetErr;
  TargetGpaResult? _targetRes;
  int _seq = 0;

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? SharedPreferencesGpaService.instance;
    _load();
  }

  @override
  void dispose() {
    _prevCreditsCtrl.dispose();
    _prevGpaCtrl.dispose();
    _targetGpaCtrl.dispose();
    _plannedCreditsCtrl.dispose();
    super.dispose();
  }

  int _credits() => _prevCreditsCtrl.text.trim().isEmpty
      ? 0
      : (int.tryParse(_prevCreditsCtrl.text.trim()) ?? -1);

  double _gpa() => _prevGpaCtrl.text.trim().isEmpty
      ? 0.0
      : (double.tryParse(_prevGpaCtrl.text.trim().replaceAll(',', '.')) ?? -1.0);

  GpaSummary? _summary() {
    final c = _credits();
    final g = _gpa();
    if (c < 0 || c > 200 || g < 0.0 || g > 4.0) return null;
    return GpaCalculator.calculate(
      previousCredits: c,
      previousGpa: g,
      courses: _courses,
    );
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadErr = null;
    });
    try {
      final snap = await _repo.loadSnapshot();
      if (!mounted) return;
      final c = snap.previousCredits > 0
          ? snap.previousCredits
          : (widget.initialCredits ?? 0);
      final g = snap.previousGpa > 0
          ? snap.previousGpa
          : (widget.initialGpa ?? 0.0);
      _prevCreditsCtrl.text = c > 0 ? '$c' : '';
      _prevGpaCtrl.text = g > 0 ? g.toStringAsFixed(2) : '';
      setState(() {
        _courses = snap.courses;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadErr = 'Gagal memuat draf simulasi IPK.';
        _loading = false;
      });
    }
  }

  Future<void> _persist({bool toast = false}) async {
    final c = _credits();
    final g = _gpa();
    if (c < 0 || c > 200 || g < 0.0 || g > 4.0) {
      setState(() => _inputErr = 'SKS 0-200 dan IPK 0.00-4.00.');
      return;
    }
    setState(() => _inputErr = null);
    try {
      await _repo.saveSnapshot(
        GpaSnapshot(previousCredits: c, previousGpa: g, courses: _courses),
      );
      if (mounted && toast) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Draf simulasi IPK tersimpan.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal menyimpan draf IPK.')),
        );
      }
    }
  }

  Future<void> _editCourse({GpaCourse? existing}) async {
    final res = await showModalBottomSheet<GpaCourse>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _CourseSheet(
        existing: existing,
        nextId: () => 'crs-${DateTime.now().microsecondsSinceEpoch}-${++_seq}',
      ),
    );
    if (res == null || !mounted) return;
    setState(() {
      _courses = existing == null
          ? [..._courses, res]
          : _courses.map((e) => e.id == existing.id ? res : e).toList();
      _targetRes = null;
    });
    await _persist();
  }

  Future<void> _deleteCourse(GpaCourse course) async {
    final idx = _courses.indexWhere((e) => e.id == course.id);
    if (idx == -1) return;
    setState(() {
      _courses = _courses.where((e) => e.id != course.id).toList();
      _targetRes = null;
    });
    await _persist();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${course.name} dihapus.'),
        action: SnackBarAction(
          label: 'Urungkan',
          onPressed: () {
            if (!mounted) return;
            setState(() {
              final next = List<GpaCourse>.from(_courses)
                ..insert(idx.clamp(0, _courses.length), course);
              _courses = next;
            });
            _persist();
          },
        ),
      ),
    );
  }

  void _calcTarget() {
    FocusScope.of(context).unfocus();
    final sum = _summary();
    if (sum == null) {
      setState(() {
        _targetErr = 'Isi SKS awal dan IPK awal dengan benar.';
        _targetRes = null;
      });
      return;
    }
    final t = double.tryParse(_targetGpaCtrl.text.trim().replaceAll(',', '.'));
    final p = int.tryParse(_plannedCreditsCtrl.text.trim());
    if (t == null || t < 0 || t > 4) {
      setState(() => _targetErr = 'Target IPK 0.00-4.00.');
      return;
    }
    if (p == null || p < 1 || p > 60) {
      setState(() => _targetErr = 'SKS berikutnya 1-60.');
      return;
    }
    setState(() {
      _targetErr = null;
      _targetRes = GpaCalculator.calculateTarget(
        currentCredits: sum.cumulativeCredits,
        currentGpa: sum.cumulativeGpa,
        targetGpa: t,
        plannedCredits: p,
      );
    });
  }

  Future<void> _reset() async {
    final cs = Theme.of(context).colorScheme;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset Simulasi IPK?'),
        content: const Text('Semua draf simulasi akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const Key('confirm_reset_gpa_button'),
            style: FilledButton.styleFrom(backgroundColor: cs.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await _repo.clearSnapshot();
    if (!mounted) return;
    _prevCreditsCtrl.clear();
    _prevGpaCtrl.clear();
    _targetGpaCtrl.clear();
    _plannedCreditsCtrl.text = '20';
    setState(() {
      _courses = const [];
      _targetRes = null;
      _targetErr = null;
      _inputErr = null;
    });
  }

  Widget _tile(String label, String val, Color color) => Expanded(
        child: Column(
          children: [
            Text(
              val,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(label, style: const TextStyle(fontSize: 12)),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final sum = _summary();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kalkulator IPK'),
        actions: [
          if (!_loading && _loadErr == null)
            IconButton(
              key: const Key('reset_gpa_button'),
              tooltip: 'Reset simulasi',
              onPressed: _reset,
              icon: const Icon(Icons.restart_alt_rounded),
            ),
        ],
      ),
      floatingActionButton: _loading || _loadErr != null
          ? null
          : FloatingActionButton.extended(
              key: const Key('add_course_fab'),
              onPressed: () => _editCourse(),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Mata Kuliah'),
            ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _loadErr != null
                ? Center(child: Text(_loadErr!))
                : SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              children: [
                                Row(children: [
                                  _tile(
                                    'IPS Simulasi',
                                    sum == null
                                        ? '-'
                                        : sum.semesterGpa.toStringAsFixed(2),
                                    cs.primary,
                                  ),
                                  _tile(
                                    'SKS Simulasi',
                                    sum == null ? '-' : '${sum.semesterCredits}',
                                    cs.secondary,
                                  ),
                                ]),
                                const Divider(height: 24),
                                Row(children: [
                                  _tile(
                                    'IPK Proyeksi',
                                    sum == null
                                        ? '-'
                                        : sum.cumulativeGpa.toStringAsFixed(2),
                                    Colors.green.shade700,
                                  ),
                                  _tile(
                                    'Total SKS',
                                    sum == null
                                        ? '-'
                                        : '${sum.cumulativeCredits}',
                                    cs.primary,
                                  ),
                                ]),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Data Kumulatif Awal',
                                  style: tt.titleSmall,
                                ),
                                const SizedBox(height: 10),
                                Row(children: [
                                  Expanded(
                                    child: TextField(
                                      key: const Key('prev_credits_field'),
                                      controller: _prevCreditsCtrl,
                                      keyboardType: TextInputType.number,
                                      decoration: const InputDecoration(
                                        labelText: 'SKS Lulus',
                                        border: OutlineInputBorder(),
                                      ),
                                      onChanged: (_) =>
                                          setState(() => _targetRes = null),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: TextField(
                                      key: const Key('prev_gpa_field'),
                                      controller: _prevGpaCtrl,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                      decoration: const InputDecoration(
                                        labelText: 'IPK Awal',
                                        border: OutlineInputBorder(),
                                      ),
                                      onChanged: (_) =>
                                          setState(() => _targetRes = null),
                                    ),
                                  ),
                                ]),
                                if (_inputErr != null)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Text(
                                      _inputErr!,
                                      style: TextStyle(color: cs.error),
                                    ),
                                  ),
                                const SizedBox(height: 10),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: OutlinedButton.icon(
                                    key: const Key('save_gpa_draft_button'),
                                    onPressed: () => _persist(toast: true),
                                    icon: const Icon(Icons.save_outlined),
                                    label: const Text('Simpan Draf'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (_courses.isEmpty)
                          const Card(
                            child: Padding(
                              padding: EdgeInsets.all(16),
                              child: Text(
                                'Belum ada mata kuliah. Tekan "+ Mata Kuliah".',
                                textAlign: TextAlign.center,
                              ),
                            ),
                          )
                        else
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _courses.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 8),
                            itemBuilder: (_, i) {
                              final c = _courses[i];
                              return Card(
                                child: ListTile(
                                  leading: CircleAvatar(child: Text(c.grade.label)),
                                  title: Text(c.name),
                                  subtitle: Text(
                                    '${c.credits} SKS • Mutu ${c.qualityPoints.toStringAsFixed(1)}',
                                  ),
                                  onTap: () => _editCourse(existing: c),
                                  trailing: IconButton(
                                    key: Key('delete_course_${c.id}'),
                                    icon: Icon(
                                      Icons.delete_outline_rounded,
                                      color: cs.error,
                                    ),
                                    onPressed: () => _deleteCourse(c),
                                  ),
                                ),
                              );
                            },
                          ),
                        const SizedBox(height: 12),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  'Estimasi Target IPK',
                                  style: tt.titleSmall,
                                ),
                                const SizedBox(height: 10),
                                Row(children: [
                                  Expanded(
                                    child: TextField(
                                      key: const Key('target_gpa_field'),
                                      controller: _targetGpaCtrl,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                      decoration: const InputDecoration(
                                        labelText: 'Target IPK',
                                        border: OutlineInputBorder(),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: TextField(
                                      key: const Key('planned_credits_field'),
                                      controller: _plannedCreditsCtrl,
                                      keyboardType: TextInputType.number,
                                      decoration: const InputDecoration(
                                        labelText: 'SKS Berikutnya',
                                        border: OutlineInputBorder(),
                                      ),
                                    ),
                                  ),
                                ]),
                                const SizedBox(height: 10),
                                ElevatedButton.icon(
                                  key: const Key('calculate_target_button'),
                                  onPressed: _calcTarget,
                                  icon: const Icon(Icons.track_changes_rounded),
                                  label: const Text('Hitung Target'),
                                ),
                                if (_targetErr != null)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Text(
                                      _targetErr!,
                                      style: TextStyle(color: cs.error),
                                    ),
                                  ),
                                if (_targetRes != null)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 10),
                                    child: Text(
                                      _targetRes!.message,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
      ),
    );
  }
}

class _CourseSheet extends StatefulWidget {
  const _CourseSheet({this.existing, required this.nextId});
  final GpaCourse? existing;
  final String Function() nextId;

  @override
  State<_CourseSheet> createState() => _CourseSheetState();
}

class _CourseSheetState extends State<_CourseSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late int _credits;
  late GradeScale _grade;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.existing?.name ?? '');
    _credits = widget.existing?.credits ?? 3;
    _grade = widget.existing?.grade ?? GradeScale.bPlus;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('course_name_field'),
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nama mata kuliah',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Wajib diisi.' : null,
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: GradeScale.values
                    .map(
                      (g) => ChoiceChip(
                        key: Key('grade_chip_${g.name}'),
                        label: Text(g.label),
                        selected: _grade == g,
                        onSelected: (_) => setState(() => _grade = g),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 12),
              FilledButton(
                key: const Key('save_course_button'),
                onPressed: () {
                  if (!(_formKey.currentState?.validate() ?? false)) return;
                  Navigator.pop(
                    context,
                    GpaCourse(
                      id: widget.existing?.id ?? widget.nextId(),
                      name: _nameCtrl.text.trim(),
                      credits: _credits,
                      grade: _grade,
                    ),
                  );
                },
                child: const Text('Simpan Mata Kuliah'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
