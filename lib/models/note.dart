class Note {
  final String id;
  final String title;
  final String body;
  final String syncStatus; // 'pending' | 'synced' | 'conflict'
  final String updatedAt;
  final int isDeleted; // 0 = active, 1 = soft-deleted

  Note({
    required this.id,
    required this.title,
    required this.body,
    required this.syncStatus,
    required this.updatedAt,
    required this.isDeleted,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'body': body,
      'syncStatus': syncStatus,
      'updatedAt': updatedAt,
      'isDeleted': isDeleted,
    };
  }

  /// Serialise for the remote API (exclude local-only fields if needed)
  // Map<String, dynamic> toApiMap() {
  //   return {
  //     'id': id,
  //     'title': title,
  //     'body': body,
  //     'updatedAt': updatedAt,
  //     'isDeleted': isDeleted,
  //   };
  // }
  Map<String, dynamic> toApiMap() {
    return {
      'noteId': id,
      'title': title,
      'body': body,
      'updatedAt': updatedAt,
      'isDeleted': isDeleted,
    };
  }

  factory Note.fromMap(Map<String, dynamic> map) {
    return Note(
      id: map['id'] as String,
      title: map['title'] as String,
      body: map['body'] as String,
      syncStatus: map['syncStatus'] as String? ?? 'pending',
      updatedAt: map['updatedAt'] as String,
      isDeleted: map['isDeleted'] as int? ?? 0,
    );
  }

  /// Parse a note coming from the remote API (no syncStatus field there)
  // factory Note.fromApiMap(Map<String, dynamic> map) {
  //   return Note(
  //     id: map['id'] as String,
  //     title: map['title'] as String,
  //     body: map['body'] as String,
  //     syncStatus: 'synced',
  //     updatedAt: map['updatedAt'] as String,
  //     isDeleted: (map['isDeleted'] as int?) ?? 0,
  //   );
  // }
  factory Note.fromApiMap(Map<String, dynamic> map) {
    return Note(
      id: map['noteId'] as String? ?? map['id'].toString(),
      title: map['title'] as String? ?? '',
      body: map['body'] as String? ?? '',
      syncStatus: 'synced',
      updatedAt: map['updatedAt'] as String? ?? DateTime.now().toIso8601String(),
      isDeleted: (map['isDeleted'] as int?) ?? 0,
    );
  }


  Note copyWith({
    String? title,
    String? body,
    String? syncStatus,
    String? updatedAt,
    int? isDeleted,
  }) {
    return Note(
      id: id,
      title: title ?? this.title,
      body: body ?? this.body,
      syncStatus: syncStatus ?? this.syncStatus,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  @override
  String toString() =>
      'Note(id: $id, title: $title, syncStatus: $syncStatus, isDeleted: $isDeleted)';
}