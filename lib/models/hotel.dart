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
    // Check if the data is nested in a 'data' field (JSONB from PostgreSQL)
    final Map<String, dynamic> data;
    if (json.containsKey('data') && json['data'] is Map<String, dynamic>) {
      // Data comes from PostgreSQL JSONB field
      data = json['data'];
      data['id'] = json['id']; // Include the main ID
    } else {
      // Data is flat (from API or other source)
      data = json;
    }

    return Hotel(
      id: data['id'] is int
          ? data['id']
          : int.tryParse(data['id'].toString()) ?? 0,
      name: data['name'] ?? '',
      location: data['location'] ?? '',
      pricePerMonth: (data['price_per_month'] as num?)?.toDouble() ?? 0.0,
      stars: data['stars'] is int
          ? data['stars']
          : int.tryParse(data['stars'].toString()) ?? 0,
      imageUrl: data['image_url'] ?? '',
      description: data['description'] ?? '',
      facilities: (data['facilities'] as List?)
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

  // Helper method to convert to JSONB format for database storage
  Map<String, dynamic> toDatabaseJson() => {
    'id': id,
    'data': {
      'name': name,
      'location': location,
      'price_per_month': pricePerMonth,
      'stars': stars,
      'image_url': imageUrl,
      'description': description,
      'facilities': facilities,
    },
  };

  @override
  String toString() {
    return 'Hotel(id: $id, name: $name, location: $location, price: $pricePerMonth, stars: $stars)';
  }
}