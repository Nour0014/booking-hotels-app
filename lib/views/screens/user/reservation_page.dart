import 'package:flutter/material.dart';
import '../../../models/hotel.dart';
import '../../../models/user.dart';

class ReservationPage extends StatelessWidget {
  final User user;
  final Hotel hotel;

  const ReservationPage({
    super.key,
    required this.user,
    required this.hotel,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Reservation for ${hotel.name}"),
        backgroundColor: Colors.cyan,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Hotel: ${hotel.name}",
                style: const TextStyle(
                    fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Text("Location: ${hotel.location}"),
            Text("Price per night: ${hotel.pricePerMonth} DT"),
            const SizedBox(height: 20),
            Text("Reserved by: ${user.name}", // FIXED: Changed username to name
                style: const TextStyle(fontSize: 16)),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.cyan,
                    padding: const EdgeInsets.symmetric(vertical: 14)),
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text("Reservation submitted successfully!")));
                  Navigator.pop(context);
                },
                child: const Text(
                  "Confirm Reservation",
                  style: TextStyle(fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}