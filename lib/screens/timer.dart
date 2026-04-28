import 'package:flutter/material.dart';
import 'package:bodylog/services/timer_service.dart';
import 'package:bodylog/services/app_strings.dart';

class TimerPage extends StatefulWidget {
  const TimerPage({super.key});

  @override
  State<TimerPage> createState() => _TimerPageState();
}

class _TimerPageState extends State<TimerPage> {
  final TimerService _timerService = TimerService();

  @override
  void initState() {
    super.initState();
    _timerService.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _timerService.dispose();
    super.dispose();
  }

  void _showTimeUpDialog() {
    final theme = Theme.of(context);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: theme.cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(AppStrings.text(context, 'times_up')),
        content: Text(AppStrings.text(context, 'rest_finished_msg')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
                AppStrings.text(context, 'lets_go'),
                style: const TextStyle(color: Color(0xFF8B51E5), fontWeight: FontWeight.bold)
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Column(
        children: [
          _buildHeader(context),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildTimerDisplay(context),
                const SizedBox(height: 40),
                _buildPresets(context),
                const SizedBox(height: 60),
                _buildControls(context),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- HEADER SECTION ---
  Widget _buildHeader(BuildContext context) => Container(
    padding: const EdgeInsets.only(top: 60, left: 20, right: 20, bottom: 25),
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
        begin: Alignment.topLeft, end: Alignment.bottomRight,
      ),
    ),
    child: Row(
      children: [
        if (Navigator.canPop(context))
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: const Icon(Icons.arrow_back, color: Colors.white),
          ),
        if (Navigator.canPop(context)) const SizedBox(width: 15),
        Text(
            AppStrings.text(context, 'Rest/Warmup timer'),
            style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)
        ),
      ],
    ),
  );

  // --- TIMER CIRCLE ---
  Widget _buildTimerDisplay(BuildContext context) {
    final theme = Theme.of(context);
    return Stack(
      alignment: Alignment.center,
      children: [
        SizedBox(
          width: 260, height: 260,
          child: CircularProgressIndicator(
            value: _timerService.progress,
            strokeWidth: 10,
            backgroundColor: theme.dividerColor,
            valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF8B51E5)),
          ),
        ),
        Text(
          _timerService.formattedTime,
          style: TextStyle(
              fontSize: 65,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
              color: theme.textTheme.bodyLarge?.color
          ),
        ),
      ],
    );
  }

  // --- PRESET CHIPS ---
  Widget _buildPresets(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [30, 60, 90, 120, 300].map((sec) {
          String label = sec < 60 ? '${sec}s' : (sec % 60 == 0 ? '${sec ~/ 60}m' : '${sec ~/ 60}m${sec % 60}s');
          return Padding(
            padding: const EdgeInsets.only(right: 10),
            child: ChoiceChip(
              label: Text(label),
              selected: _timerService.secondsRemaining == sec,
              onSelected: (_) => _timerService.setPreset(sec),
              selectedColor: const Color(0xFF8B51E5).withOpacity(0.2),
              backgroundColor: theme.cardColor,
              labelStyle: TextStyle(
                  color: _timerService.secondsRemaining == sec
                      ? const Color(0xFF8B51E5)
                      : theme.textTheme.bodyMedium?.color
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // --- CONTROL BUTTONS ---
  Widget _buildControls(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _actionBtn(Icons.refresh, Colors.grey, _timerService.reset, isDark),
        const SizedBox(width: 30),
        _actionBtn(
          _timerService.isRunning ? Icons.pause_rounded : Icons.play_arrow_rounded,
          const Color(0xFF8B51E5),
              () => _timerService.toggleTimer(onFinished: _showTimeUpDialog),
          isDark,
          isLarge: true,
        ),
        const SizedBox(width: 30),
        _actionBtn(Icons.stop_rounded, Colors.redAccent, _timerService.jumpToZero, isDark),
      ],
    );
  }

  Widget _actionBtn(IconData icon, Color color, VoidCallback onTap, bool isDark, {bool isLarge = false}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(isLarge ? 20 : 15),
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withOpacity(0.9) : Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8, offset: const Offset(0, 4))
          ],
        ),
        child: Icon(icon, color: color, size: isLarge ? 45 : 28),
      ),
    );
  }
}