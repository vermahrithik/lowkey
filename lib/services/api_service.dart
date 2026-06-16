import 'package:dio/dio.dart';
import '../models/note.dart';

const String _base = 'https://6a316f7e7bc5e1c61265bfac.mockapi.io/notes';  // ← tera URL yahan

class ApiService {
  ApiService._();

  static final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      headers: {'Content-Type': 'application/json'},
    ),
  );

  static Future<List<Note>> fetchAllNotes() async {
    final response = await _dio.get(_base);
    final List<dynamic> data = response.data as List<dynamic>;
    return data
        .map((e) => Note.fromApiMap(e as Map<String, dynamic>))
        .toList();
  }

  static Future<Note> createNote(Note note) async {
    final response = await _dio.post(_base, data: note.toApiMap());
    return Note.fromApiMap(response.data as Map<String, dynamic>);
  }

  static Future<Note> updateNote(Note note) async {
    // MockAPI ke id se update karne ki zarurat nahi — noteId se fetch karke uska id use karo
    final serverNote = await _getServerNoteByUuid(note.id);
    if (serverNote == null) {
      // Server pe exist nahi karta — create karo
      return await createNote(note);
    }
    final response = await _dio.put(
      '$_base/${serverNote['serverId']}',
      data: note.toApiMap(),
    );
    return Note.fromApiMap(response.data as Map<String, dynamic>);
  }

  static Future<void> deleteNote(String id) async {
    final serverNote = await _getServerNoteByUuid(id);
    if (serverNote == null) return; // Already deleted on server
    await _dio.delete('$_base/${serverNote['serverId']}');
  }

  static Future<Note?> fetchNoteById(String id) async {
    try {
      final response = await _dio.get(_base);
      final List<dynamic> data = response.data as List<dynamic>;
      final all = data.map((e) => Note.fromApiMap(e as Map<String, dynamic>)).toList();
      try {
        return all.firstWhere((n) => n.id == id);
      } catch (_) {
        return null;
      }
    } catch (e) {
      return null;
    }
  }

  /// Internal helper — MockAPI ka actual integer id return karta hai UUID se match karke
  static Future<Map<String, dynamic>?> _getServerNoteByUuid(String uuid) async {
    try {
      final response = await _dio.get(_base);
      final List<dynamic> data = response.data as List<dynamic>;
      for (final item in data) {
        final map = item as Map<String, dynamic>;
        if (map['noteId'] == uuid) {
          return {
            'serverId': map['id'].toString(),
            'data': map,
          };
        }
      }
      return null;
    } catch (e) {
      return null;
    }
  }
}