class Song {
  final int songNumber;
  final String title;
  final String pallavi;
  final List<String> charanam;

  Song({
    required this.songNumber,
    required this.title,
    required this.pallavi,
    required this.charanam,
  });

  factory Song.fromSqlite(Map<String, dynamic> map, List<String> charanamList) {
    return Song(
      songNumber: map['song_number'] as int? ?? 0,
      title: map['title'] as String? ?? '',
      pallavi: map['pallavi'] as String? ?? '',
      charanam: charanamList.isEmpty ? ['No verses available'] : charanamList,
    );
  }

  Map<String, dynamic> toJsonForSqlite() {
    return {
      'song_number': songNumber,
      'title': title,
      'pallavi': pallavi,
    };
  }
}