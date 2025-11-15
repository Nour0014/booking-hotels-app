// lib/services/api_service.dart
import 'package:http/http.dart' as http;
import 'dart:convert';

class ApiService {
  static const String baseUrl = 'http://192.168.56.1:3000';

  static Future<dynamic> getJson(String url) async {
    try {
      print('🌐 GET Request: $url');
      final response = await http.get(Uri.parse(url));
      print('📡 GET Response: ${response.statusCode} - ${response.body}');

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        print('❌ GET Error: ${response.statusCode}');
        return {'error': 'HTTP ${response.statusCode}', 'message': response.body};
      }
    } catch (e) {
      print('❌ GET Exception: $e');
      return {'error': 'Network error', 'message': e.toString()};
    }
  }

  static Future<dynamic> postJson(String url, Map<String, dynamic> body) async {
    try {
      print('🌐 POST Request: $url');
      print('📦 POST Body: $body');
      final response = await http.post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );
      print('📡 POST Response: ${response.statusCode} - ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        print('❌ POST Error: ${response.statusCode}');
        return {'error': 'HTTP ${response.statusCode}', 'message': response.body};
      }
    } catch (e) {
      print('❌ POST Exception: $e');
      return {'error': 'Network error', 'message': e.toString()};
    }
  }

  static Future<dynamic> putJson(String url, Map<String, dynamic> body) async {
    try {
      print('🌐 PUT Request: $url');
      print('📦 PUT Body: $body');
      final response = await http.put(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );
      print('📡 PUT Response: ${response.statusCode} - ${response.body}');

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        print('❌ PUT Error: ${response.statusCode}');
        return {'error': 'HTTP ${response.statusCode}', 'message': response.body};
      }
    } catch (e) {
      print('❌ PUT Exception: $e');
      return {'error': 'Network error', 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> delete(String url) async {
    try {
      print('🌐 DELETE Request: $url');
      final response = await http.delete(Uri.parse(url));
      print('📡 DELETE Response: ${response.statusCode} - ${response.body}');

      if (response.statusCode == 200) {
        return {'success': true, 'data': jsonDecode(response.body)};
      } else {
        print('❌ DELETE Error: ${response.statusCode}');
        return {
          'success': false,
          'error': 'HTTP ${response.statusCode}',
          'message': response.body
        };
      }
    } catch (e) {
      print('❌ DELETE Exception: $e');
      return {
        'success': false,
        'error': 'Network error',
        'message': e.toString()
      };
    }
  }

  // Reservation-specific methods
  static Future<List<dynamic>?> getUserReservations(String userId) async {
    final response = await getJson('$baseUrl/api/reservations/$userId');

    if (response != null && response is! Map) {
      if (response is List) {
        return List<dynamic>.from(response);
      }
    } else if (response is Map) {
      if (response.containsKey('reservations')) {
        // Handle case where response is a map with a 'reservations' key
        return List<dynamic>.from(response['reservations']);
      } else if (response.containsKey('data')) {
        // Handle case where response is a map with a 'data' key
        return List<dynamic>.from(response['data']);
      }
    }

    print('❌ Failed to parse reservations response');
    return null;
  }

  static Future<Map<String, dynamic>?> updateReservation(String reservationId, Map<String, dynamic> updates) async {
    final response = await putJson('$baseUrl/api/reservations/$reservationId', updates);

    if (response is Map<String, dynamic>) {
      if (response.containsKey('error')) {
        print('❌ Update reservation failed: ${response['error']}');
        return null;
      }
      return response;
    }

    print('❌ Invalid response format for update reservation');
    return null;
  }

  static Future<bool> cancelReservation(String reservationId) async {
    final response = await delete('$baseUrl/api/reservations/$reservationId');

    if (response['success'] == true) {
      return true;
    } else {
      print('❌ Cancel reservation failed: ${response['error']}');
      return false;
    }
  }

  // Hotel methods
  static Future<List<dynamic>?> getHotels() async {
    final response = await getJson('$baseUrl/api/hotels');

    if (response != null && response is List) {
      return List<dynamic>.from(response);
    } else if (response is Map && response.containsKey('data')) {
      return List<dynamic>.from(response['data']);
    }

    return null;
  }

  static Future<Map<String, dynamic>?> getHotel(String hotelId) async {
    final response = await getJson('$baseUrl/api/hotels/$hotelId');
    return response is Map<String, dynamic> ? response : null;
  }

  // User methods
  static Future<Map<String, dynamic>?> login(String username, String password) async {
    final response = await postJson('$baseUrl/api/login', {
      'username': username,
      'password': password,
    });

    return response is Map<String, dynamic> ? response : null;
  }

  static Future<Map<String, dynamic>?> signup(String username, String email, String password) async {
    final response = await postJson('$baseUrl/api/signup', {
      'username': username,
      'email': email,
      'password': password,
    });

    return response is Map<String, dynamic> ? response : null;
  }

  // Wishlist methods
  static Future<List<dynamic>?> getWishlist(String userId) async {
    final response = await getJson('$baseUrl/api/wishlist?user_id=$userId');

    if (response != null && response is List) {
      return List<dynamic>.from(response);
    }

    return null;
  }

  static Future<Map<String, dynamic>?> addToWishlist(String userId, String hotelId) async {
    final response = await postJson('$baseUrl/api/wishlist', {
      'user_id': userId,
      'hotel_id': hotelId,
    });

    return response is Map<String, dynamic> ? response : null;
  }

  static Future<bool> removeFromWishlist(String userId, String hotelId) async {
    final response = await delete('$baseUrl/api/wishlist?user_id=$userId&hotel_id=$hotelId');
    return response['success'] == true;
  }
}