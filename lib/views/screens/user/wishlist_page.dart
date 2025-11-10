import 'dart:convert';
import 'package:flutter/material.dart';
import '../../../models/hotel.dart';
import '../../../core/constants/app_colors.dart';
import 'package:http/http.dart' as http;

class WishlistPage extends StatefulWidget {
  final int userId;
  const WishlistPage({super.key, required this.userId});

  @override
  State<WishlistPage> createState() => _WishlistPageState();
}

class _WishlistPageState extends State<WishlistPage> {
  List<Hotel> wishlistHotels = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchWishlist();
  }

  Future<void> fetchWishlist() async {
    try {
      final response = await http.get(Uri.parse(
          'http://10.0.2.2:3000/api/wishlist?user_id=${widget.userId}'));
      if (response.statusCode == 200) {
        final data = json.decode(response.body) as List;
        setState(() {
          wishlistHotels = data
              .map((j) => Hotel.fromJson(Map<String, dynamic>.from(j)))
              .toList();
          isLoading = false;
        });
      } else {
        debugPrint('❌ Failed to load wishlist: ${response.statusCode}');
        setState(() => isLoading = false);
      }
    } catch (e) {
      debugPrint('⚠️ Error: $e');
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: const Text("My Wishlist"),
          backgroundColor: AppColors.lightBlue),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : wishlistHotels.isEmpty
          ? const Center(child: Text("No hotels in your wishlist yet."))
          : ListView.builder(
        itemCount: wishlistHotels.length,
        itemBuilder: (context, i) {
          final h = wishlistHotels[i];
          return Card(
            margin: const EdgeInsets.all(10),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
            child: ListTile(
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: (h.imageUrl.isNotEmpty)
                    ? Image.asset(
                  h.imageUrl,
                  width: 60,
                  height: 60,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                  const Icon(Icons.broken_image, size: 60),
                )
                    : const Icon(Icons.image_not_supported, size: 60),

              ),
              title: Text(h.name,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold)),
              subtitle: Text(
                  "${h.location} - ${h.stars}⭐ - ${h.pricePerMonth} DT/night"),
            ),
          );
        },
      ),
    );
  }
}
