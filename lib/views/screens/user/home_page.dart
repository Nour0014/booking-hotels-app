import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../../controllers/hotel_controller.dart';
import '../../../controllers/wishlist_controller.dart';
import '../../../models/hotel.dart';
import '../../../models/user.dart';
import '../hotel_detail_page.dart';
import 'booking_form_screen.dart';
import 'wishlist_page.dart';
import 'reservation_history_page.dart'; // Add this import

class HomePage extends StatefulWidget {
  final User user;
  const HomePage({super.key, required this.user});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _initializeWishlist();
  }

  void _initializeWishlist() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final wishlistController = Provider.of<WishlistController>(context, listen: false);
      wishlistController.setUserId(widget.user.id);
      wishlistController.fetchWishlist();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<HotelController, WishlistController>(
      builder: (context, hotelController, wishlistController, _) {
        final hotels = filteredHotels(hotelController.hotels);

        return Scaffold(
          backgroundColor: Colors.grey[100],
          appBar: AppBar(
            elevation: 0,
            backgroundColor: Colors.white,
            title: const Text(
              "Explore Hotels",
              style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.bold,
              ),
            ),
            actions: [
              // History Button
              IconButton(
                icon: const Icon(Icons.history, color: Colors.blue),
                onPressed: _navigateToHistory,
                tooltip: 'Booking History',
              ),
              // Wishlist Button
              IconButton(
                icon: const Icon(Icons.favorite, color: Colors.redAccent),
                onPressed: _navigateToWishlist,
                tooltip: 'Wishlist',
              ),
            ],
          ),
          body: hotelController.isLoading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 10,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: (value) =>
                      setState(() => searchQuery = value.trim()),
                  decoration: InputDecoration(
                    hintText: 'Search hotels by name...',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                if (hotels.isEmpty)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(20.0),
                      child: Text(
                        'No hotels found',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey,
                        ),
                      ),
                    ),
                  )
                else
                  Column(
                    children: hotels
                        .map((hotel) => hotelCard(
                      hotel,
                      wishlistController,
                    ))
                        .toList(),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  List<Hotel> filteredHotels(List<Hotel> hotels) {
    return hotels
        .where((hotel) =>
        hotel.name.toLowerCase().contains(searchQuery.toLowerCase()))
        .toList();
  }

  Widget hotelCard(Hotel hotel, WishlistController wishlistController) {
    final isLiked = wishlistController.isLiked(hotel.id.toString());
    final isNetworkImage = hotel.imageUrl.startsWith('http');

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 6,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius:
                const BorderRadius.vertical(top: Radius.circular(16)),
                child: isNetworkImage
                    ? Image.network(
                  hotel.imageUrl,
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: Colors.grey[200],
                    height: 180,
                    child: const Icon(Icons.broken_image),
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
                    child: const Icon(
                      Icons.hotel,
                      size: 50,
                      color: Colors.grey,
                    ),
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
                    icon: Icon(
                      isLiked ? Icons.favorite : Icons.favorite_border,
                      color: isLiked ? Colors.red : Colors.white,
                      size: 22,
                    ),
                    onPressed: () => _safeToggleWishlist(
                        wishlistController, hotel.id),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hotel.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  "${hotel.location} - ${hotel.stars}⭐ - ${hotel.pricePerMonth} DT/night",
                  style: const TextStyle(
                    color: Colors.black54,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          _navigateToBooking(hotel);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.cyan,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          'Book Now',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          _navigateToDetails(hotel);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.grey[300],
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          'Details',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.black87,
                          ),
                        ),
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
  }

  // Navigation methods
  void _navigateToHistory() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const ReservationHistoryPage(),
      ),
    );
  }

  void _navigateToWishlist() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => WishlistPage(userId: widget.user.id),
      ),
    );
  }

  void _navigateToBooking(Hotel hotel) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BookingFormScreen(hotel: hotel),
      ),
    );
  }

  void _navigateToDetails(Hotel hotel) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DetailPage(hotelId: hotel.id),
      ),
    );
  }

  void _safeToggleWishlist(WishlistController controller, int hotelId) async {
    try {
      print('❤️ Toggling wishlist for hotel: $hotelId');

      // Toggle local state first
      controller.toggleWishlist(hotelId.toString());

      // Sync with backend
      final isLiked = controller.isLiked(hotelId.toString());

      if (isLiked) {
        // Add to backend
        final response = await http.post(
          Uri.parse('http://192.168.56.1:3000/api/wishlist'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'user_id': widget.user.id,
            'hotel_id': hotelId,
          }),
        ).timeout(const Duration(seconds: 10));

        print('📡 Add to wishlist response: ${response.statusCode} - ${response.body}');

        if (response.statusCode == 201) {
          print('✅ Added to backend wishlist');
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Added to wishlist!'),
              backgroundColor: Colors.green,
            ),
          );
        } else {
          // Revert local state if backend failed
          controller.toggleWishlist(hotelId.toString());
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to add to wishlist'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } else {
        // Remove from backend
        final response = await http.delete(
          Uri.parse('http://192.168.56.1:3000/api/wishlist?user_id=${widget.user.id}&hotel_id=$hotelId'),
        ).timeout(const Duration(seconds: 10));

        print('📡 Remove from wishlist response: ${response.statusCode} - ${response.body}');

        if (response.statusCode == 200) {
          print('✅ Removed from backend wishlist');
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Removed from wishlist'),
              backgroundColor: Colors.orange,
            ),
          );
        } else {
          // Revert local state if backend failed
          controller.toggleWishlist(hotelId.toString());
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to remove from wishlist'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      print('❌ Wishlist toggle error: $e');
      // Revert local state on error
      controller.toggleWishlist(hotelId.toString());
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Network error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}