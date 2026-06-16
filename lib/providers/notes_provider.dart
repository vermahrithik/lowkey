import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../models/note.dart';
import '../services/database_service.dart';
import '../services/sync_service.dart';
import 'connectivity_provider.dart';

class NotesNotifier extends StateNotifier<List<Note>> {
  NotesNotifier(this._ref) : super([]) {
    loadNotes();
    _watchConnectivity();
  }

  final Ref _ref;

  // ── Connectivity auto-sync ────────────────────────────────────────────────

  void _watchConnectivity() {
    // Whenever we come back online, kick off a sync automatically.
    _ref.listen<bool>(connectivityProvider, (previous, current) {
      final cameOnline = previous == false && current == true;
      if (cameOnline) syncNotes();
    });
  }

  // ── Read ──────────────────────────────────────────────────────────────────

  Future<void> loadNotes() async {
    final notes = await DatabaseService.getAllNotes();
    state = notes;
  }

  // ── Create ────────────────────────────────────────────────────────────────

  Future<void> addNote(String title, String body) async {
    final note = Note(
      id: const Uuid().v4(),
      title: title.trim(),
      body: body.trim(),
      syncStatus: 'pending',
      updatedAt: DateTime.now().toIso8601String(),
      isDeleted: 0,
    );

    await DatabaseService.insertNote(note);
    await loadNotes();

    // Attempt immediate sync if online
    if (_ref.read(connectivityProvider)) syncNotes();
  }

  // ── Update ────────────────────────────────────────────────────────────────

  Future<void> editNote(String id, String title, String body) async {
    final existing = await DatabaseService.getNoteById(id);
    if (existing == null) return;

    final updated = existing.copyWith(
      title: title.trim(),
      body: body.trim(),
      syncStatus: 'pending',
      updatedAt: DateTime.now().toIso8601String(),
    );

    await DatabaseService.updateNote(updated);
    await loadNotes();

    if (_ref.read(connectivityProvider)) syncNotes();
  }

  // ── Delete ────────────────────────────────────────────────────────────────

  Future<void> deleteNote(String id) async {
    await DatabaseService.softDeleteNote(id);
    await loadNotes();

    if (_ref.read(connectivityProvider)) syncNotes();
  }

  // ── Sync ──────────────────────────────────────────────────────────────────

  bool _syncing = false;

  Future<SyncResult> syncNotes() async {
    if (_syncing) return const SyncResult(synced: 0, conflicts: 0, errors: []);
    _syncing = true;
    try {
      final result = await SyncService.syncAll();
      await loadNotes(); // Refresh state after sync
      return result;
    } finally {
      _syncing = false;
    }
  }

  // ── Conflict resolution ───────────────────────────────────────────────────

  Future<void> resolveConflictKeepLocal(Note local) async {
    await SyncService.resolveKeepLocal(local);
    await loadNotes();
  }

  Future<void> resolveConflictKeepRemote(Note remote) async {
    await SyncService.resolveKeepRemote(remote);
    await loadNotes();
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  List<Note> get conflictNotes =>
      state.where((n) => n.syncStatus == 'conflict').toList();

  bool get hasConflicts => conflictNotes.isNotEmpty;
}

final notesProvider = StateNotifierProvider<NotesNotifier, List<Note>>(
      (ref) => NotesNotifier(ref),
);