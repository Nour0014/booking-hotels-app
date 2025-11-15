import 'package:flutter/foundation.dart';

class WishlistController with ChangeNotifier {
  List<String> _wishlistIds = [];
  String? _userId;

  List<String> get wishlistIds => _wishlistIds;

  void setUserId(String userId) {
    _userId = userId;
    notifyListeners();
  }

  // Add these missing methods that home_page.dart is using:
  void fetchWishlist() {
    // Implement your wishlist fetching logic here
    // This could be from API, database, or local storage
    notifyListeners();
  }

  bool isLiked(String hotelId) {
    return _wishlistIds.contains(hotelId);
  }

  void toggleWishlist(String hotelId) {
    if (_wishlistIds.contains(hotelId)) {
      _wishlistIds.remove(hotelId);
    } else {
      _wishlistIds.add(hotelId);
    }
    notifyListeners();
  }

  // Your existing methods
  void addToWishlist(String hotelId) {
    if (!_wishlistIds.contains(hotelId)) {
      _wishlistIds.add(hotelId);
      notifyListeners();
    }
  }

  void removeFromWishlist(String hotelId) {
    _wishlistIds.remove(hotelId);
    notifyListeners();
  }
}