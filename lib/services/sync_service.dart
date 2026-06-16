import '../models/note.dart';
import 'api_service.dart';
import 'database_service.dart';

/// Result of a sync attempt.
class SyncResult {
  final int synced;
  final int conflicts;
  final List<String> errors;

  const SyncResult({
    required this.synced,
    required this.conflicts,
    required this.errors,
  });

  bool get hasConflicts => conflicts > 0;
  bool get hasErrors => errors.isNotEmpty;
}

/// Holds both versions of a conflicting note so the UI can let the user choose.
class ConflictPair {
  final Note local;
  final Note remote;

  const ConflictPair({required this.local, required this.remote});
}

class SyncService {
  SyncService._();

  // ── Conflict detection ────────────────────────────────────────────────────

  /// Two notes conflict when both have been modified after the last sync
  /// point. We detect this by comparing `updatedAt` timestamps:
  ///   - If remote.updatedAt > local.updatedAt  →  remote is newer  (no conflict)
  ///   - If local is still 'pending' AND remote has a *different* updatedAt
  ///     from what we last synced  →  true conflict (both sides changed).
  ///
  /// In practice the simplest safe rule for an assignment is:
  ///   conflict = local.syncStatus == 'pending' && remoteNote exists && timestamps differ
  static bool _isConflict(Note local, Note remote) {
    if (local.syncStatus != 'pending') return false;
    return local.updatedAt != remote.updatedAt;
  }

  // ── Full sync ─────────────────────────────────────────────────────────────

  static Future<SyncResult> syncAll() async {
    int synced = 0;
    int conflicts = 0;
    final List<String> errors = [];

    try {
      // 1. Push all pending local changes
      final pending = await DatabaseService.getPendingNotes();

      for (final local in pending) {
        try {
          if (local.isDeleted == 1) {
            // Propagate deletion
            await _pushDelete(local);
            synced++;
          } else {
            // Check whether this note already exists on the server
            final remote = await ApiService.fetchNoteById(local.id);

            if (remote == null) {
              // New note — create on server
              await ApiService.createNote(local);
              await DatabaseService.markSynced(local.id);
              synced++;
            } else if (_isConflict(local, remote)) {
              // Both sides changed → mark conflict, do NOT overwrite either
              await DatabaseService.markConflict(local.id);
              conflicts++;
            } else {
              // Local is ahead of server → push our version
              await ApiService.updateNote(local);
              await DatabaseService.markSynced(local.id);
              synced++;
            }
          }
        } catch (e) {
          errors.add('Push failed for ${local.id}: $e');
        }
      }

      // 2. Pull fresh server state and merge into local DB
      final remoteNotes = await ApiService.fetchAllNotes();

      for (final remote in remoteNotes) {
        final local = await DatabaseService.getNoteById(remote.id);

        if (local == null) {
          // New note from server that we don't have locally
          await DatabaseService.insertNote(remote);
          synced++;
        } else if (local.syncStatus == 'synced' &&
            remote.updatedAt != local.updatedAt) {
          // Server is ahead, no local changes — safe to overwrite
          await DatabaseService.updateNote(remote);
          synced++;
        }
        // 'pending' + remote exists already handled in step 1
        // 'conflict' notes are untouched here
      }
    } catch (e) {
      errors.add('Sync aborted: $e');
    }

    return SyncResult(
      synced: synced,
      conflicts: conflicts,
      errors: errors,
    );
  }

  static Future<void> _pushDelete(Note local) async {
    try {
      await ApiService.deleteNote(local.id);
    } on Exception {
      // 404 means already deleted on server — fine
    }
    await DatabaseService.hardDeleteNote(local.id);
  }

  // ── Conflict resolution ───────────────────────────────────────────────────

  /// User chose to keep the LOCAL version.
  static Future<void> resolveKeepLocal(Note local) async {
    await ApiService.updateNote(
      local.copyWith(syncStatus: 'synced'),
    );
    await DatabaseService.updateNote(
      local.copyWith(syncStatus: 'synced'),
    );
  }

  /// User chose to accept the REMOTE version.
  static Future<void> resolveKeepRemote(Note remote) async {
    await DatabaseService.updateNote(
      remote.copyWith(syncStatus: 'synced'),
    );
  }
}