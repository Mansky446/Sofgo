/// Model ringkasan surah beserta metadata tempat turun dan arti nama surah.
class SurahPrev {
  int id;
  int no;
  String name;
  String arabName;
  int ayatCount;
  String? from;
  String? meaning;

  SurahPrev(
    this.id,
    this.no,
    this.name,
    this.arabName,
    this.ayatCount, {
    this.from,
    this.meaning,
  });

  factory SurahPrev.fromJson(Map<String, dynamic> json) {
    return SurahPrev(
      (json['id'] as num).toInt(),
      (json['no'] as num).toInt(),
      json['name'] as String,
      json['arabName'] as String,
      (json['ayatCount'] as num).toInt(),
      from: json['from']?.toString(),
      meaning: json['meaning']?.toString(),
    );
  }

  /// Format subjudul informatif ala Spotify, misal: "Pembukaan • Mekah • 7 ayat".
  String get subtitleText {
    final parts = <String>[
      if (meaning != null && meaning!.trim().isNotEmpty) meaning!.trim(),
      if (from != null && from!.trim().isNotEmpty) from!.trim(),
      '$ayatCount ayat',
    ];
    return parts.join(' • ');
  }
}
