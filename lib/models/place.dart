class Place {
  final int id;
  final String title;
  final String description;
  final String address;
  final String category;
  final double? latitude;
  final double? longitude;
  final bool isFavorite;
  final DateTime visitDate;
  final DateTime createdAt;
  final DateTime updatedAt;

  Place({
    required this.id,
    required this.title,
    required this.description,
    required this.address,
    required this.category,
    required this.latitude,
    required this.longitude,
    required this.isFavorite,
    required this.visitDate,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Place.fromMap(Map<String, dynamic> map) {
    return Place(
      id: map['id'] as int,
      title: map['name'] as String,
      description: map['description'] as String,
      address: map['address'] as String,
      category: map['category'] as String,
      latitude: (map['latitude'] as num).toDouble(),
      longitude: (map['longitude'] as num).toDouble(),
      isFavorite: map['is_favorite'] as bool,
      visitDate: DateTime.parse(map['visit_date'] as String),
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'])
          : DateTime.now(),
      updatedAt: map['updated_at'] != null
          ? DateTime.parse(map['updated_at'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': title,
      'description': description,
      'address': address,
      'category': category,
      'latitude': latitude,
      'longitude': longitude,
      'is_favorite': isFavorite,
      'visit_date': visitDate.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  Place copyWith({
    int? id,
    String? title,
    String? description,
    String? address,
    String? category,
    double? latitude,
    double? longitude,
    bool? isFavorite,
    DateTime? visitDate,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Place(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      address: address ?? this.address,
      category: category ?? this.category,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      isFavorite: isFavorite ?? this.isFavorite,
      visitDate: visitDate ?? this.visitDate,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
