import 'dart:typed_data';
import 'package:bodylog/services/app_strings.dart';
import 'package:bodylog/services/auth_service.dart';
import 'package:bodylog/services/profile_service.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final ProfileService _profileService = ProfileService();
  final AuthService _authService = AuthService();
  final ImagePicker _picker = ImagePicker();
  final _formKey = GlobalKey<FormState>();

  final _usernameController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _ageController = TextEditingController();
  final _genderController = TextEditingController();
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();

  Uint8List? _imageBytes;
  String? _avatarUrl;
  bool _isLoading = true;
  bool _isSaving = false;

  // Accents used for the gradient and buttons
  static const Color _primaryPurple = Color(0xFF764BA2);

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final profile = await _profileService.getProfile();
      if (profile != null) {
        setState(() {
          _usernameController.text = profile['username'] ?? '';
          _fullNameController.text = profile['full_name'] ?? '';
          _ageController.text = profile['age']?.toString() ?? '';
          _genderController.text = profile['gender'] ?? '';
          _heightController.text = profile['height_cm']?.toString() ?? '';
          _weightController.text = profile['weight_kg']?.toString() ?? '';
          _avatarUrl = profile['avatar_url'];
        });
      }
    } catch (e) {
      if (mounted) _showMessage('${AppStrings.text(context, 'failed_to_load_profile')}: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showMessage(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  // --- THEME-AWARE BOTTOM SHEET ---
  Future<void> _showImageSourcePicker() async {
    if (_isSaving) return;
    final theme = Theme.of(context);

    await showModalBottomSheet(
      context: context,
      backgroundColor: theme.cardColor, // FIXED
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Wrap(
            children: [
              ListTile(
                title: Text(AppStrings.text(context, 'profile_photo'),
                    style: TextStyle(fontWeight: FontWeight.bold, color: theme.textTheme.bodyLarge?.color)),
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt, color: _primaryPurple),
                title: Text(AppStrings.text(context, 'take_photo')),
                onTap: () { Navigator.pop(context); _pickImage(ImageSource.camera); },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library, color: _primaryPurple),
                title: Text(AppStrings.text(context, 'choose_gallery')),
                onTap: () { Navigator.pop(context); _pickImage(ImageSource.gallery); },
              ),
              if (_avatarUrl != null || _imageBytes != null)
                ListTile(
                  leading: const Icon(Icons.delete_outline, color: Colors.red),
                  title: Text(AppStrings.text(context, 'remove_photo'), style: const TextStyle(color: Colors.red)),
                  onTap: () { Navigator.pop(context); setState(() { _imageBytes = null; _avatarUrl = null; }); },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    final XFile? pickedFile = await _picker.pickImage(source: source, imageQuality: 80);
    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      setState(() => _imageBytes = bytes);
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      String? avatarToSave = _avatarUrl;
      if (_imageBytes != null) {
        avatarToSave = await _profileService.uploadAvatar(bytes: _imageBytes!, fileExt: 'jpg');
      }
      await _profileService.updateProfile(
        username: _usernameController.text.trim(),
        fullName: _fullNameController.text.trim(),
        age: int.tryParse(_ageController.text.trim()),
        gender: _genderController.text.trim(),
        heightCm: double.tryParse(_heightController.text.trim()),
        weightKg: double.tryParse(_weightController.text.trim()),
        avatarUrl: avatarToSave,
      );
      if (mounted) {
        setState(() { _avatarUrl = avatarToSave; _imageBytes = null; });
        _showMessage(AppStrings.text(context, 'profile_updated_successfully'));
      }
    } catch (e) {
      if (mounted) _showMessage('${AppStrings.text(context, 'failed_to_update_profile')}: $e');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  // --- THEME-AWARE HELPERS ---
  BoxDecoration _cardDecoration(BuildContext context) => BoxDecoration(
    color: Theme.of(context).cardColor,
    borderRadius: BorderRadius.circular(22),
    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 14, offset: const Offset(0, 6))],
  );

  InputDecoration _inputDecoration(BuildContext context, String label, IconData icon) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: isDark ? Colors.white60 : Colors.grey),
      prefixIcon: Icon(icon, color: _primaryPurple),
      filled: true,
      fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade50, // FIXED
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: _primaryPurple, width: 1.5)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = _authService.currentUser;
    final theme = Theme.of(context);
    final textColor = theme.textTheme.bodyLarge?.color;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
          ),
        ),
        child: SafeArea(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator(color: Colors.white))
              : SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  _buildHeader(context),
                  const SizedBox(height: 20),
                  _buildAvatarSection(context, user?.email ?? ''),
                  const SizedBox(height: 18),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: _cardDecoration(context),
                    child: Column(
                      children: [
                        _buildTextField(_usernameController, AppStrings.text(context, 'username'), Icons.person_outline, true),
                        const SizedBox(height: 14),
                        _buildTextField(_fullNameController, AppStrings.text(context, 'full_name'), Icons.badge_outlined, false),
                        const SizedBox(height: 14),
                        _buildTextField(_ageController, AppStrings.text(context, 'age'), Icons.calendar_today, false, isNum: true),
                        const SizedBox(height: 14),
                        _buildGenderLabel(context),
                        _buildGenderSelector(context),
                        const SizedBox(height: 14),
                        _buildTextField(_heightController, AppStrings.text(context, 'height_cm'), Icons.height, false, isNum: true),
                        const SizedBox(height: 14),
                        _buildTextField(_weightController, AppStrings.text(context, 'weight_kg'), Icons.monitor_weight, false, isNum: true),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  _buildSaveButton(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) => Row(
    children: [
      IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back, color: Colors.white)),
      const Spacer(),
      Text(AppStrings.text(context, 'profile'), style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
      const Spacer(),
      IconButton(onPressed: _logout, icon: const Icon(Icons.logout, color: Colors.white)),
    ],
  );

  Widget _buildAvatarSection(BuildContext context, String email) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(20),
    decoration: _cardDecoration(context),
    child: Column(
      children: [
        GestureDetector(
          onTap: _showImageSourcePicker,
          child: Stack(
            children: [
              CircleAvatar(
                radius: 56,
                backgroundColor: _primaryPurple.withOpacity(0.1),
                backgroundImage: _imageBytes != null ? MemoryImage(_imageBytes!) : (_avatarUrl != null ? NetworkImage(_avatarUrl!) : null) as ImageProvider?,
                child: (_imageBytes == null && (_avatarUrl == null || _avatarUrl!.isEmpty)) ? const Icon(Icons.person, size: 58, color: _primaryPurple) : null,
              ),
              Positioned(bottom: 2, right: 2, child: Container(padding: const EdgeInsets.all(8), decoration: const BoxDecoration(color: _primaryPurple, shape: BoxShape.circle), child: const Icon(Icons.camera_alt, color: Colors.white, size: 18))),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(email, style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.6))),
      ],
    ),
  );

  Widget _buildTextField(TextEditingController ctrl, String label, IconData icon, bool required, {bool isNum = false}) {
    return TextFormField(
      controller: ctrl,
      keyboardType: isNum ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
      style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color),
      decoration: _inputDecoration(context, label, icon),
      validator: (val) => (required && (val == null || val.isEmpty)) ? AppStrings.text(context, 'required_field') : null,
    );
  }

  Widget _buildGenderLabel(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(AppStrings.text(context, 'gender'), style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.6), fontSize: 14, fontWeight: FontWeight.bold)),
    ),
  );

  Widget _buildGenderSelector(BuildContext context) {
    final isMale = _genderController.text.toLowerCase() == 'male';
    final isFemale = _genderController.text.toLowerCase() == 'female';
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: theme.brightness == Brightness.dark ? Colors.white.withOpacity(0.05) : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          _genderBtn(context, 'male', Icons.male, isMale, () => setState(() => _genderController.text = 'Male')),
          const SizedBox(width: 8),
          _genderBtn(context, 'female', Icons.female, isFemale, () => setState(() => _genderController.text = 'Female')),
        ],
      ),
    );
  }

  Widget _genderBtn(BuildContext context, String key, IconData icon, bool selected, VoidCallback onTap) => Expanded(
    child: OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 16),
        backgroundColor: selected ? _primaryPurple : Colors.transparent,
        side: BorderSide(color: selected ? _primaryPurple : Colors.transparent),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      onPressed: onTap,
      icon: Icon(icon, color: selected ? Colors.white : Colors.grey),
      label: Text(AppStrings.text(context, key), style: TextStyle(color: selected ? Colors.white : Colors.grey, fontWeight: FontWeight.bold)),
    ),
  );

  Widget _buildSaveButton() => SizedBox(
    width: double.infinity,
    height: 54,
    child: ElevatedButton(
      onPressed: _isSaving ? null : _saveProfile,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: _primaryPurple,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        elevation: 4,
      ),
      child: _isSaving ? const CircularProgressIndicator(color: _primaryPurple) : Text(AppStrings.text(context, 'save_profile'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
    ),
  );

  void _logout() async {
    await _authService.signOut();
    if (mounted) Navigator.of(context).pushReplacementNamed('/auth');
  }
}