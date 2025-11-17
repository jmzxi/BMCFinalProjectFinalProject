import 'package:ecommerce_app/screens/home_screen.dart';
import 'package:ecommerce_app/screens/login_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

// This is the complete file from Module 4
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      
      builder: (context, snapshot) {
        
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // 5. If the snapshot has data, a user is logged in
        if (snapshot.hasData) {
          // REMOVE 'const' keyword here because HomeScreen is a StatefulWidget (M5)
          return HomeScreen(); 
        }

        // 6. If the snapshot has no data, no user is logged in
        return const LoginScreen(); 
      },
    );
  }
}