import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/material.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://wpxvwrgautgugqsrvwun.supabase.co',
    anonKey: 'sb_publishable_v9gq5oy9HdrAo3DRV0s7_w_-4FL87iV',
  );

  final client = Supabase.instance.client;

  try {
    debugPrint('Attempting anonymous sign in...');
    final res = await client.auth.signInAnonymously();
    debugPrint('Anonymous Sign in SUCCESS: ${res.user?.id}');
  } catch (e) {
    debugPrint('Anonymous Sign in failed: $e');
  }

  try {
    debugPrint('Attempting dummy email sign up...');
    final res2 = await client.auth.signUp(
      email: 'testdummy@beresnow.test',
      password: 'password123',
    );
    debugPrint('Dummy Sign up SUCCESS: ${res2.user?.id}');
  } catch (e) {
    debugPrint('Dummy sign up failed: $e');
  }
}
