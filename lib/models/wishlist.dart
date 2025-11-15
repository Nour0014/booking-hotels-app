// controllers/wishlist_controller.dart
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class WishlistController extends ChangeNotifier {
  List<int> _wishlistIds = [];
  bool _isLoading = false;

  List<int> get wishlistIds => _wishlistIds;
  bool get isLoading => _isLoading;

  bool isLiked(int hotelId) => _wishlistIds.contains(hotelId);

  Future<void> fetchWishlist({int? userId}) async {
    if (userId == null) return;

    _isLoading = true;
    notifyListeners();

    try {
      final response = await http.get(
        Uri.parse('http://10.0.2.2:3000/api/wishlist?user_id=$userId'),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as List;
        _wishlistIds = data.map((item) => item['hotel_id'] as int).toList();
      }
    } catch (e) {
      debugPrint('Error fetching wishlist: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> toggleWishlist(int hotelId, {int? userId}) async {
    if (userId == null) return;

    try {
      if (isLiked(hotelId)) {
        // Remove from wishlist
        final response = await http.delete(
          Uri.parse('http://10.0.2.2:3000/api/wishlist'),
          headers: {'Content-Type': 'application/json'},
          body: json.encode({
            'user_id': userId,
            'hotel_id': hotelId,
          }),
        );

        if (response.statusCode == 200) {
          _wishlistIds.remove(hotelId);
        }
      } else {
        // Add to wishlist
        final response = await http.post(
          Uri.parse('http://10.0.2.2:3000/api/wishlist'),
          headers: {'Content-Type': 'application/json'},
          body: json.encode({
            'user_id': userId,
            'hotel_id': hotelId,
          }),
        );

        if (response.statusCode == 200 || response.statusCode == 201) {
          _wishlistIds.add(hotelId);
        }
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Error toggling wishlist: $e');
    }
  }
}