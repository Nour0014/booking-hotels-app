import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../../controllers/wishlist_controller.dart';
import '../../../models/hotel.dart';
import '../hotel_detail_page.dart';
import 'booking_form_screen.dart';

class WishlistPage extends StatefulWidget {
  final String userId;

  const WishlistPage({super.key, required this.userId});

  @override
  State<WishlistPage> createState() => _WishlistPageState();
}

class _WishlistPageState extends State<WishlistPage> {
  List<Hotel> _wishlistHotels = [];
  bool _isLoading = true;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _fetchWishlistHotels();
  }

  Future<void> _fetchWishlistHotels() async {
    try {
      print('🔄 Fetching wishlist for user: ${widget.userId}');

      final response = await http.get(
        Uri.parse('http://192.168.56.1:3000/api/wishlist?user_id=${widget.userId}'),
      ).timeout(Duration(seconds: 10));

      print('📡 Wishlist response status: ${response.statusCode}');
      print('📡 Wishlist response body: ${response.body}');

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);

        setState(() {
          _wishlistHotels = data.map((item) => Hotel.fromJson(item)).toList();
          _isLoading = false;
          _errorMessage = '';
        });

        print('✅ Loaded ${_wishlistHotels.length} wishlist hotels');
      } else {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Failed to load wishlist: ${response.statusCode}';
        });
        print('❌ Failed to load wishlist: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Wishlist fetch error: $e');
      setState(() {
        _isLoading = false;
        _errorMessage = 'Network error: $e';
      });
    }
  }

  Future<void> _removeFromWishlist(int hotelId) async {
    try {
      print('🗑️ Removing hotel $hotelId from wishlist');

      final response = await http.delete(
        Uri.parse('http://192.168.56.1:3000/api/wishlist?user_id=${widget.userId}&hotel_id=$hotelId'),
      ).timeout(Duration(seconds: 10));

      print('📡 Remove response: ${response.statusCode} - ${response.body}');

      if (response.statusCode == 200) {
        print('✅ Successfully removed hotel $hotelId from wishlist');
        // Refresh the list
        _fetchWishlistHotels();

        // Also update the WishlistController
        final wishlistController = Provider.of<WishlistController>(context, listen: false);
        wishlistController.removeFromWishlist(hotelId.toString());

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Removed from wishlist'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to remove from wishlist'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      print('❌ Remove from wishlist error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Network error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Wishlist'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage.isNotEmpty
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              _errorMessage,
              style: TextStyle(fontSize: 16, color: Colors.red),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: _fetchWishlistHotels,
              child: Text('Retry'),
            ),
          ],
        ),
      )
          : _wishlistHotels.isEmpty
          ? const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.favorite_border,
              size: 64,
              color: Colors.grey,
            ),
            SizedBox(height: 16),
            Text(
              'No hotels in your wishlist',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            SizedBox(height: 8),
            Text(
              'Tap the heart icon on hotels to add them',
              style: TextStyle(fontSize: 14, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      )
          : RefreshIndicator(
        onRefresh: _fetchWishlistHotels,
        child: ListView.builder(
          padding: EdgeInsets.all(16),
          itemCount: _wishlistHotels.length,
          itemBuilder: (context, index) {
            final hotel = _wishlistHotels[index];
            final isNetworkImage = hotel.imageUrl.startsWith('http');

            return Card(
              elevation: 2,
              margin: EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
                        child: isNetworkImage
                            ? Image.network(
                          hotel.imageUrl,
                          height: 180,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            color: Colors.grey[200],
                            height: 180,
                            child: Icon(Icons.broken_image, size: 50),
                          ),
                        )
                            : Image.asset(
                          hotel.imageUrl,
                          height: 180,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            color: Colors.grey[200],
                            height: 180,
                            child: Icon(Icons.hotel, size: 50),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: IconButton(
                            icon: Icon(Icons.favorite, color: Colors.red, size: 22),
                            onPressed: () => _removeFromWishlist(hotel.id),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          hotel.name,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          hotel.location,
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                        SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${hotel.stars} ⭐',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            Text(
                              '${hotel.pricePerMonth} DT/night',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.blue,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => BookingFormScreen(hotel: hotel),
                                    ),
                                  );
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blue,
                                ),
                                child: Text('Book Now'),
                              ),
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => DetailPage(hotelId: hotel.id),
                                    ),
                                  );
                                },
                                child: Text('Details'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}