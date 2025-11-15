import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../controllers/auth_controller.dart';
import '../../../services/api_service.dart';

class ReservationHistoryPage extends StatefulWidget {
  const ReservationHistoryPage({super.key});

  @override
  State<ReservationHistoryPage> createState() => _ReservationHistoryPageState();
}

class _ReservationHistoryPageState extends State<ReservationHistoryPage> {
  List<dynamic> _reservations = [];
  bool _isLoading = true;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _fetchReservations();
  }

  Future<void> _fetchReservations() async {
    try {
      final authController = Provider.of<AuthController>(context, listen: false);
      final user = authController.currentUser;

      if (user == null) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Please login to view reservations';
        });
        return;
      }

      print('🔄 Fetching reservations for user: ${user.id}');

      final reservations = await ApiService.getUserReservations(user.id.toString());

      if (reservations != null) {
        setState(() {
          _reservations = reservations;
          _isLoading = false;
          _errorMessage = '';
        });
        print('✅ Loaded ${_reservations.length} reservations');
      } else {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Failed to load reservations';
        });
      }
    } catch (e) {
      print('❌ Reservations fetch error: $e');
      setState(() {
        _isLoading = false;
        _errorMessage = 'Network error: $e';
      });
    }
  }

  Future<void> _cancelReservation(String reservationId) async {
    try {
      print('🗑️ Cancelling reservation: $reservationId');
      final success = await ApiService.cancelReservation(reservationId);

      if (success) {
        // Remove the reservation from the list
        setState(() {
          _reservations.removeWhere((res) => res['id'].toString() == reservationId);
        });

        _showSnackBar('Reservation cancelled successfully', Colors.green);
        print('✅ Reservation cancelled successfully');
      } else {
        _showSnackBar('Failed to cancel reservation', Colors.red);
        print('❌ Failed to cancel reservation');
      }
    } catch (e) {
      print('❌ Cancel reservation error: $e');
      _showSnackBar('Error cancelling reservation: $e', Colors.red);
    }
  }

  Future<void> _editReservation(Map<String, dynamic> reservation) async {
    final TextEditingController guestsController = TextEditingController(
      text: reservation['guests'].toString(),
    );
    final TextEditingController roomsController = TextEditingController(
      text: (reservation['rooms'] ?? 1).toString(),
    );

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Reservation'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              reservation['hotel_name'] ?? 'Unknown Hotel',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: guestsController,
              decoration: const InputDecoration(
                labelText: 'Number of Guests',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: roomsController,
              decoration: const InputDecoration(
                labelText: 'Number of Rooms',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final int? guests = int.tryParse(guestsController.text);
              final int? rooms = int.tryParse(roomsController.text);

              if (guests == null || guests < 1) {
                _showSnackBar('Please enter a valid number of guests', Colors.orange);
                return;
              }

              if (rooms == null || rooms < 1) {
                _showSnackBar('Please enter a valid number of rooms', Colors.orange);
                return;
              }

              // Convert reservation ID to string
              await _updateReservation(
                reservation['id'].toString(),
                guests,
                rooms,
              );
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _updateReservation(String reservationId, int guests, int rooms) async {
    try {
      print('✏️ Updating reservation: $reservationId');
      final result = await ApiService.updateReservation(reservationId, {
        'guests': guests,
        'rooms': rooms,
      });

      if (result != null && result.containsKey('reservation')) {
        // Update the reservation in the list
        setState(() {
          final index = _reservations.indexWhere((res) => res['id'].toString() == reservationId);
          if (index != -1) {
            _reservations[index]['guests'] = guests;
            _reservations[index]['rooms'] = rooms;
          }
        });

        _showSnackBar('Reservation updated successfully', Colors.green);
        print('✅ Reservation updated successfully');
      } else {
        _showSnackBar('Failed to update reservation', Colors.red);
        print('❌ Failed to update reservation: $result');
      }
    } catch (e) {
      print('❌ Update reservation error: $e');
      _showSnackBar('Error updating reservation: $e', Colors.red);
    }
  }

  void _showCancelConfirmation(Map<String, dynamic> reservation) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Reservation'),
        content: Text(
          'Are you sure you want to cancel your reservation at ${reservation['hotel_name']}? '
              'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Keep Reservation'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(context);
              // Convert reservation ID to string
              _cancelReservation(reservation['id'].toString());
            },
            child: const Text('Cancel Reservation', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Booking History'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchReservations,
          ),
        ],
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
              style: const TextStyle(fontSize: 16, color: Colors.red),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _fetchReservations,
              child: const Text('Retry'),
            ),
          ],
        ),
      )
          : _reservations.isEmpty
          ? const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.history,
              size: 64,
              color: Colors.grey,
            ),
            SizedBox(height: 16),
            Text(
              'No reservations yet',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            SizedBox(height: 8),
            Text(
              'Your booking history will appear here',
              style: TextStyle(fontSize: 14, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      )
          : RefreshIndicator(
        onRefresh: _fetchReservations,
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: _reservations.length,
          itemBuilder: (context, index) {
            final reservation = _reservations[index];
            final bool canEdit = reservation['status']?.toString().toLowerCase() == 'confirmed' ||
                reservation['status']?.toString().toLowerCase() == 'pending';
            final bool canCancel = reservation['status']?.toString().toLowerCase() != 'cancelled';

            return Card(
              elevation: 2,
              margin: const EdgeInsets.only(bottom: 16),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Hotel Name
                    Text(
                      reservation['hotel_name'] ?? 'Unknown Hotel',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Dates
                    Row(
                      children: [
                        const Icon(Icons.calendar_today, size: 16, color: Colors.grey),
                        const SizedBox(width: 8),
                        Text(
                          '${reservation['check_in_date']} - ${reservation['check_out_date']}',
                          style: const TextStyle(fontSize: 14),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Guests and Rooms
                    Row(
                      children: [
                        const Icon(Icons.people, size: 16, color: Colors.grey),
                        const SizedBox(width: 8),
                        Text(
                          '${reservation['guests']} Guest${reservation['guests'] > 1 ? 's' : ''}',
                          style: const TextStyle(fontSize: 14),
                        ),
                        const SizedBox(width: 16),
                        const Icon(Icons.hotel, size: 16, color: Colors.grey),
                        const SizedBox(width: 8),
                        Text(
                          '${reservation['rooms'] ?? 1} Room${(reservation['rooms'] ?? 1) > 1 ? 's' : ''}',
                          style: const TextStyle(fontSize: 14),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Personal Info
                    if (reservation['full_name'] != null)
                      Row(
                        children: [
                          const Icon(Icons.person, size: 16, color: Colors.grey),
                          const SizedBox(width: 8),
                          Text(
                            reservation['full_name'],
                            style: const TextStyle(fontSize: 14),
                          ),
                        ],
                      ),

                    const SizedBox(height: 12),

                    // Price and Status
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${reservation['total_price']} DT',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          decoration: BoxDecoration(
                            color: _getStatusColor(reservation['status']),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            reservation['status']?.toString().toUpperCase() ?? 'UNKNOWN',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),

                    // Booking Date
                    const SizedBox(height: 8),
                    Text(
                      'Booked on: ${_formatDate(reservation['created_at'])}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),

                    // Action Buttons
                    if (canEdit || canCancel) ...[
                      const SizedBox(height: 12),
                      const Divider(),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          if (canEdit)
                            Expanded(
                              child: OutlinedButton.icon(
                                icon: const Icon(Icons.edit, size: 18),
                                label: const Text('Edit'),
                                onPressed: () => _editReservation(reservation),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.blue,
                                  side: const BorderSide(color: Colors.blue),
                                ),
                              ),
                            ),
                          if (canEdit && canCancel) const SizedBox(width: 8),
                          if (canCancel)
                            Expanded(
                              child: ElevatedButton.icon(
                                icon: const Icon(Icons.cancel, size: 18),
                                label: const Text('Cancel'),
                                onPressed: () => _showCancelConfirmation(reservation),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red,
                                  foregroundColor: Colors.white,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Color _getStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'confirmed':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return dateString;
    }
  }
}