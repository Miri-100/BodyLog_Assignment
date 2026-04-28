import 'package:bodylog/screens/goals.dart';
import 'package:bodylog/screens/health.dart';
import 'package:bodylog/screens/profile.dart';
import 'package:bodylog/screens/settings.dart';
import 'package:bodylog/screens/workout.dart';
import 'package:bodylog/screens/timer.dart';
import 'package:bodylog/screens/step.dart';
import 'package:bodylog/services/step_service.dart';
import 'package:bodylog/services/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class DashboardData {
  final String email;
  final int todayWorkoutCount;
  final int todayCalories;
  final int todayMinutes;
  final int todaySteps;
  final int weeklyMinutes;
  final List<double> weeklyDurations;
  final int activeGoals;
  final int completedGoals;
  final double avgGoalProgress;
  final double? bmi;
  final double? weightKg;

  DashboardData({
    required this.email,
    required this.todayWorkoutCount,
    required this.todayCalories,
    required this.todayMinutes,
    required this.todaySteps,
    required this.weeklyMinutes,
    required this.weeklyDurations,
    required this.activeGoals,
    required this.completedGoals,
    required this.avgGoalProgress,
    required this.bmi,
    required this.weightKg,
  });
}

class _DashboardPageState extends State<DashboardPage> {
  int _selectedIndex = 0;
  late Future<DashboardData> _dashboardFuture;
  final StepService _stepService = StepService();
  final SupabaseClient _client = Supabase.instance.client;

  late List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _dashboardFuture = _loadDashboardData();

