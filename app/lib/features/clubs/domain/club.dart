class Club {
  const Club({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    this.isPrivate = true,
  });

  final String id;
  final String name;
  final String description;
  final String category;
  final bool isPrivate;

  factory Club.fromJson(Map<String, dynamic> json) => Club(
    id: json['_id'] as String,
    name: json['name'] as String,
    description: json['description'] as String,
    category: json['category'] as String,
    isPrivate: json['isPrivate'] as bool? ?? true,
  );

  Map<String, dynamic> toJson() => {
    '_id': id,
    'name': name,
    'description': description,
    'category': category,
    'isPrivate': isPrivate,
  };
}
