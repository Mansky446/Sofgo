/// Model Playlist surah milik user.
class Playlist {
  final int id;
  final int userId;
  final String name;
  final String? description;
  final String? coverUrl;
  final int itemCount;
  final DateTime? createdAt;

  const Playlist({
    required this.id,
    required this.userId,
    required this.name,
    this.description,
    this.coverUrl,
    this.itemCount = 0,
    this.createdAt,
  });

  Playlist copyWith({
    int? id,
    int? userId,
    String? name,
    String? description,
    String? coverUrl,
    int? itemCount,
    DateTime? createdAt,
  }) {
    return Playlist(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      description: description ?? this.description,
      coverUrl: coverUrl ?? this.coverUrl,
      itemCount: itemCount ?? this.itemCount,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory Playlist.fromJson(Map<String, dynamic> json) {
    return Playlist(
      id: (json['id'] as num).toInt(),
      userId: (json['user_id'] as num?)?.toInt() ?? 0,
      name: json['name'] as String,
      description: json['description']?.toString(),
      coverUrl: json['cover_url']?.toString(),
      itemCount: (json['item_count'] as num?)?.toInt() ?? 0,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }
}
