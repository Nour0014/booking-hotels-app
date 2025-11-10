import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'controllers/hotel_controller.dart';
import 'controllers/auth_controller.dart';
import 'controllers/signup_controller.dart';
import 'views/screens/public_home_screen.dart';
import 'views/screens/welcome_screen.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => HotelController()),
        ChangeNotifierProvider(create: (_) => AuthController()),
        ChangeNotifierProvider(create: (_) => SignupController()),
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
      initialRoute: '/',
      routes: {
        '/': (context) => const WelcomeScreen(),
        '/public': (context) => const PublicHomeScreen(),
      },
    );
  }
}
