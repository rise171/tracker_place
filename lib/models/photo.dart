class Photo {
  final int id;
  final int placeId;
  final String url;
  final String caption;

  Photo({
    required this.id,
    required this.placeId,
    required this.url,
    required this.caption,
  });

  factory Photo.fromMap(Map<String, dynamic> map) {
    return Photo(
      id: map['id'] as int,
      placeId: map['place_id'] as int,
      url: map['url'] as String,
      caption: map['caption'] as String,
    );
  }
}