class Booking {
  final int? id;
  final int hotelId;
  final int userId;
  final DateTime checkInDate;
  final DateTime checkOutDate;
  final int guests;
  final int rooms;
  final double totalAmount;
  final String customerName;
  final String customerEmail;
  final String customerPhone;
  final String? specialRequests;
  final String status;
  final DateTime? createdAt;

  Booking({
    this.id,
    required this.hotelId,
    required this.userId,
    required this.checkInDate,
    required this.checkOutDate,
    required this.guests,
    required this.rooms,
    required this.totalAmount,
    required this.customerName,
    required this.customerEmail,
    required this.customerPhone,
    this.specialRequests,
    this.status = 'pending',
    this.createdAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'hotel_id': hotelId,
      'user_id': userId,
      'check_in_date': checkInDate.toIso8601String(),
      'check_out_date': checkOutDate.toIso8601String(),
      'guests': guests,
      'rooms': rooms,
      'total_amount': totalAmount,
      'customer_name': customerName,
      'customer_email': customerEmail,
      'customer_phone': customerPhone,
      'special_requests': specialRequests,
      'status': status,
    };
  }

  static Booking fromJson(Map<String, dynamic> json) {
    return Booking(
      id: json['id'],
      hotelId: json['hotel_id'],
      userId: json['user_id'],
      checkInDate: DateTime.parse(json['check_in_date']),
      checkOutDate: DateTime.parse(json['check_out_date']),
      guests: json['guests'],
      rooms: json['rooms'],
      totalAmount: (json['total_amount'] as num).toDouble(),
      customerName: json['customer_name'],
      customerEmail: json['customer_email'],
      customerPhone: json['customer_phone'],
      specialRequests: json['special_requests'],
      status: json['status'],
      createdAt: json['created_at'] != null ? DateTime.parse(json['created_at']) : null,
    );
  }
}