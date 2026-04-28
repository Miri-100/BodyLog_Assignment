import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/material.dart'; // Required for debugPrint
import 'package:pedometer/pedometer.dart';
import 'package:permission_handler/permission_handler.dart';

class StepService extends ChangeNotifier {
  final SupabaseClient _supabase = Supabase.instance.client;

  Stream<StepCount>? _stepCountStream;
  int? _previousTotalSteps;

  StepService() {
    initPedometer();
  }

  // --- 1. SENSOR INITIALIZATION ---
  Future<void> initPedometer() async {
    var status = await Permission.activityRecognition.request();
    if (status.isGranted) {
      _stepCountStream = Pedometer.stepCountStream;
      _stepCountStream!.listen(_onData).onError(_onError);
    }
  }

  void _onData(StepCount event) async {
    int currentTotal = event.steps;
    if (_previousTotalSteps == null) {
      _previousTotalSteps = currentTotal;
      return;
    }

    int difference = currentTotal - _previousTotalSteps!;
    if (difference > 0) {
      _previousTotalSteps = currentTotal;
      await _syncToSupabase(difference);
    }
  }

  void _onError(error) => debugPrint("Pedometer Error: $error");

  // --- 2. THE FIXED UPSERT LOGIC (Matches your DB Columns) ---
  Future<void> _syncToSupabase(int stepsTaken) async {
    final user = _supabase.auth.currentUser;
    if (user == null) return;

    final now = DateTime.now();
    final todayStr = "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";

    try {
      // Get current total for today first
      final currentTodayTotal = await getTodaySteps();
      final newTotal = currentTodayTotal + stepsTaken;

      // Use UPSERT to prevent the "duplicate key" error
      await _supabase.from('steps').upsert({
        'user_id': user.id,
        'step_count': newTotal,
        'step_date': todayStr,
        'created_at': DateTime.now().toIso8601String(),
      }, onConflict: 'user_id,step_date');

    } catch (e) {
      debugPrint("Upsert Sync Error: $e");
    }
  }

  // --- 3. DASHBOARD FETCH METHOD ---
  Future<int> getTodaySteps() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return 0;

    final now = DateTime.now();
    final todayStr = "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";

    try {
      final response = await _supabase
          .from('steps')
          .select('step_count')
          .eq('user_id', user.id)
          .eq('step_date', todayStr);

      int total = 0;
      if (response != null) {
        for (var row in response) {
          total += (row['step_count'] as int?) ?? 0;
        }
      }
      return total;
    } catch (e) {
      debugPrint("Dashboard Fetch Error: $e");
      return 0;
    }
  }

  // --- 4. LIVE STREAM FOR UI ---
  Stream<int> getStepsStream() {
    final user = _supabase.auth.currentUser;
    if (user == null) return Stream.value(0);

    return _supabase
        .from('steps')
        .stream(primaryKey: ['id'])
        .eq('user_id', user.id)
        .map((data) {
      final now = DateTime.now();
      final todayStr = "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";

      int total = 0;
      for (var row in data) {
        if (row['step_date'] == todayStr) {
          total += (row['step_count'] as int?) ?? 0;
        }
      }
      return total;
    });
  }
}