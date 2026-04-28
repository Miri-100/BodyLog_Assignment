import 'package:flutter/material.dart';
import 'package:bodylog/services/step_service.dart';
import 'package:bodylog/services/app_strings.dart';

class StepsPage extends StatefulWidget {
  const StepsPage({super.key});

  @override
  State<StepsPage> createState() => _StepsPageState();
}

class _StepsPageState extends State<StepsPage> {
  final StepService _stepService = StepService();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.only(top: 60, left: 20, right: 20, bottom: 25),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
              ),
            ),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                ),
                Text(
                  AppStrings.text(context, 'daily_steps'),
                  style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),

          Expanded(
            child: StreamBuilder<int>(
              stream: _stepService.getStepsStream(),
              builder: (context, snapshot) {
                final steps = snapshot.data ?? 0;
                final calories = (steps * 0.04).toStringAsFixed(1);

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      _buildBigStepCircle(context, steps),
                      const SizedBox(height: 30),
                      _buildStepDetailCard(context, Icons.fireplace, Colors.orange, AppStrings.text(context, 'calories_burned'), '$calories kcal'),
                      const SizedBox(height: 15),
                      _buildStepDetailCard(context, Icons.speed, Colors.blue, AppStrings.text(context, 'distance'), '${(steps * 0.0008).toStringAsFixed(2)} km'),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBigStepCircle(BuildContext context, int steps) {
    return Container(
      width: 280,
      height: 280,
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 20)],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.directions_walk, size: 50, color: Color(0xFF764BA2)),
          Text('$steps', style: TextStyle(fontSize: 50, fontWeight: FontWeight.bold, color: Theme.of(context).textTheme.bodyLarge?.color)),
          Text(AppStrings.text(context, 'steps'), style: const TextStyle(color: Colors.grey, fontSize: 16)),
        ],
      ),
    );
  }

  Widget _buildStepDetailCard(BuildContext context, IconData icon, Color color, String title, String value) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          CircleAvatar(backgroundColor: color.withOpacity(0.1), child: Icon(icon, color: color)),
          const SizedBox(width: 15),
          Text(title, style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color)),
          const Spacer(),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        ],
      ),
    );
  }
}