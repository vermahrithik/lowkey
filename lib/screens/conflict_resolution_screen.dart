import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/note.dart';
import '../providers/notes_provider.dart';
import '../services/api_service.dart';

class ConflictResolutionScreen extends ConsumerStatefulWidget {
  final Note conflictNote;

  const ConflictResolutionScreen({
    super.key,
    required this.conflictNote,
  });

  @override
  ConsumerState<ConflictResolutionScreen> createState() =>
      _ConflictResolutionScreenState();
}

class _ConflictResolutionScreenState
    extends ConsumerState<ConflictResolutionScreen> {
  Note? _remoteNote;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchRemote();
  }

  Future<void> _fetchRemote() async {
    try {
      final remote = await ApiService.fetchNoteById(widget.conflictNote.id);
      setState(() {
        _remoteNote = remote;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _keepLocal() async {
    await ref
        .read(notesProvider.notifier)
        .resolveConflictKeepLocal(widget.conflictNote);
    if (mounted) {
      _showSnack('✓ Kept your local version');
      Navigator.pop(context);
    }
  }

  Future<void> _keepRemote() async {
    if (_remoteNote == null) return;
    await ref
        .read(notesProvider.notifier)
        .resolveConflictKeepRemote(_remoteNote!);
    if (mounted) {
      _showSnack('✓ Accepted server version');
      Navigator.pop(context);
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F8),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Resolve Conflict',
          style: TextStyle(
            color: Color(0xFF1A1A2E),
            fontWeight: FontWeight.w700,
            fontSize: 20,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF1A1A2E)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? _ErrorView(error: _error!, onRetry: _fetchRemote)
          : _ConflictBody(
        local: widget.conflictNote,
        remote: _remoteNote,
        onKeepLocal: _keepLocal,
        onKeepRemote: _keepRemote,
      ),
    );
  }
}

// ── Sub-widgets ───────────────────────────────────────────────────────────────

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.error, required this.onRetry});
  final String error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded,
                size: 52, color: Color(0xFFEF4444)),
            const SizedBox(height: 16),
            const Text(
              'Could not fetch server version',
              style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                  color: Color(0xFF1A1A2E)),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4F46E5),
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConflictBody extends StatelessWidget {
  const _ConflictBody({
    required this.local,
    required this.remote,
    required this.onKeepLocal,
    required this.onKeepRemote,
  });

  final Note local;
  final Note? remote;
  final VoidCallback onKeepLocal;
  final VoidCallback onKeepRemote;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Explanation banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF3C7),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.warning_amber_rounded,
                    color: Color(0xFFD97706), size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'This note was edited both locally and on the server.',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF92400E),
                          fontSize: 13,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Choose which version to keep. The other version will be discarded.',
                        style: TextStyle(
                          color: Color(0xFF92400E),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Local version card
          _VersionCard(
            label: 'YOUR VERSION  (local)',
            labelColor: const Color(0xFF2563EB),
            labelBg: const Color(0xFFEFF6FF),
            note: local,
            actionLabel: 'Keep my version',
            actionColor: const Color(0xFF2563EB),
            onAction: onKeepLocal,
          ),

          const SizedBox(height: 14),

          // Divider with "vs"
          Row(
            children: const [
              Expanded(child: Divider()),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'vs',
                  style: TextStyle(
                    color: Color(0xFF9CA3AF),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Expanded(child: Divider()),
            ],
          ),

          const SizedBox(height: 14),

          // Remote version card
          remote == null
              ? _DeletedRemoteCard(onKeepLocal: onKeepLocal)
              : _VersionCard(
            label: 'SERVER VERSION  (remote)',
            labelColor: const Color(0xFF7C3AED),
            labelBg: const Color(0xFFF5F3FF),
            note: remote!,
            actionLabel: 'Accept server version',
            actionColor: const Color(0xFF7C3AED),
            onAction: onKeepRemote,
          ),

          const SizedBox(height: 30),
        ],
      ),
    );
  }
}

class _VersionCard extends StatelessWidget {
  const _VersionCard({
    required this.label,
    required this.labelColor,
    required this.labelBg,
    required this.note,
    required this.actionLabel,
    required this.actionColor,
    required this.onAction,
  });

  final String label;
  final Color labelColor;
  final Color labelBg;
  final Note note;
  final String actionLabel;
  final Color actionColor;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: labelColor.withOpacity(0.3), width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Label pill
            Container(
              padding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: labelBg,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: labelColor,
                  letterSpacing: 0.4,
                ),
              ),
            ),

            const SizedBox(height: 14),

            // Title
            Text(
              note.title.isEmpty ? '(No title)' : note.title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF111827),
              ),
            ),

            if (note.body.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                note.body,
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF4B5563),
                  height: 1.5,
                ),
              ),
            ],

            const SizedBox(height: 14),

            // Timestamp
            Row(
              children: [
                const Icon(Icons.access_time,
                    size: 13, color: Color(0xFF9CA3AF)),
                const SizedBox(width: 4),
                Text(
                  _formatDate(note.updatedAt),
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF9CA3AF),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // Action button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onAction,
                style: ElevatedButton.styleFrom(
                  backgroundColor: actionColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  actionLabel,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      return '${dt.day}/${dt.month}/${dt.year}  '
          '${dt.hour.toString().padLeft(2, '0')}:'
          '${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return iso;
    }
  }
}

class _DeletedRemoteCard extends StatelessWidget {
  const _DeletedRemoteCard({required this.onKeepLocal});
  final VoidCallback onKeepLocal;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: const Color(0xFFFEF2F2),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFFCA5A5), width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Icon(Icons.delete_forever_rounded,
                size: 36, color: Color(0xFFEF4444)),
            const SizedBox(height: 10),
            const Text(
              'This note no longer exists on the server.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Color(0xFF991B1B),
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'You can keep your local copy or it will be deleted.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Color(0xFFB91C1C)),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onKeepLocal,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  elevation: 0,
                ),
                child: const Text('Keep my local version'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}