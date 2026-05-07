import 'package:flutter/material.dart';
import 'package:beresnow_app/services/supabase_service.dart';
import 'package:beresnow_app/models/user_profile.dart';
import 'package:beresnow_app/services/firebase_auth_service.dart';
import 'package:intl_phone_field/intl_phone_field.dart';

class ProRegistrationScreen extends StatefulWidget {
  const ProRegistrationScreen({super.key});

  @override
  State<ProRegistrationScreen> createState() => _ProRegistrationScreenState();
}

class _ProRegistrationScreenState extends State<ProRegistrationScreen> {
  final SupabaseService _supabase = SupabaseService();
  final FirebaseAuthService _firebaseAuth = FirebaseAuthService();
  
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  
  String? selectedCategory;
  double experienceYears = 1;
  bool isLoading = false;

  final List<String> categories = [
    'Cleaning',
    'Maintenance',
    'Electrician',
    'Plumber',
    'Gardener',
    'Chef',
    'General Labor'
  ];

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  void _loadUserData() {
    final user = _firebaseAuth.currentUser;
    if (user != null) {
      _nameController.text = user.displayName ?? '';
      _emailController.text = user.email ?? '';
      _phoneController.text = user.phoneNumber?.replaceAll(RegExp(r'^\+\d+'), '') ?? '';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 32),
              const Text(
                'Professional\nRegistration',
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: Color(0xFF1E293B), height: 1.1),
              ),
              const SizedBox(height: 12),
              const Text(
                'Complete your profile to start receiving jobs.',
                style: TextStyle(fontSize: 16, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 48),

              // Form Sections
              _buildSectionLabel('PERSONAL INFORMATION'),
              _buildTextField('Full Name', Icons.person_outline, _nameController),
              _buildTextField('Email Address', Icons.alternate_email, _emailController, keyboardType: TextInputType.emailAddress),
              const SizedBox(height: 8),
              IntlPhoneField(
                controller: _phoneController,
                decoration: InputDecoration(
                  hintText: 'Phone Number',
                  prefixIcon: const Icon(Icons.phone_outlined, size: 20, color: Color(0xFF64748B)),
                  filled: true,
                  fillColor: const Color(0xFFF1F5F9),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                ),
                initialCountryCode: 'MY',
                onChanged: (phone) {
                  // Captured for future use
                },
              ),

              const SizedBox(height: 32),
              _buildSectionLabel('PROFESSIONAL DETAILS'),
              
              // Category Dropdown
              const Padding(
                padding: EdgeInsets.only(left: 4.0, bottom: 8.0, top: 8.0),
                child: Text('Service Category', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(16)),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: selectedCategory,
                    hint: const Text('Select your specialty'),
                    isExpanded: true,
                    borderRadius: BorderRadius.circular(16),
                    items: categories.map((String value) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Text(value),
                      );
                    }).toList(),
                    onChanged: (newValue) {
                      setState(() {
                        selectedCategory = newValue;
                      });
                    },
                  ),
                ),
              ),

              const SizedBox(height: 24),
              // Experience Slider
              Padding(
                padding: const EdgeInsets.only(left: 4.0, bottom: 8.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Years of Experience', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                    Text('${experienceYears.toInt()} years', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Color(0xFF2563EB))),
                  ],
                ),
              ),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: const Color(0xFF2563EB),
                  inactiveTrackColor: const Color(0xFFE2E8F0),
                  thumbColor: Colors.white,
                  overlayColor: const Color(0xFF2563EB).withValues(alpha: 0.12),
                  trackHeight: 8,
                ),
                child: Slider(
                  value: experienceYears,
                  min: 1,
                  max: 20,
                  onChanged: (value) {
                    setState(() {
                      experienceYears = value;
                    });
                  },
                ),
              ),

              const SizedBox(height: 32),
              _buildSectionLabel('DOCUMENTATION'),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFFE2E8F0), style: BorderStyle.solid),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.cloud_upload_outlined, color: Color(0xFF2563EB), size: 40),
                    const SizedBox(height: 12),
                    const Text('Upload Certifications', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                    const SizedBox(height: 4),
                    const Text('PDF, JPG or PNG (Max 5MB)', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                  ],
                ),
              ),

              const SizedBox(height: 48),
              // Submit Button
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(100),
                  gradient: const LinearGradient(colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)]),
                  boxShadow: [
                    BoxShadow(color: const Color(0xFF2563EB).withValues(alpha: 0.2), blurRadius: 20, offset: const Offset(0, 10)),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: isLoading ? null : () async {
                    if (selectedCategory == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Please select a service category')),
                      );
                      return;
                    }

                    setState(() => isLoading = true);
                    try {
                      // Update basic profile info in case they changed it
                      final user = _firebaseAuth.currentUser;
                      if (user != null) {
                        await _supabase.upsertProfile(
                          UserProfile(
                            id: user.uid,
                            fullName: _nameController.text,
                            email: _emailController.text,
                            phoneNumber: user.phoneNumber ?? _phoneController.text,
                            role: UserRole.pro,
                            createdAt: DateTime.now(),
                          ),
                        );
                      }

                      await _supabase.registerPro(
                        category: selectedCategory!,
                        experienceYears: experienceYears.toInt(),
                      );
                      
                      if (!context.mounted) return;
                      Navigator.pushReplacementNamed(context, '/pro_dashboard');
                    } catch (e) {
                      setState(() => isLoading = false);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Registration failed: ${e.toString()}')),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(100)),
                  ),
                  child: isLoading 
                    ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text('Complete Registration', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Colors.white)),
                ),
              ),
              const SizedBox(height: 48),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Text(
        text,
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Color(0xFF64748B), letterSpacing: 1.5),
      ),
    );
  }

  Widget _buildTextField(String hint, IconData icon, TextEditingController controller, {TextInputType? keyboardType}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: Icon(icon, size: 20, color: const Color(0xFF64748B)),
          filled: true,
          fillColor: const Color(0xFFF1F5F9),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        ),
      ),
    );
  }
}
