import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'controllers/hotel_controller.dart';
import 'controllers/auth_controller.dart';
import 'controllers/signup_controller.dart';
import 'controllers/wishlist_controller.dart';
import 'controllers/booking_controller.dart';
import 'views/screens/public_home_screen.dart';
import 'views/screens/welcome_screen.dart';
import 'views/screens/login_screen.dart';
import 'views/screens/signup_screen.dart';
import 'views/screens/user/home_page.dart';
import 'views/screens/user/booking_form_screen.dart';
import 'views/screens/user/wishlist_page.dart';
import 'views/screens/hotel_detail_page.dart';
import 'views/screens/user/payment_screen.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => HotelController()),
        ChangeNotifierProvider(create: (_) => AuthController()),
        ChangeNotifierProvider(create: (_) => SignupController()),
        ChangeNotifierProvider(create: (_) => WishlistController()),
        ChangeNotifierProvider(create: (_) => BookingController()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Hotel Booking App',
      theme: ThemeData(
        primarySwatch: Colors.cyan,
        scaffoldBackgroundColor: Colors.grey[100],
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          elevation: 0,
          centerTitle: true,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.cyan,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => const WelcomeScreen(),
        '/public': (context) => const PublicHomeScreen(),
        '/login': (context) => const LoginScreen(),
        '/signup': (context) => const SignupScreen(),
        '/home': (context) {
          final authController = Provider.of<AuthController>(context, listen: false);
          if (authController.currentUser != null) {
            return HomePage(user: authController.currentUser!);
          } else {
            return const LoginScreen();
          }
        },
        '/wishlist': (context) {
          final authController = Provider.of<AuthController>(context, listen: false);
          if (authController.currentUser != null) {
            return WishlistPage(userId: authController.currentUser!.id);
          } else {
            return const LoginScreen();
          }
        },
        '/hotel-detail': (context) {
          final arguments = ModalRoute.of(context)?.settings.arguments;
          if (arguments is int) {
            return DetailPage(hotelId: arguments);
          } else {
            return const Scaffold(
              body: Center(child: Text('Hotel not found')),
            );
          }
        },
        '/booking': (context) {
          final arguments = ModalRoute.of(context)?.settings.arguments;
          if (arguments is Map<String, dynamic>) {
            final hotel = arguments['hotel'];
            final user = arguments['user'];
            if (hotel != null && user != null) {
              return BookingFormScreen(hotel: hotel);
            }
          }
          return const Scaffold(
            body: Center(child: Text('Booking information not found')),
          );
        },
        '/payment': (context) {
          final arguments = ModalRoute.of(context)?.settings.arguments;
          if (arguments is Map<String, dynamic>) {
            final totalAmount = arguments['totalAmount'] as double?;
            if (totalAmount != null) {
              return PaymentScreen(totalAmount: totalAmount);
            }
          }
          return const Scaffold(
            body: Center(child: Text('Payment information not found')),
          );
        },
      },
    );
  }
}