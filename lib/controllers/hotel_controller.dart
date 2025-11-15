// lib/controllers/hotel_controller.dart
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models/hotel.dart';

class HotelController extends ChangeNotifier {
  List<Hotel> _hotels = [];
  List<Hotel> get hotels => _hotels;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  final String baseUrl = 'http://192.168.56.1:3000/api/hotels';

  // Charger tous les hôtels
  Future<void> loadHotels() async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await http.get(Uri.parse(baseUrl));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as List;
        _hotels = data.map((json) => Hotel.fromJson(json)).toList();
      }
    } catch (e) {
      debugPrint('Erreur chargement hôtels: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
//chercher hotel
  void searchHotelsByLocation(String location) {
    if (location.isEmpty) {
      loadHotels(); // recharge tous les hôtels
    } else {
      _hotels = _hotels.where(
              (h) => h.location.toLowerCase().contains(location.toLowerCase())
      ).toList();
      notifyListeners();
    }
  }


  // Supprimer un hôtel
  Future<bool> deleteHotel(int id) async {
    try {
      final response = await http.delete(Uri.parse('$baseUrl/$id'));
      if (response.statusCode == 200) {
        _hotels.removeWhere((hotel) => hotel.id == id);
        notifyListeners();
        return true;
      }
    } catch (e) {
      debugPrint('Erreur suppression: $e');
    }
    return false;
  }

  // Créer un hôtel
  Future<Hotel?> createHotel(Hotel hotel) async {
    try {
      final response = await http.post(
        Uri.parse(baseUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(hotel.toJson()),
      );
      if (response.statusCode == 201) {
        final newHotel = Hotel.fromJson(jsonDecode(response.body));
        _hotels.add(newHotel);
        notifyListeners();
        return newHotel;
      }
    } catch (e) {
      debugPrint('Erreur création: $e');
    }
    return null;
  }

  // Mettre à jour un hôtel
  Future<Hotel?> updateHotel(Hotel hotel) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/${hotel.id}'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(hotel.toJson()),
      );
      if (response.statusCode == 200) {
        final updated = Hotel.fromJson(jsonDecode(response.body));
        final index = _hotels.indexWhere((h) => h.id == hotel.id);
        if (index != -1) {
          _hotels[index] = updated;
          notifyListeners();
        }
        return updated;
      }
    } catch (e) {
      debugPrint('Erreur mise à jour: $e');
    }
    return null;
  }

  // Récupérer un hôtel par ID
  Future<Hotel?> getHotelById(int id) async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/$id'));
      if (response.statusCode == 200) {
        return Hotel.fromJson(jsonDecode(response.body));
      }
    } catch (e) {
      debugPrint('Erreur récupération hôtel: $e');
    }
    return null;
  }
}
