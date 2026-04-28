import 'package:bodylog/services/app_strings.dart';
import 'package:bodylog/services/profile_service.dart';
import 'package:flutter/material.dart';

class HealthPage extends StatefulWidget {
  const HealthPage({super.key});

  @override
  State<HealthPage> createState() => _HealthPageState();
}

class _HealthPageState extends State<HealthPage> {
  final ProfileService _profileService = ProfileService();

  final _ageController = TextEditingController();
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();

  String _username = '';
  String? _fullName;
  String _gender = 'Male';
  String _activityLevel = 'Moderately Active';

  bool _isLoading = true;
  bool _isSaving = false;

  double? _bmi;
  String _bmiCategoryKey = 'not_enough_data'; // Store as key for translation
  double? _bmr;
  double? _dailyCalories;

  final Map<String, double> _activityMultipliers = {
    'Sedentary': 1.2,
    'Lightly Active': 1.375,
    'Moderately Active': 1.55,
    'Very Active': 1.725,
  };

  @override
  void initState() {
    super.initState();
    _loadProfileData();
  }

  Future<void> _loadProfileData() async {
    try {
      final profile = await _profileService.getProfile();

      if (profile != null) {
        _username = profile['username'] ?? '';
        _fullName = profile['full_name'];

        _ageController.text = profile['age']?.toString() ?? '';
        _heightController.text = profile['height_cm']?.toString() ?? '';
        _weightController.text = profile['weight_kg']?.toString() ?? '';

        final gender = (profile['gender'] ?? '').toString().trim();
        if (gender.isNotEmpty) {
          _gender = gender[0].toUpperCase() + gender.substring(1).toLowerCase();
        }
      }

      _calculateHealthData();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${AppStrings.text(context, 'failed_to_load_profile')}: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _calculateHealthData() {
    final age = int.tryParse(_ageController.text.trim());
    final heightCm = double.tryParse(_heightController.text.trim());
    final weightKg = double.tryParse(_weightController.text.trim());

    double? bmi;
    String bmiKey = 'not_enough_data';
    double? bmr;
    double? dailyCalories;

    if (heightCm != null && weightKg != null && heightCm > 0 && weightKg > 0) {
      final heightM = heightCm / 100;
      bmi = weightKg / (heightM * heightM);

      if (bmi < 18.5) {
        bmiKey = 'underweight';
      } else if (bmi < 25) {
        bmiKey = 'normal';
      } else if (bmi < 30) {
        bmiKey = 'overweight';
      } else {
        bmiKey = 'obese';
      }
    }

    if (age != null && heightCm != null && weightKg != null && age > 0) {
      if (_gender.toLowerCase() == 'male') {
        bmr = (10 * weightKg!) + (6.25 * heightCm!) - (5 * age) + 5;
      } else {
        bmr = (10 * weightKg!) + (6.25 * heightCm!) - (5 * age) - 161;
      }

      final multiplier = _activityMultipliers[_activityLevel] ?? 1.55;
      dailyCalories = bmr * multiplier;
    }

    setState(() {
      _bmi = bmi;
      _bmiCategoryKey = bmiKey;
      _bmr = bmr;
      _dailyCalories = dailyCalories;
    });
  }

  Future<void> _saveHealthProfileData() async {
    setState(() => _isSaving = true);
    try {
      await _profileService.updateProfile(
        username: _username,
        fullName: _fullName,
        age: int.tryParse(_ageController.text.trim()),
        gender: _gender,
        heightCm: double.tryParse(_heightController.text.trim()),
        weightKg: double.tryParse(_weightController.text.trim()),
      );

      _calculateHealthData();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppStrings.text(context, 'profile_data_updated_successfully'))),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${AppStrings.text(context, 'failed_to_update_profile_data')}: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  String _healthTip() {
    if (_bmi == null || _dailyCalories == null) {
      return AppStrings.text(context, 'health_tip_missing');
    }
    if (_bmi! < 18.5) return AppStrings.text(context, 'health_tip_underweight');
    if (_bmi! < 25) return AppStrings.text(context, 'health_tip_normal');
    if (_bmi! < 30) return AppStrings.text(context, 'health_tip_overweight');
    return AppStrings.text(context, 'health_tip_obese');
  }

  // --- THEME-AWARE HELPERS ---

  InputDecoration _inputDecoration(BuildContext context, String label, IconData icon) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: isDark ? Colors.white70 : Colors.black54),
      prefixIcon: Icon(icon, color: const Color(0xFF764BA2)),
      filled: true,
      fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade50,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
    );
  }

  BoxDecoration _cardDecoration(BuildContext context) {
    return BoxDecoration(
      color: Theme.of(context).cardColor,
      borderRadius: BorderRadius.circular(20),
      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 12, offset: const Offset(0, 4))],
    );
  }

  Widget _summaryStat(BuildContext context, String title, String value, String subtitle) {
    final theme = Theme.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF764BA2).withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Text(title, textAlign: TextAlign.center, style: TextStyle(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7), fontSize: 12, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(value, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF764BA2), fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(subtitle, textAlign: TextAlign.center, style: TextStyle(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.6), fontSize: 11)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textColor = theme.textTheme.bodyLarge?.color;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(AppStrings.text(context, 'Health Tracking')),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
      ),
      extendBodyBehindAppBar: true,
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppStrings.text(context, 'Your Health Summary'), style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Text(AppStrings.text(context, 'Health Summary'), style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 14)),
                const SizedBox(height: 18),

                // OVERVIEW CARD
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: _cardDecoration(context),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(AppStrings.text(context, 'Health Overview'), style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor)),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          _summaryStat(context, AppStrings.text(context, 'BMI Label'), _bmi != null ? _bmi!.toStringAsFixed(1) : '--', AppStrings.text(context, _bmiCategoryKey)),
                          const SizedBox(width: 10),
                          _summaryStat(context, AppStrings.text(context, 'Daily Calories'), _dailyCalories != null ? _dailyCalories!.round().toString() : '--', 'kcal/day'),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // BMI SECTION
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: _cardDecoration(context),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionHeader(Icons.monitor_weight_outlined, AppStrings.text(context, 'BMI Calculator'), textColor),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _heightController,
                        style: TextStyle(color: textColor),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: _inputDecoration(context, AppStrings.text(context, 'Height(cm)'), Icons.height),
                        onChanged: (_) => _calculateHealthData(),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _weightController,
                        style: TextStyle(color: textColor),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: _inputDecoration(context, AppStrings.text(context, 'Weight(kg)'), Icons.monitor_weight),
                        onChanged: (_) => _calculateHealthData(),
                      ),
                      const SizedBox(height: 16),
                      _resultDisplay(context, '${AppStrings.text(context, 'BMI Label')}: ${_bmi?.toStringAsFixed(1) ?? '--'}', '${AppStrings.text(context, 'category')}: ${AppStrings.text(context, _bmiCategoryKey)}'),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // CALORIES SECTION
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: _cardDecoration(context),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionHeader(Icons.local_fire_department_outlined, AppStrings.text(context, 'Calories Calculator'), textColor),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _ageController,
                        style: TextStyle(color: textColor),
                        keyboardType: TextInputType.number,
                        decoration: _inputDecoration(context, AppStrings.text(context, 'age'), Icons.calendar_today),
                        onChanged: (_) => _calculateHealthData(),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: _gender,
                        dropdownColor: theme.cardColor,
                        style: TextStyle(color: textColor),
                        decoration: _inputDecoration(context, AppStrings.text(context, 'gender'), Icons.wc_outlined),
                        items: ['Male', 'Female'].map((g) => DropdownMenuItem(value: g, child: Text(AppStrings.text(context, g.toLowerCase())))).toList(),
                        onChanged: (value) { if (value != null) { setState(() => _gender = value); _calculateHealthData(); } },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: _activityLevel,
                        dropdownColor: theme.cardColor,
                        style: TextStyle(color: textColor),
                        decoration: _inputDecoration(context, AppStrings.text(context, 'Activity Level'), Icons.directions_run),
                        items: _activityMultipliers.keys.map((level) => DropdownMenuItem(value: level, child: Text(AppStrings.text(context, level.toLowerCase().replaceAll(' ', '_'))))).toList(),
                        onChanged: (value) { if (value != null) { setState(() => _activityLevel = value); _calculateHealthData(); } },
                      ),
                      const SizedBox(height: 16),
                      _resultDisplay(context, '${AppStrings.text(context, 'bmr')}: ${_bmr?.round() ?? '--'} kcal', '${AppStrings.text(context, 'Estimated Daily Calories')}: ${_dailyCalories?.round() ?? '--'} kcal'),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // TIPS SECTION
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: _cardDecoration(context),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionHeader(Icons.tips_and_updates_outlined, AppStrings.text(context, 'Health Tips'), textColor),
                      const SizedBox(height: 14),
                      Text(_healthTip(), style: TextStyle(fontSize: 14, height: 1.5, color: textColor)),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: _isSaving ? null : _saveHealthProfileData,
                    icon: _isSaving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Color(0xFF764BA2), strokeWidth: 2)) : const Icon(Icons.save_outlined),
                    label: Text(_isSaving ? '...' : AppStrings.text(context, 'Update Profile Data'), style: const TextStyle(fontSize: 16)),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: const Color(0xFF764BA2), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionHeader(IconData icon, String title, Color? color) => Row(children: [Icon(icon, color: const Color(0xFF764BA2)), const SizedBox(width: 8), Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color))]);

  Widget _resultDisplay(BuildContext ctx, String t1, String t2) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: const Color(0xFF764BA2).withOpacity(0.08), borderRadius: BorderRadius.circular(14)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(t1, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF764BA2))),
        const SizedBox(height: 6),
        Text(t2, style: TextStyle(fontSize: 14, color: Theme.of(ctx).textTheme.bodyLarge?.color)),
      ],
    ),
  );
}