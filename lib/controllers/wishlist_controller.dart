import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../models/hotel.dart';

class WishlistController with ChangeNotifier {
  final int userId;
  WishlistController({required this.userId});

  final String baseUrl = 'http://10.0.2.2:3000/api/wishlist';
  List<Hotel> _wishlistHotels = [];
  bool isLoading = false;

  List<Hotel> get wishlistHotels => _wishlistHotels;

  bool isLiked(int hotelId) => _wishlistHotels.any((h) => h.id == hotelId);

  // ✅ Fetch wishlist
  Future<void> fetchWishlist() async {
    isLoading = true;
    notifyListeners();

    try {
      final res = await http.get(Uri.parse('$baseUrl?user_id=$userId'));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as List;
        debugPrint(json.encode(data));

        _wishlistHotels = data
            .map((j) => Hotel.fromJson(Map<String, dynamic>.from(j)))
            .toList();
      } else {
        debugPrint('❌ Failed to load wishlist: ${res.statusCode}');
        _wishlistHotels = [];
      }
    } catch (e) {
      debugPrint('⚠️ Error fetching wishlist: $e');
      _wishlistHotels = [];
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  // ✅ Toggle wishlist (add/remove)
  Future<void> toggleWishlist(int hotelId) async {
    if (isLiked(hotelId)) {
      await _removeFromWishlist(hotelId);
    } else {
      await _addToWishlist(hotelId);
    }
    await fetchWishlist(); // 🔁 refresh after change
  }

  // Internal methods
  Future<void> _addToWishlist(int hotelId) async {
    try {
      final res = await http.post(
        Uri.parse(baseUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'user_id': userId, 'hotel_id': hotelId}),
      );

      if (res.statusCode == 201 || res.statusCode == 200) {
        debugPrint('✅ Hotel added to wishlist');
      } else if (res.statusCode == 409) {
        debugPrint('⚠️ Hotel already in wishlist');
      } else {
        debugPrint('❌ Failed to add to wishlist: ${res.statusCode}');
      }
    } catch (e) {
      debugPrint('⚠️ Error adding: $e');
    }
  }

  Future<void> _removeFromWishlist(int hotelId) async {
    try {
      final res = await http.delete(
        Uri.parse('$baseUrl?user_id=$userId&hotel_id=$hotelId'),
      );
      if (res.statusCode == 200) {
        debugPrint('✅ Hotel removed from wishlist');
      } else {
        debugPrint('❌ Failed to remove: ${res.statusCode}');
      }
    } catch (e) {
      debugPrint('⚠️ Error removing: $e');
    }
  }
}
