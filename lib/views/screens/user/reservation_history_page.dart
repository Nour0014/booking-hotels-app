import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../controllers/auth_controller.dart';
import '../../../services/api_service.dart';
import 'receipt_screen.dart';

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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Edit Reservation', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue[50],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                reservation['hotel_name'] ?? 'Unknown Hotel',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.blue),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: guestsController,
              decoration: const InputDecoration(
                labelText: 'Number of Guests',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.people),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: roomsController,
              decoration: const InputDecoration(
                labelText: 'Number of Rooms',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.king_bed),
              ),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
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

              await _updateReservation(
                reservation['id'].toString(),
                guests,
                rooms,
              );
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
            child: const Text('Save', style: TextStyle(color: Colors.white)),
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

  void _viewReceipt(Map<String, dynamic> reservation) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ReceiptScreen(reservation: reservation),
      ),
    );
  }

  void _showCancelConfirmation(Map<String, dynamic> reservation) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Cancel Reservation', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.warning_amber_rounded, size: 48, color: Colors.orange),
            const SizedBox(height: 16),
            Text(
              'Cancel reservation at ${reservation['hotel_name']}?',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'This action cannot be undone.',
              style: TextStyle(color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Keep Reservation', style: TextStyle(color: Colors.blue)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(context);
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
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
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
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchReservations,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Container(
        color: Colors.grey[50],
        child: _isLoading
            ? _buildLoadingState()
            : _errorMessage.isNotEmpty
            ? _buildErrorState()
            : _reservations.isEmpty
            ? _buildEmptyState()
            : _buildReservationsList(),
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(color: Colors.blue),
          const SizedBox(height: 16),
          Text(
            'Loading your bookings...',
            style: TextStyle(fontSize: 16, color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
            const SizedBox(height: 16),
            Text(
              _errorMessage,
              style: TextStyle(fontSize: 16, color: Colors.grey[700]),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _fetchReservations,
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.blue[50],
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.history, size: 64, color: Colors.blue[300]),
            ),
            const SizedBox(height: 24),
            Text(
              'No reservations yet',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey[700]),
            ),
            const SizedBox(height: 12),
            Text(
              'Your booking history will appear here',
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                // Navigate to search page or home
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
              child: const Text('Explore Hotels', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReservationsList() {
    return RefreshIndicator(
      onRefresh: _fetchReservations,
      backgroundColor: Colors.white,
      color: Colors.blue,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _reservations.length,
        itemBuilder: (context, index) {
          final reservation = _reservations[index];
          final bool canEdit = reservation['status']?.toString().toLowerCase() == 'confirmed' ||
              reservation['status']?.toString().toLowerCase() == 'pending';
          final bool canCancel = reservation['status']?.toString().toLowerCase() != 'cancelled';
          final bool canViewReceipt = reservation['status']?.toString().toLowerCase() != 'cancelled';

          return Container(
            margin: const EdgeInsets.only(bottom: 16),
            child: Card(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Column(
                  children: [
                    // Header with gradient
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [Colors.blue[600]!, Colors.blue[400]!],
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            reservation['hotel_name'] ?? 'Unknown Hotel',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            reservation['hotel_location'] ?? '',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.white.withOpacity(0.9),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),

                    // Content
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Status and Price
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: _getStatusColor(reservation['status']).withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: _getStatusColor(reservation['status']).withOpacity(0.3)),
                                ),
                                child: Text(
                                  reservation['status']?.toString().toUpperCase() ?? 'UNKNOWN',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: _getStatusColor(reservation['status']),
                                  ),
                                ),
                              ),
                              Text(
                                '${reservation['total_price']} DT',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Booking Details
                          _buildDetailItem(Icons.calendar_today, 'Dates',
                              '${_formatDate(reservation['check_in_date'])} - ${_formatDate(reservation['check_out_date'])}'),
                          const SizedBox(height: 12),

                          Row(
                            children: [
                              Expanded(
                                child: _buildDetailItem(Icons.people, 'Guests',
                                    '${reservation['guests']} Guest${reservation['guests'] > 1 ? 's' : ''}'),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _buildDetailItem(Icons.king_bed, 'Rooms',
                                    '${reservation['rooms'] ?? 1} Room${(reservation['rooms'] ?? 1) > 1 ? 's' : ''}'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          if (reservation['full_name'] != null)
                            _buildDetailItem(Icons.person, 'Booked by', reservation['full_name']),

                          const SizedBox(height: 8),
                          Text(
                            'Booked on: ${_formatDate(reservation['created_at'])}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                              fontStyle: FontStyle.italic,
                            ),
                          ),

                          // Action Buttons
                          if (canEdit || canCancel || canViewReceipt) ...[
                            const SizedBox(height: 16),
                            const Divider(height: 1),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                // Receipt Button
                                if (canViewReceipt)
                                  Expanded(
                                    child: _buildActionButton(
                                      Icons.receipt_long,
                                      'Receipt',
                                      Colors.green,
                                          () => _viewReceipt(reservation),
                                    ),
                                  ),
                                if (canViewReceipt && (canEdit || canCancel))
                                  const SizedBox(width: 8),

                                // Edit Button
                                if (canEdit)
                                  Expanded(
                                    child: _buildActionButton(
                                      Icons.edit,
                                      'Edit',
                                      Colors.blue,
                                          () => _editReservation(reservation),
                                    ),
                                  ),
                                if (canEdit && canCancel)
                                  const SizedBox(width: 8),

                                // Cancel Button
                                if (canCancel)
                                  Expanded(
                                    child: _buildActionButton(
                                      Icons.cancel,
                                      'Cancel',
                                      Colors.red,
                                          () => _showCancelConfirmation(reservation),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDetailItem(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.grey[600]),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton(IconData icon, String text, Color color, VoidCallback onPressed) {
    return OutlinedButton.icon(
      icon: Icon(icon, size: 16),
      label: Text(text),
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        side: BorderSide(color: color),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(vertical: 8),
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