import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:beresnow_app/models/user_profile.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;

class SupabaseService {
  static final SupabaseService _instance = SupabaseService._internal();
  factory SupabaseService() => _instance;
  SupabaseService._internal();

  final _client = Supabase.instance.client;

  // Authentication
  Future<void> signInWithOtp(String phoneNumber) async {
    await _client.auth.signInWithOtp(
      phone: phoneNumber,
      shouldCreateUser: true,
    );
  }

  Future<AuthResponse> verifyOtp(String phoneNumber, String token) async {
    return await _client.auth.verifyOTP(
      type: OtpType.sms,
      token: token,
      phone: phoneNumber,
    );
  }

  Future<void> signInWithGoogle() async {
    await _client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: 'io.supabase.beresnow://login-callback/',
    );
  }

  Future<void> signInWithApple() async {
    await _client.auth.signInWithOAuth(
      OAuthProvider.apple,
      redirectTo: 'io.supabase.beresnow://login-callback/',
    );
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
    await firebase_auth.FirebaseAuth.instance.signOut();
  }

  firebase_auth.User? get currentUser => firebase_auth.FirebaseAuth.instance.currentUser;

  // Profile Management
  Future<UserProfile?> getCurrentProfile() async {
    final user = firebase_auth.FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    return getCurrentProfileByUid(user.uid);
  }

  Future<UserProfile?> getCurrentProfileByUid(String uid) async {
    final response = await _client
        .from('profiles')
        .select()
        .eq('id', uid)
        .maybeSingle();

    if (response == null) return null;
    return UserProfile.fromJson(response);
  }

  Future<void> upsertProfile(UserProfile profile) async {
    await _client.from('profiles').upsert(profile.toJson());
  }

  // Role Management
  Future<void> updateUserRole(UserRole role) async {
    final user = firebase_auth.FirebaseAuth.instance.currentUser;
    if (user == null) return;
    
    await _client.from('profiles').update({
      'role': role.name,
    }).eq('id', user.uid);
  }

  // PRO specific
  Future<void> registerPro({required String category, required int experienceYears}) async {
    final user = firebase_auth.FirebaseAuth.instance.currentUser; 
    if (user == null) return;
    
    await _client.from('pro_profiles').upsert({
      'id': user.uid,
      'category': category,
      'experience_years': experienceYears,
      'is_verified': false,
    });
    
    await _client.from('profiles').update({'role': 'pro'}).eq('id', user.uid);
  }

  Future<void> createJob({
    required String serviceType,
    required String location,
    String? details,
  }) async {
    final user = firebase_auth.FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception('Not authenticated');
    
    await _client.from('jobs').insert({
      'customer_id': user.uid,
      'service_type': serviceType,
      'location': location,
      'details': details,
      'status': 'pending',
    });
  }

  // Job Listing (Customer side)
  Future<List<Map<String, dynamic>>> getUserJobs() async {
    final user = firebase_auth.FirebaseAuth.instance.currentUser;
    if (user == null) return [];
    
    return await _client
        .from('jobs')
        .select()
        .eq('customer_id', user.uid)
        .order('created_at', ascending: false);
  }

  // Job Listing (PRO side)
  Future<List<Map<String, dynamic>>> getAvailableJobs({String? category}) async {
    var query = _client.from('jobs').select().eq('status', 'pending');
    
    if (category != null) {
      query = query.eq('service_type', category);
    }

    return await query.order('created_at', ascending: false);
  }

  // Job Status Update
  Future<void> updateJobStatus(String jobId, String status, {String? proId}) async {
    final updateData = {'status': status};
    if (proId != null) {
      updateData['pro_id'] = proId;
    }

    await _client.from('jobs').update(updateData).eq('id', jobId);
  }
}
