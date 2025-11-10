class Hotel {
  final int id;
  final String name;
  final String location;
  final double pricePerMonth;
  final int stars;
  final String imageUrl;
  final String description;
  final List<String> facilities;

  Hotel({
    required this.id,
    required this.name,
    required this.location,
    required this.pricePerMonth,
    required this.stars,
    required this.imageUrl,
    required this.description,
    required this.facilities,
  });

  factory Hotel.fromJson(Map<String, dynamic> json) {
    return Hotel(
      id: json['id'] is int
          ? json['id']
          : int.tryParse(json['id'].toString()) ?? 0,
      name: json['name'] ?? '',
      location: json['location'] ?? '',
      pricePerMonth: (json['price_per_month'] as num?)?.toDouble() ?? 0.0,
      stars: json['stars'] is int
          ? json['stars']
          : int.tryParse(json['stars'].toString()) ?? 0,
      imageUrl: json['image_url'] ?? '',
      description: json['description'] ?? '',
      facilities: (json['facilities'] as List?)
          ?.map((e) => e.toString())
          .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'location': location,
    'price_per_month': pricePerMonth,
    'stars': stars,
    'image_url': imageUrl,
    'description': description,
    'facilities': facilities,
  };
}
