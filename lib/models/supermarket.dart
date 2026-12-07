class Supermarket {
  final String id;
  final String name;
  final String location;
  final int colorValue;

  Supermarket({
    required this.id,
    required this.name,
    this.location = '',
    this.colorValue = 0xFF1976D2,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'location': location,
        'colorValue': colorValue,
      };

  factory Supermarket.fromJson(Map<String, dynamic> json) => Supermarket(
        id: json['id'] as String,
        name: json['name'] as String,
        location: (json['location'] as String?) ?? '',
        colorValue: (json['colorValue'] as int?) ?? 0xFF1976D2,
      );
}
