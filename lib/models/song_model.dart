class SongModel {
  final String id;
  final String title;
  final String artist;
  final String album;
  final String url; // Local path or Online URL
  final bool isLocal;
  final int durationMs;
  final String? albumArtUrl;
  final String lyrics;

  SongModel({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.url,
    required this.isLocal,
    required this.durationMs,
    this.albumArtUrl,
    required this.lyrics,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'artist': artist,
      'album': album,
      'url': url,
      'isLocal': isLocal,
      'durationMs': durationMs,
      'albumArtUrl': albumArtUrl,
      'lyrics': lyrics,
    };
  }

  factory SongModel.fromJson(Map<String, dynamic> json) {
    return SongModel(
      id: json['id'] as String,
      title: json['title'] as String,
      artist: json['artist'] as String,
      album: json['album'] as String,
      url: json['url'] as String,
      isLocal: json['isLocal'] as bool,
      durationMs: json['durationMs'] as int,
      albumArtUrl: json['albumArtUrl'] as String?,
      lyrics: json['lyrics'] as String? ?? 'No lyrics available.',
    );
  }

  SongModel copyWith({
    String? id,
    String? title,
    String? artist,
    String? album,
    String? url,
    bool? isLocal,
    int? durationMs,
    String? albumArtUrl,
    String? lyrics,
  }) {
    return SongModel(
      id: id ?? this.id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      url: url ?? this.url,
      isLocal: isLocal ?? this.isLocal,
      durationMs: durationMs ?? this.durationMs,
      albumArtUrl: albumArtUrl ?? this.albumArtUrl,
      lyrics: lyrics ?? this.lyrics,
    );
  }
}
