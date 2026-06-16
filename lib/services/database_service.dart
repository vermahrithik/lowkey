import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/note.dart';

class DatabaseService {
  static Database? _database;

  static Future<Database> getDB() async {
    if (_database != null) return _database!;

    final dbPath = await getDatabasesPath();

    _database = await openDatabase(
      join(dbPath, 'notes.db'),
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE notes(
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            body TEXT NOT NULL,
            syncStatus TEXT NOT NULL DEFAULT 'pending',
            updatedAt TEXT NOT NULL,
            isDeleted INTEGER NOT NULL DEFAULT 0
          )
        ''');
      },
    );

    return _database!;
  }

  // ── Read ──────────────────────────────────────────────────────────────────

  /// Returns all non-deleted notes.
  static Future<List<Note>> getAllNotes() async {
    final db = await getDB();
    final rows = await db.query(
      'notes',
      where: 'isDeleted = ?',
      whereArgs: [0],
      orderBy: 'updatedAt DESC',
    );
    return rows.map(Note.fromMap).toList();
  }

  /// Returns every row including soft-deleted — used during sync.
  static Future<List<Note>> getAllNotesIncludingDeleted() async {
    final db = await getDB();
    final rows = await db.query('notes', orderBy: 'updatedAt DESC');
    return rows.map(Note.fromMap).toList();
  }

  /// Returns notes whose syncStatus is 'pending' (create / edit / delete
  /// that haven't been pushed to the server yet).
  static Future<List<Note>> getPendingNotes() async {
    final db = await getDB();
    final rows = await db.query(
      'notes',
      where: 'syncStatus = ?',
      whereArgs: ['pending'],
    );
    return rows.map(Note.fromMap).toList();
  }

  static Future<Note?> getNoteById(String id) async {
    final db = await getDB();
    final rows = await db.query('notes', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return Note.fromMap(rows.first);
  }

  // ── Write ─────────────────────────────────────────────────────────────────

  static Future<void> insertNote(Note note) async {
    final db = await getDB();
    await db.insert(
      'notes',
      note.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  static Future<void> updateNote(Note note) async {
    final db = await getDB();
    await db.update(
      'notes',
      note.toMap(),
      where: 'id = ?',
      whereArgs: [note.id],
    );
  }

  /// Soft-delete: marks isDeleted = 1 and syncStatus = 'pending'
  /// so the sync service will propagate the deletion.
  static Future<void> softDeleteNote(String id) async {
    final db = await getDB();
    await db.update(
      'notes',
      {
        'isDeleted': 1,
        'syncStatus': 'pending',
        'updatedAt': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Hard-delete: removes the row entirely. Used only after the server has
  /// acknowledged a deletion.
  static Future<void> hardDeleteNote(String id) async {
    final db = await getDB();
    await db.delete('notes', where: 'id = ?', whereArgs: [id]);
  }

  static Future<void> markSynced(String id) async {
    final db = await getDB();
    await db.update(
      'notes',
      {'syncStatus': 'synced'},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  static Future<void> markConflict(String id) async {
    final db = await getDB();
    await db.update(
      'notes',
      {'syncStatus': 'conflict'},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}