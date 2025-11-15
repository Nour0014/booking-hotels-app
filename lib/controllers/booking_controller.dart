import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models/booking.dart';
import '../models/hotel.dart';

class BookingController extends ChangeNotifier {
  bool _isLoading = false;
  String? _error;

  bool get isLoading => _isLoading;
  String? get error => _error;

  // Calculate total amount
  double calculateTotalAmount({
    required double pricePerNight,
    required DateTime checkInDate,
    required DateTime checkOutDate,
    required int rooms,
    double tax = 30.0,
  }) {
    final nights = checkOutDate.difference(checkInDate).inDays;
    if (nights > 0) {
      return (pricePerNight * nights * rooms) + tax;
    }
    return 0.0;
  }

  // Validate booking form
  String? validateForm({
    required DateTime? checkInDate,
    required DateTime? checkOutDate,
    required String guests,
    required String rooms,
    required String name,
    required String email,
    required String phone,
  }) {
    if (checkInDate == null) return 'Please select check-in date';
    if (checkOutDate == null) return 'Please select check-out date';
    if (checkOutDate.isBefore(checkInDate) || checkOutDate.isAtSameMomentAs(checkInDate)) {
      return 'Check-out date must be after check-in date';
    }
    if (guests.isEmpty) return 'Please enter number of guests';
    if (int.tryParse(guests) == null || int.parse(guests) < 1) {
      return 'Please enter valid number of guests';
    }
    if (rooms.isEmpty) return 'Please enter number of rooms';
    if (int.tryParse(rooms) == null || int.parse(rooms) < 1) {
      return 'Please enter valid number of rooms';
    }
    if (name.isEmpty) return 'Please enter your full name';
    if (email.isEmpty) return 'Please enter your email';
    if (!email.contains('@')) return 'Please enter a valid email';
    if (phone.isEmpty) return 'Please enter your phone number';

    return null;
  }

  // Submit booking to API
  Future<Booking?> submitBooking({
    required int hotelId,
    required int userId,
    required DateTime checkInDate,
    required DateTime checkOutDate,
    required int guests,
    required int rooms,
    required double totalAmount,
    required String customerName,
    required String customerEmail,
    required String customerPhone,
    String? specialRequests,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await http.post(
        Uri.parse('http://10.0.2.2:3000/api/bookings'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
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
          'status': 'confirmed',
        }),
      );

      _isLoading = false;

      if (response.statusCode == 201) {
        final data = json.decode(response.body);
        notifyListeners();
        return Booking.fromJson(data);
      } else {
        _error = 'Failed to create booking: ${response.statusCode}';
        notifyListeners();
        return null;
      }
    } catch (e) {
      _isLoading = false;
      _error = 'Error creating booking: $e';
      notifyListeners();
      return null;
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}