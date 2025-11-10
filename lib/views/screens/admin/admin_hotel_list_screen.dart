import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '/../models/hotel.dart';
import '/../controllers/hotel_controller.dart';
import '../hotel_detail_page.dart'; // ✅ Corrigé ici
import 'admin_hotel_edit_screen.dart';

class AdminHotelListScreen extends StatelessWidget {
  const AdminHotelListScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final hotelController = Provider.of<HotelController>(context);

    // Charger les données au premier build (comme initState)
    if (hotelController.hotels.isEmpty && !hotelController.isLoading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        debugPrint("🟡 Chargement initial des hôtels...");
        hotelController.loadHotels();
      });
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Gestion des Hôtels',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Consumer<HotelController>(
        builder: (context, controller, child) {
          if (controller.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (controller.hotels.isEmpty) {
            return const Center(child: Text('Aucun hôtel trouvé'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: controller.hotels.length,
            itemBuilder: (context, index) {
              final hotel = controller.hotels[index];
              return _buildHotelCard(context, hotel, controller);
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF00AEEF),
        child: const Icon(Icons.add, color: Colors.white),
        onPressed: () {
          debugPrint("🟢 Navigation vers AdminHotelEditScreen...");
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AdminHotelEditScreen()),
          ).then((_) {
            debugPrint("🔄 Retour de l’écran d’ajout — rechargement des hôtels");
            hotelController.loadHotels();
          });
        },
      ),
    );
  }

  Widget _buildHotelCard(BuildContext context, Hotel hotel, HotelController controller) {
    final bool isNetworkImage = hotel.imageUrl.startsWith('http');

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 100,
                height: 100,
                child: isNetworkImage
                    ? Image.network(
                  hotel.imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: Colors.grey[200],
                    child: const Icon(Icons.broken_image, color: Colors.grey),
                  ),
                )
                    : Image.asset(
                  hotel.imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: Colors.grey[200],
                    child: const Center(child: Text('Img')),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hotel.name,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    hotel.location,
                    style: const TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(Icons.star, color: Colors.yellow[700], size: 16),
                      Text('${hotel.stars}', style: const TextStyle(fontWeight: FontWeight.bold)),
                      const Spacer(),
                      Text(
                        '${hotel.pricePerMonth.toStringAsFixed(0)} TND',
                        style: const TextStyle(color: Color(0xFF00AEEF), fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // 🔥 Boutons d'action
            Column(
              children: [
                // 👁️ Voir
                IconButton(
                  icon: Icon(Icons.visibility, color: Colors.grey[700]),
                  onPressed: () {
                    debugPrint("👁️ Ouverture du détail pour l’hôtel ID: ${hotel.id}");
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => DetailPage(hotelId: hotel.id),
                      ),
                    );
                  },
                ),
                // ✏️ Modifier
                IconButton(
                  icon: const Icon(Icons.edit, color: Colors.blue),
                  onPressed: () {
                    debugPrint("✏️ Modification de l’hôtel ID: ${hotel.id}");
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AdminHotelEditScreen(hotelId: hotel.id),
                      ),
                    ).then((_) {
                      debugPrint("🔄 Retour de modification — rechargement des hôtels");
                      controller.loadHotels();
                    });
                  },
                ),
                // 🗑️ Supprimer
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () async {
                    debugPrint("🗑️ Demande de suppression pour l’hôtel ID: ${hotel.id}");
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Supprimer ?'),
                        content: Text('Voulez-vous supprimer "${hotel.name}" ?'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text('Supprimer', style: TextStyle(color: Colors.white)),
                          ),
                        ],
                      ),
                    );

                    if (confirm == true) {
                      debugPrint("✅ Suppression confirmée pour ${hotel.name}");
                      final success = await controller.deleteHotel(hotel.id);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(success ? 'Hôtel supprimé' : 'Erreur suppression'),
                        ),
                      );
                    } else {
                      debugPrint("❌ Suppression annulée pour ${hotel.name}");
                    }
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
