import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'Screens/signup.dart';
import 'Screens/login.dart';
import 'Screens/home.dart';
import 'Screens/new_test.dart';
import 'Screens/last_test.dart';


void main() async {
  WidgetsFlutterBinding.ensureInitialized(); // Nécessaire pour async init
  await Firebase.initializeApp();
 
  
   // Initialise Firebase
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Anemia App',
      debugShowCheckedModeBanner: false,
      initialRoute: '/login',
      routes: {
        '/signup': (context) => const SignupScreen(),
        '/login': (context) => const LoginScreen(),
        '/home': (context) => const HomePage(),
        '/new_test' : (context) => const CameraScreen(),
        '/last_tests': (context) => const LastTestsPage(), // page vide pour l'instant
      },
    );
  }
}
