import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../controllers/hotel_controller.dart';
import '../../../controllers/wishlist_controller.dart';
import '../../../models/hotel.dart';
import '../../../models/user.dart';
import 'wishlist_page.dart';
import '../hotel_detail_page.dart'; // ✅ à importer pour "See More"
import 'reservation_page.dart'; // ✅ ta page de réservation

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
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) =>
      WishlistController(userId: widget.user.id)..fetchWishlist(),
      child: Consumer2<HotelController, WishlistController>(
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
                    color: Colors.black, fontWeight: FontWeight.bold),
              ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.favorite, color: Colors.redAccent),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => WishlistPage(userId: widget.user.id),
                      ),
                    ).then((_) => wishlistController.fetchWishlist());
                  },
                ),
              ],
            ),
            body: hotelController.isLoading
                ? const Center(child: CircularProgressIndicator())
                : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 10),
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
                  Column(
                    children: hotels
                        .map((hotel) =>
                        hotelCard(hotel, wishlistController))
                        .toList(),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  List<Hotel> filteredHotels(List<Hotel> hotels) {
    return hotels
        .where((hotel) =>
        hotel.name.toLowerCase().contains(searchQuery.toLowerCase()))
        .toList();
  }

  Widget hotelCard(Hotel hotel, WishlistController wishlistController) {
    final isLiked = wishlistController.isLiked(hotel.id);
    final isNetworkImage = hotel.imageUrl.startsWith('http');

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 3))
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
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: IconButton(
                  icon: Icon(
                    isLiked ? Icons.favorite : Icons.favorite_border,
                    color: isLiked ? Colors.red : Colors.white,
                    size: 26,
                  ),
                  onPressed: () => wishlistController.toggleWishlist(hotel.id),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(hotel.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 4),
                Text(
                  "${hotel.location} - ${hotel.stars}⭐ - ${hotel.pricePerMonth} DT/night",
                  style: const TextStyle(color: Colors.black54, fontSize: 13),
                ),
                const SizedBox(height: 8),

                // ✅ Les deux boutons ajoutés ici :
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ReservationPage(
                                user: widget.user,
                                hotel: hotel,
                              ),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.cyan,
                          padding:
                          const EdgeInsets.symmetric(vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          'Make Reservation',
                          style: TextStyle(fontSize: 14),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  DetailPage(hotelId: hotel.id),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.grey[300],
                          padding:
                          const EdgeInsets.symmetric(vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          'See More',
                          style: TextStyle(
                              fontSize: 12, color: Colors.black),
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
}
