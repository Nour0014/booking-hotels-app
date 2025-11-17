import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../../models/hotel.dart';
import '../../../controllers/auth_controller.dart';
import 'payment_screen.dart';

class BookingFormScreen extends StatefulWidget {
  final Hotel hotel;

  const BookingFormScreen({super.key, required this.hotel});

  @override
  State<BookingFormScreen> createState() => _BookingFormScreenState();
}

class _BookingFormScreenState extends State<BookingFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _checkInController = TextEditingController();
  final TextEditingController _checkOutController = TextEditingController();
  final TextEditingController _guestsController = TextEditingController(text: '1');
  final TextEditingController _roomsController = TextEditingController(text: '1');
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _specialRequestsController = TextEditingController();

  DateTime? _checkInDate;
  DateTime? _checkOutDate;
  int _nights = 0;
  double _totalAmount = 0;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _calculateTotal();
  }

  void _calculateTotal() {
    if (_checkInDate != null && _checkOutDate != null) {
      _nights = _checkOutDate!.difference(_checkInDate!).inDays;
      if (_nights > 0) {
        final rooms = int.tryParse(_roomsController.text) ?? 1;
        _totalAmount = (widget.hotel.pricePerMonth * _nights * rooms) + 30; // + tax
      }
    }
    setState(() {});
  }

  Future<void> _selectCheckInDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _checkInDate = picked;
        _checkInController.text = "${picked.day}/${picked.month}/${picked.year}";
        _calculateTotal();
      });
    }
  }

  Future<void> _selectCheckOutDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _checkInDate?.add(const Duration(days: 1)) ?? DateTime.now().add(const Duration(days: 1)),
      firstDate: _checkInDate?.add(const Duration(days: 1)) ?? DateTime.now().add(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _checkOutDate = picked;
        _checkOutController.text = "${picked.day}/${picked.month}/${picked.year}";
        _calculateTotal();
      });
    }
  }

  // FIXED: Added API call to save reservation
  Future<void> _confirmBooking() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_checkInDate == null || _checkOutDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select check-in and check-out dates')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final authController = Provider.of<AuthController>(context, listen: false);
      final user = authController.currentUser;

      if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please login to make a reservation')),
        );
        return;
      }

      // Prepare reservation data for backend
      final reservationData = {
        'user_id': user.id,
        'hotel_id': widget.hotel.id,
        'check_in_date': _checkInDate!.toIso8601String().split('T')[0], // Format: YYYY-MM-DD
        'check_out_date': _checkOutDate!.toIso8601String().split('T')[0], // Format: YYYY-MM-DD
        'guests': int.tryParse(_guestsController.text) ?? 1,
        'rooms': int.tryParse(_roomsController.text) ?? 1, // ADDED THIS LINE - FIXED!
        'total_price': _totalAmount,
        'full_name': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        'phone': _phoneController.text.trim(),
        'special_requests': _specialRequestsController.text.trim(),
      };

      print('📤 Sending reservation data: $reservationData');

      // Send to backend API
      final response = await http.post(
        Uri.parse('http://192.168.56.1:3000/api/reservations'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(reservationData),
      ).timeout(const Duration(seconds: 10));

      print('📡 Reservation response: ${response.statusCode} - ${response.body}');

      if (response.statusCode == 201) {
        final responseData = jsonDecode(response.body);
        print('✅ Reservation created: ${responseData['reservation']}');

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Booking confirmed successfully!'),
            backgroundColor: Colors.green,
          ),
        );

        // Navigate to payment screen after successful reservation
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PaymentScreen(totalAmount: _totalAmount),
          ),
        );
      } else {
        final errorData = jsonDecode(response.body);
        throw Exception(errorData['message'] ?? 'Failed to create reservation');
      }
    } catch (e) {
      print('❌ Reservation error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _keepEditing() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('You can continue editing your booking details'),
        backgroundColor: Colors.blue,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Booking Form'),
        backgroundColor: Colors.cyan,
        foregroundColor: Colors.white,
      ),
      backgroundColor: Colors.grey[100],
      body: LayoutBuilder(
        builder: (context, constraints) {
          return Column(
            children: [
              // Form Content (Scrollable)
              Expanded(
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16.0),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - 100,
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          // Hotel Summary Card
                          Card(
                            elevation: 2,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.hotel.name,
                                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    widget.hotel.location,
                                    style: const TextStyle(fontSize: 16, color: Colors.grey),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    "${widget.hotel.pricePerMonth} DT/night",
                                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.cyan),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          const SizedBox(height: 20),

                          // Dates Section
                          const Text(
                              'Booking Dates',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)
                          ),
                          const SizedBox(height: 10),

                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _checkInController,
                                  readOnly: true,
                                  decoration: InputDecoration(
                                    labelText: 'Check-in Date',
                                    suffixIcon: const Icon(Icons.calendar_today),
                                    filled: true,
                                    fillColor: Colors.white,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide.none,
                                    ),
                                  ),
                                  onTap: _selectCheckInDate,
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Please select check-in date';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextFormField(
                                  controller: _checkOutController,
                                  readOnly: true,
                                  decoration: InputDecoration(
                                    labelText: 'Check-out Date',
                                    suffixIcon: const Icon(Icons.calendar_today),
                                    filled: true,
                                    fillColor: Colors.white,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide.none,
                                    ),
                                  ),
                                  onTap: _selectCheckOutDate,
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Please select check-out date';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 15),

                          // Guests and Rooms
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _guestsController,
                                  keyboardType: TextInputType.number,
                                  decoration: InputDecoration(
                                    labelText: 'Guests',
                                    filled: true,
                                    fillColor: Colors.white,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide.none,
                                    ),
                                  ),
                                  onChanged: (value) => _calculateTotal(),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextFormField(
                                  controller: _roomsController,
                                  keyboardType: TextInputType.number,
                                  decoration: InputDecoration(
                                    labelText: 'Room(s)',
                                    filled: true,
                                    fillColor: Colors.white,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide.none,
                                    ),
                                  ),
                                  onChanged: (value) => _calculateTotal(),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 20),

                          // Personal Information
                          const Text(
                              'Personal Information',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)
                          ),
                          const SizedBox(height: 10),

                          TextFormField(
                            controller: _nameController,
                            decoration: InputDecoration(
                              labelText: 'Full Name',
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter your full name';
                              }
                              return null;
                            },
                          ),

                          const SizedBox(height: 10),

                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            decoration: InputDecoration(
                              labelText: 'Email',
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter your email';
                              }
                              if (!value.contains('@')) {
                                return 'Please enter a valid email';
                              }
                              return null;
                            },
                          ),

                          const SizedBox(height: 10),

                          TextFormField(
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            decoration: InputDecoration(
                              labelText: 'Phone Number',
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter your phone number';
                              }
                              return null;
                            },
                          ),

                          const SizedBox(height: 15),

                          // Special Requests
                          TextFormField(
                            controller: _specialRequestsController,
                            maxLines: 3,
                            decoration: InputDecoration(
                              labelText: 'Special Requests (Optional)',
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),

                          const SizedBox(height: 20),

                          // Price Summary
                          Card(
                            elevation: 2,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            color: Colors.grey[50],
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Column(
                                children: [
                                  const Text(
                                      'Booking Summary',
                                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text('${widget.hotel.pricePerMonth} DT x $_nights nights'),
                                      Text('${(widget.hotel.pricePerMonth * _nights).toStringAsFixed(2)} DT'),
                                    ],
                                  ),
                                  const SizedBox(height: 5),
                                  const Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text('Tax'),
                                      Text('30 DT'),
                                    ],
                                  ),
                                  const Divider(),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text('Total', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                      Text('${_totalAmount.toStringAsFixed(2)} DT',
                                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.cyan)),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),

                          const SizedBox(height: 40),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Fixed Buttons Section (Always visible)
              Container(
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 10,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    // Keep Editing Button
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _keepEditing,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.grey[300],
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'KEEP EDITING',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    // Confirm Booking Button
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _confirmBooking,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.cyan,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                            : const Text(
                          'CONFIRM BOOKING',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}