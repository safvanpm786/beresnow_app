// ignore_for_file: avoid_print

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase_flutter;
import 'package:beresnow_app/screens/login_screen.dart';
import 'package:beresnow_app/screens/customer_home_screen.dart';
import 'package:beresnow_app/screens/pro_dashboard_screen.dart';
import 'package:beresnow_app/screens/pro_registration_screen.dart';
import 'package:beresnow_app/screens/complete_profile_screen.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  const supabaseUrl = 'https://wpxvwrgautgugqsrvwun.supabase.co';
  const supabaseAnonKey = 'sb_publishable_v9gq5oy9HdrAo3DRV0s7_w_-4FL87iV';

  await supabase_flutter.Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabaseAnonKey,
  );

  // Initialize Google Sign In for v7+
  await GoogleSignIn.instance.initialize();

  runApp(const BeresNowApp());
}

class BeresNowApp extends StatelessWidget {
  const BeresNowApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'BeresNow',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2563EB)),
        useMaterial3: true,
      ),
      home: const AuthWrapper(),
      routes: {
        '/login': (context) => const LoginScreen(),
        '/customer_home': (context) => const CustomerHomeScreen(),
        '/pro_dashboard': (context) => const ProDashboardScreen(),
        '/pro_register': (context) => const ProRegistrationScreen(),
        '/complete_profile': (context) => const CompleteProfileScreen(),
      },
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        
        final user = snapshot.data;
        if (user == null) {
          return const LoginScreen();
        }

        // If logged in via Firebase, check Supabase profile
        return FutureBuilder(
          future: supabase_flutter.Supabase.instance.client
              .from('profiles')
              .select()
              .eq('id', user.uid)
              .maybeSingle(),
          builder: (context, profileSnapshot) {
            if (profileSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(body: Center(child: CircularProgressIndicator()));
            }
            
            if (profileSnapshot.hasData && profileSnapshot.data != null) {
              final role = profileSnapshot.data!['role'] as String?;
              if (role == 'pro') {
                return const ProDashboardScreen();
              } else {
                return const CustomerHomeScreen();
              }
            }

            // If no profile found in Supabase but logged in via Firebase,
            // send them to complete profile screen
            return const CompleteProfileScreen();
          },
        );
      },
    );
  }
}
