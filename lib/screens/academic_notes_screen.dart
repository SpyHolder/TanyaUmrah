import 'package:flutter/material.dart';

import '../models/academic_note.dart';
import '../services/academic_note_service.dart';

class AcademicNotesScreen extends StatefulWidget {
  const AcademicNotesScreen({super.key, this.repository});
  final AcademicNoteRepository? repository;

  @override
  State<AcademicNotesScreen> createState() => _AcademicNotesScreenState();
}

class _AcademicNotesScreenState extends State<AcademicNotesScreen> {
  final _searchCtrl = TextEditingController();
  late final AcademicNoteRepository _repo;

  List<AcademicNote> _notes = const [];
  NoteCategory? _filter;
  String _query = '';
  bool _loading = true;
  String? _loadErr;

  List<AcademicNote> get _visible {
    final q = _query.trim().toLowerCase();
    return _notes.where((n) {
      final okCat = _filter == null || n.category == _filter;
      final okQ = q.isEmpty ||
          n.title.toLowerCase().contains(q) ||
          n.content.toLowerCase().contains(q);
      return okCat && okQ;
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? SharedPreferencesAcademicNoteService.instance;
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadErr = null;
    });
    try {
      final data = await _repo.fetchNotes();
      if (mounted) setState(() => {_notes = data, _loading = false});
    } catch (_) {
      if (mounted) setState(() => {_loadErr = 'Gagal memuat catatan.', _loading = false});
    }
  }

  Future<void> _edit({AcademicNote? existing}) async {
    final draft = await showModalBottomSheet<_NoteDraft>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _NoteSheet(existing: existing),
    );
    if (draft == null || !mounted) return;
    if (existing == null) {
      await _repo.createNote(
        title: draft.title,
        content: draft.content,
        category: draft.category,
        isPinned: draft.isPinned,
      );
    } else {
      await _repo.updateNote(
        existing.copyWith(
          title: draft.title,
          content: draft.content,
          category: draft.category,
          isPinned: draft.isPinned,
        ),
      );
    }
    final data = await _repo.fetchNotes();
    if (mounted) setState(() => _notes = data);
  }

  Future<void> _togglePin(AcademicNote note) async {
    await _repo.updateNote(note.copyWith(isPinned: !note.isPinned));
    final data = await _repo.fetchNotes();
    if (mounted) setState(() => _notes = data);
  }

  Future<void> _delete(AcademicNote note) async {
    final cs = Theme.of(context).colorScheme;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Catatan?'),
        content: Text('Catatan "${note.title}" akan dihapus.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(
            key: const Key('confirm_delete_note_button'),
            style: FilledButton.styleFrom(backgroundColor: cs.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await _repo.deleteNote(note.id);
    if (mounted) setState(() => _notes = _notes.where((e) => e.id != note.id).toList());
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final list = _visible;

    return Scaffold(
      appBar: AppBar(title: const Text('Catatan Akademik')),
      floatingActionButton: _loading || _loadErr != null
          ? null
          : FloatingActionButton.extended(
              key: const Key('add_note_fab'),
              onPressed: () => _edit(),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Catatan Baru'),
            ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _loadErr != null
                ? Center(child: Text(_loadErr!))
                : Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: TextField(
                          key: const Key('notes_search_field'),
                          controller: _searchCtrl,
                          decoration: const InputDecoration(
                            hintText: 'Cari catatan...',
                            prefixIcon: Icon(Icons.search_rounded),
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (v) => setState(() => _query = v),
                        ),
                      ),
                      Expanded(
                        child: list.isEmpty
                            ? const Center(child: Text('Belum ada catatan.'))
                            : ListView.separated(
                                padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                                itemCount: list.length,
                                separatorBuilder: (_, __) => const SizedBox(height: 8),
                                itemBuilder: (_, i) {
                                  final n = list[i];
                                  return Card(
                                    child: ListTile(
                                      key: Key('note_card_${n.id}'),
                                      onTap: () => _edit(existing: n),
                                      title: Text(n.title),
                                      subtitle: Text(n.content),
                                      trailing: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton(
                                            key: Key('pin_note_${n.id}'),
                                            icon: Icon(
                                              n.isPinned
                                                  ? Icons.push_pin_rounded
                                                  : Icons.push_pin_outlined,
                                            ),
                                            onPressed: () => _togglePin(n),
                                          ),
                                          IconButton(
                                            key: Key('delete_note_${n.id}'),
                                            icon: Icon(Icons.delete_outline_rounded, color: cs.error),
                                            onPressed: () => _delete(n),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
      ),
    );
  }
}

class _NoteDraft {
  const _NoteDraft({
    required this.title,
    required this.content,
    required this.category,
    required this.isPinned,
  });
  final String title;
  final String content;
  final NoteCategory category;
  final bool isPinned;
}

class _NoteSheet extends StatefulWidget {
  const _NoteSheet({this.existing});
  final AcademicNote? existing;

  @override
  State<_NoteSheet> createState() => _NoteSheetState();
}

class _NoteSheetState extends State<_NoteSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _contentCtrl;
  late NoteCategory _category;
  late bool _pinned;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.existing?.title ?? '');
    _contentCtrl = TextEditingController(text: widget.existing?.content ?? '');
    _category = widget.existing?.category ?? NoteCategory.tugas;
    _pinned = widget.existing?.isPinned ?? false;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _contentCtrl.dispose();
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
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              key: const Key('note_title_field'),
              controller: _titleCtrl,
              decoration: const InputDecoration(labelText: 'Judul', border: OutlineInputBorder()),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Wajib diisi.' : null,
            ),
            const SizedBox(height: 10),
            TextFormField(
              key: const Key('note_content_field'),
              controller: _contentCtrl,
              decoration: const InputDecoration(labelText: 'Isi', border: OutlineInputBorder()),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Wajib diisi.' : null,
            ),
            CheckboxListTile(
              title: const Text('Sematkan'),
              value: _pinned,
              onChanged: (v) => setState(() => _pinned = v ?? false),
            ),
            FilledButton(
              key: const Key('save_note_button'),
              onPressed: () {
                if (!(_formKey.currentState?.validate() ?? false)) return;
                Navigator.pop(
                  context,
                  _NoteDraft(
                    title: _titleCtrl.text.trim(),
                    content: _contentCtrl.text.trim(),
                    category: _category,
                    isPinned: _pinned,
                  ),
                );
              },
              child: const Text('Simpan Catatan'),
            ),
          ],
        ),
      ),
    );
  }
}
