/// Model ayat yang disimpan (bookmark) oleh user.
class SavedAyat {
  final int id;
  final int surahId;
  final int ayatNumber;
  final DateTime? createdAt;

  const SavedAyat({
    required this.id,
    required this.surahId,
    required this.ayatNumber,
    this.createdAt,
  });

  factory SavedAyat.fromJson(Map<String, dynamic> json) {
    return SavedAyat(
      id: (json['id'] as num?)?.toInt() ?? 0,
      surahId: (json['surah_id'] as num).toInt(),
      ayatNumber: (json['ayat_number'] as num).toInt(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }
}