    // Initialize the tabs
    _pages = [
      _buildDashboardContent(), // Tab 0: Home/Dashboard
      const WorkoutsPage(),     // Tab 1: Workouts
      const TimerPage(),        // Tab 2: Timer
      const GoalsPage(),        // Tab 3: Goals
      const ProfilePage(),      // Tab 4: Profile
    ];
  }

  void _refreshDashboard() {
    setState(() {
      _dashboardFuture = _loadDashboardData();
      _pages[0] = _buildDashboardContent();
    });
  }

  void _onBottomNavTap(int index) {
    if (_selectedIndex == index) return;
    setState(() {
      _selectedIndex = index;
    });

    if (index == 0) {
      _refreshDashboard();
    }
  }

  Future<DashboardData> _loadDashboardData() async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('User not logged in');

    final now = DateTime.now();
    final todayDate = DateTime(now.year, now.month, now.day);
    final weekStart = todayDate.subtract(Duration(days: now.weekday - 1));

    Map<String, dynamic>? profile;
    try {
      profile = await _client.from('profiles').select().eq('id', user.id).maybeSingle();
    } catch (_) {}

    final double? h = _toDouble(profile?['height_cm']);
    final double? w = _toDouble(profile?['weight_kg']);

    double? bmiValue;
    if (h != null && w != null && h > 0) {
      bmiValue = w / ((h / 100) * (h / 100));
    }

    final currentSteps = await _stepService.getTodaySteps();

    final workoutsRaw = await _client
        .from('workouts')
        .select()
        .eq('user_id', user.id)
        .gte('created_at', weekStart.toIso8601String());

    final workouts = List<Map<String, dynamic>>.from(workoutsRaw);

    int todayWorkouts = 0, todayKcal = 0, todayMins = 0, weeklyMins = 0;
    final weeklyDurations = List<double>.filled(7, 0);

    for (final workout in workouts) {
      final calories = _toInt(workout['calories']) ?? 0;
      final duration = _toInt(workout['duration']) ?? 0;
      final createdAt = DateTime.tryParse(workout['created_at']?.toString() ?? '');

      if (createdAt != null) {
        final localDate = createdAt.toLocal();
        final workoutDay = DateTime(localDate.year, localDate.month, localDate.day);

        weeklyMins += duration;
        weeklyDurations[localDate.weekday - 1] += duration.toDouble();

        if (workoutDay.isAtSameMomentAs(todayDate)) {
          todayWorkouts++;
          todayKcal += calories;
          todayMins += duration;
        }
      }
    }

    // Goals calculation logic
    final goalsRaw = await _client.from('goals').select().eq('user_id', user.id);
    final goals = List<Map<String, dynamic>>.from(goalsRaw);
    double totalProg = 0;
    int progCount = 0, activeG = 0, completedG = 0;

    for (final goal in goals) {
      final target = _toDouble(goal['target_value']) ?? 0;
      if (target > 0) {
        double current = 0;
        final type = goal['goal_type']?.toString();
        if (type == 'workouts_per_week') current = workouts.length.toDouble();
        else if (type == 'minutes_per_week') current = weeklyMins.toDouble();

        double progress = (current / target).clamp(0.0, 1.0);
        totalProg += progress;
        progCount++;
        if (progress >= 1.0) completedG++; else activeG++;
      }
    }

    return DashboardData(
      email: user.email ?? 'Hoon',
      todayWorkoutCount: todayWorkouts,
      todayCalories: todayKcal,
      todayMinutes: todayMins,
      todaySteps: currentSteps,
      weeklyMinutes: weeklyMins,
      weeklyDurations: weeklyDurations,
      activeGoals: activeG,
      completedGoals: completedG,
      avgGoalProgress: progCount > 0 ? totalProg / progCount : 0.0,
      bmi: bmiValue,
      weightKg: w,
    );
  }

  int? _toInt(dynamic v) => v is int ? v : int.tryParse(v?.toString() ?? '');
  double? _toDouble(dynamic v) => v is double ? v : double.tryParse(v?.toString() ?? '');

  @override
  Widget build(BuildContext context) {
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
          child: Column(
            children: [
              // 1. The Main Content Area (Swaps between tabs)
              Expanded(
                child: IndexedStack(
                  index: _selectedIndex,
                  children: _pages,
                ),
              ),
              // 2. The Persistent Bottom Nav Bar
              _buildBottomNavBar(context),
            ],
          ),
        ),
      ),
    );
  }

  // --- HOME / DASHBOARD TAB CONTENT ---
  Widget _buildDashboardContent() {
    return FutureBuilder<DashboardData>(
      future: _dashboardFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Colors.white));
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error loading dashboard', style: const TextStyle(color: Colors.white)));
        }

        final data = snapshot.data!;
        final textColor = Theme.of(context).textTheme.bodyLarge?.color;

        return RefreshIndicator(
          onRefresh: () async => _refreshDashboard(),
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(context),
                const SizedBox(height: 20),
                _buildWelcome(context, data),
                const SizedBox(height: 20),
                _buildOverviewCard(context, data),
                const SizedBox(height: 18),
                _buildQuickActions(context, data),
                const SizedBox(height: 18),
                _infoCard(
                    context,
                    AppStrings.text(context, 'training_load'),
                    Icons.fitness_center,
                    Colors.deepPurple,
                    Text('${data.weeklyMinutes} ${AppStrings.text(context, 'min_short')}', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: textColor))
                ),
                const SizedBox(height: 14),
                _infoCard(
                    context,
                    AppStrings.text(context, 'goal_status'),
                    Icons.flag,
                    Colors.green,
                    LinearProgressIndicator(value: data.avgGoalProgress, minHeight: 8, borderRadius: BorderRadius.circular(8), backgroundColor: Colors.grey.withOpacity(0.2), valueColor: const AlwaysStoppedAnimation(Color(0xFF764BA2)))
                ),
                const SizedBox(height: 14),
                _infoCard(
                    context,
                    AppStrings.text(context, 'body_metrics'),
                    Icons.monitor_weight,
                    Colors.orange,
                    Text('${AppStrings.text(context, 'weight_kg')}: ${data.weightKg?.toStringAsFixed(1) ?? '--'}', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor))
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // --- UI COMPONENTS ---
  Widget _buildHeader(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      _circleIconButton(
          icon: Icons.settings_outlined,
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsPage())).then((_) => _refreshDashboard())
      ),
      Text(AppStrings.text(context, 'dashboard'), style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
      _circleIconButton(icon: Icons.refresh, onTap: _refreshDashboard),
    ],
  );

  Widget _buildWelcome(BuildContext context, DashboardData data) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(AppStrings.text(context, 'welcome_back'), style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 16)),
      Text(data.email, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
    ],
  );

  Widget _buildOverviewCard(BuildContext context, DashboardData data) => Container(
    padding: const EdgeInsets.all(20),
    decoration: _cardDecoration(context),
    child: Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(AppStrings.text(context, 'today_overview'), style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Theme.of(context).textTheme.bodyLarge?.color)),
            const Icon(Icons.calendar_today_rounded, color: Color(0xFF764BA2), size: 20),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            StreamBuilder<int>(
              stream: _stepService.getStepsStream(),
              initialData: data.todaySteps,
              builder: (context, snapshot) => _overviewStat(context, Icons.directions_walk, Colors.blue, '${snapshot.data}', AppStrings.text(context, 'steps')),
            ),
            _overviewStat(context, Icons.fitness_center, Colors.green, '${data.todayWorkoutCount}', AppStrings.text(context, 'workouts')),
            _buildKcalCircle(context, data),
            _overviewStat(context, Icons.timer_outlined, Colors.pink, '${data.todayMinutes}', AppStrings.text(context, 'min_short')),
          ],
        ),
      ],
    ),
  );

  Widget _buildQuickActions(BuildContext context, DashboardData data) => Row(
    children: [
      Expanded(
          child: _actionCard(
              context,
              AppStrings.text(context, 'steps'),
              AppStrings.text(context, 'daily_steps'),
              Icons.directions_walk,
              Colors.orange,
                  () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StepsPage())).then((_) => _refreshDashboard())
          )
      ),
      const SizedBox(width: 12),
      Expanded(
          child: _actionCard(
              context,
              AppStrings.text(context, 'health'),
              data.bmi != null ? 'BMI ${data.bmi!.toStringAsFixed(1)}' : '--',
              Icons.favorite,
              Colors.pink,
                  () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HealthPage())).then((_) => _refreshDashboard())
          )
      ),
    ],
  );

  Widget _buildBottomNavBar(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
          color: theme.canvasColor.withOpacity(0.95),
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 10)]
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _bottomNavItem(context, Icons.home_rounded, 'home', 0),
          _bottomNavItem(context, Icons.fitness_center, 'workouts', 1),
          _bottomNavItem(context, Icons.timer_outlined, 'timer', 2),
          _bottomNavItem(context, Icons.flag, 'goals', 3),
          _bottomNavItem(context, Icons.person_outline, 'profile', 4),
        ],
      ),
    );
  }

  // --- HELPERS ---

  BoxDecoration _cardDecoration(BuildContext context) => BoxDecoration(
      color: Theme.of(context).cardColor,
      borderRadius: BorderRadius.circular(20),
      boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 14, offset: Offset(0, 6))]
  );

  Widget _overviewStat(BuildContext context, IconData i, Color c, String v, String l) => Column(
      children: [
        Icon(i, color: c, size: 18),
        const SizedBox(height: 6),
        Text(v, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Theme.of(context).textTheme.bodyLarge?.color)),
        Text(l, style: const TextStyle(fontSize: 10, color: Colors.grey))
      ]
  );

  Widget _actionCard(BuildContext context, String t, String s, IconData i, Color c, VoidCallback onTap) => InkWell(
      onTap: onTap,
      child: Container(
          padding: const EdgeInsets.all(16),
          decoration: _cardDecoration(context),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(backgroundColor: c.withOpacity(0.1), child: Icon(i, color: c)),
                const SizedBox(height: 12),
                Text(t, style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).textTheme.bodyLarge?.color)),
                Text(s, style: const TextStyle(fontSize: 10, color: Colors.grey))
              ]
          )
      )
  );

  Widget _bottomNavItem(BuildContext context, IconData i, String key, int idx) {
    final isSelected = _selectedIndex == idx;
    return InkWell(
      onTap: () => _onBottomNavTap(idx),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(i, color: isSelected ? const Color(0xFF764BA2) : Colors.grey),
          Text(
              AppStrings.text(context, key),
              style: TextStyle(color: isSelected ? const Color(0xFF764BA2) : Colors.grey, fontSize: 11)
          ),
        ],
      ),
    );
  }

  Widget _circleIconButton({required IconData icon, required VoidCallback onTap}) => InkWell(
      onTap: onTap,
      child: Container(
          width: 40, height: 40,
          decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), shape: BoxShape.circle),
          child: Icon(icon, color: Colors.white)
      )
  );

  Widget _infoCard(BuildContext context, String t, IconData i, Color c, Widget ch) => Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(top: 10),
      decoration: _cardDecoration(context),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
                children: [
                  Icon(i, color: c, size: 18),
                  const SizedBox(width: 8),
                  Text(t, style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).textTheme.bodyLarge?.color))
                ]
            ),
            const SizedBox(height: 14),
            ch
          ]
      )
  );

  Widget _buildKcalCircle(BuildContext context, DashboardData data) => Stack(
    alignment: Alignment.center,
    children: [
      SizedBox(
          width: 80, height: 80,
          child: CircularProgressIndicator(
              value: data.avgGoalProgress,
              strokeWidth: 6,
              backgroundColor: Colors.grey.withOpacity(0.1),
              valueColor: const AlwaysStoppedAnimation(Color(0xFF764BA2))
          )
      ),
      Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${data.todayCalories}', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Theme.of(context).textTheme.bodyLarge?.color)),
            Text(AppStrings.text(context, 'kcal'), style: const TextStyle(fontSize: 10, color: Colors.grey))
          ]
      ),
    ],
  );
}