import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:carousel_slider/carousel_slider.dart';
import '../../controllers/hotel_controller.dart';
import '../../models/hotel.dart';
import '../screens/login_screen.dart';
import '../screens/hotel_detail_page.dart';
import '../screens/user/booking_form_screen.dart';

class UserHomeScreen extends StatefulWidget {
  const UserHomeScreen({super.key});

  @override
  State<UserHomeScreen> createState() => _UserHomeScreenState();
}

class _UserHomeScreenState extends State<UserHomeScreen> {
  String searchQuery = '';
  String selectedLocation = '';
  DateTime? startDate;
  DateTime? endDate;

  final TextEditingController _searchController = TextEditingController();

  List<Hotel> filteredHotels(List<Hotel> hotels) {
    return hotels.where((hotel) {
      final matchesName =
      hotel.name.toLowerCase().contains(searchQuery.toLowerCase());
      final matchesLocation = selectedLocation.isEmpty
          ? true
          : hotel.location.toLowerCase() == selectedLocation.toLowerCase();
      return matchesName && matchesLocation;
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<HotelController>(context, listen: false).loadHotels();
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        title: const Text(
          "Explore Hotels",
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.account_circle, color: Colors.black87),
            onPressed: () {
              // You can add user profile navigation here later
            },
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: Consumer<HotelController>(
        builder: (context, hotelController, _) {
          if (hotelController.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final hotels = hotelController.hotels;
          final filtered = filteredHotels(hotels);
          final isSearching =
              searchQuery.isNotEmpty || selectedLocation.isNotEmpty;

          // Divide hotels for carousels
          final popularHotels =
          hotels.take((hotels.length / 3).ceil()).toList();
          final luxuryHotels = hotels
              .skip((hotels.length / 3).ceil())
              .take((hotels.length / 3).ceil())
              .toList();
          final budgetHotels =
          hotels.skip(2 * (hotels.length / 3).ceil()).toList();

          return Scrollbar(
            thumbVisibility: true,
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 🔍 Search
                  TextField(
                    controller: _searchController,
                    onChanged: (value) {
                      setState(() {
                        searchQuery = value;
                      });
                    },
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

                  // 🌍 Filter Row
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,
                          value:
                          selectedLocation.isEmpty ? null : selectedLocation,
                          hint: const Text("Select location"),
                          items: hotels
                              .map((h) => h.location)
                              .toSet()
                              .map((loc) => DropdownMenuItem(
                            value: loc,
                            child: Text(
                              loc,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ))
                              .toList(),
                          onChanged: (value) {
                            setState(() {
                              selectedLocation = value ?? '';
                            });
                          },
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () async {
                            final start = await showDatePicker(
                              context: context,
                              initialDate: DateTime.now(),
                              firstDate: DateTime.now(),
                              lastDate:
                              DateTime.now().add(const Duration(days: 365)),
                            );
                            if (start != null) {
                              final end = await showDatePicker(
                                context: context,
                                initialDate: start.add(const Duration(days: 1)),
                                firstDate: start,
                                lastDate:
                                DateTime.now().add(const Duration(days: 365)),
                              );
                              if (end != null) {
                                setState(() {
                                  startDate = start;
                                  endDate = end;
                                });
                              }
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.cyan,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            (startDate == null || endDate == null)
                                ? "Select stay period"
                                : "From ${startDate!.day}/${startDate!.month} to ${endDate!.day}/${endDate!.month}",
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  if (!isSearching)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHotelSection(
                            'Popular Hotels', popularHotels, screenHeight),
                        const SizedBox(height: 16),
                        _buildHotelSection(
                            'Luxury Hotels', luxuryHotels, screenHeight),
                        const SizedBox(height: 16),
                        _buildHotelSection(
                            'Budget Hotels', budgetHotels, screenHeight),
                      ],
                    )
                  else
                    Column(
                      children: [
                        Text(
                          'Search Results (${filtered.length})',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ...filtered.map((hotel) => hotelCard(context, hotel)),
                      ],
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHotelSection(
      String title, List<Hotel> hotels, double screenHeight) {
    if (hotels.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        CarouselSlider.builder(
          itemCount: hotels.length,
          itemBuilder: (context, index, realIndex) {
            final hotel = hotels[index];
            return hotelCard(context, hotel);
          },
          options: CarouselOptions(
            enlargeCenterPage: true,
            viewportFraction: 0.83,
            autoPlay: true,
            enableInfiniteScroll: true,
            height: screenHeight * 0.42,
          ),
        ),
      ],
    );
  }

  Widget hotelCard(BuildContext context, Hotel hotel) {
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
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            child: SizedBox(
              height: 180, // Standardized height for all images
              width: double.infinity,
              child: Image.asset(
                hotel.imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    color: Colors.grey[300],
                    child: const Icon(Icons.hotel, size: 50, color: Colors.grey),
                  );
                },
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  hotel.name,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 16),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  "${hotel.location} - ${hotel.stars}⭐ - ${hotel.pricePerMonth} DT/night",
                  style: const TextStyle(color: Colors.black54, fontSize: 13),
                ),
                const SizedBox(height: 8),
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
                          backgroundColor: Colors.cyan,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          'Book Now',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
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
                              builder: (_) => DetailPage(hotelId: hotel.id),
                            ),
                          );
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
                          style: TextStyle(fontSize: 14, color: Colors.black87),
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