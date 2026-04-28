import 'package:bodylog/services/app_strings.dart';
import 'package:bodylog/services/goal_service.dart';
import 'package:bodylog/widgets/app_gradient_background.dart';
import 'package:flutter/material.dart';

class GoalsPage extends StatefulWidget {
  const GoalsPage({super.key});

  @override
  State<GoalsPage> createState() => _GoalsPageState();
}

class _GoalsPageState extends State<GoalsPage> {
  final GoalService _goalService = GoalService();
  List<Map<String, dynamic>> _goals = [];
  bool _isLoading = true;

  static const Color _primaryPurple = Color(0xFF764BA2);

  @override
  void initState() {
    super.initState();
    _loadGoals();
  }

  Future<void> _loadGoals() async {
    try {
      final goals = await _goalService.getGoals();
      final List<Map<String, dynamic>> processedGoals = [];

      for (final goal in goals) {
        final goalType = goal['goal_type']?.toString() ?? '';
        final target = ((goal['target_value'] ?? 0) as num).toDouble();
        final current = await _goalService.calculateCurrentProgress(goalType);

        double progress = (target > 0) ? (current / target).clamp(0.0, 1.0) : 0.0;
        final status = progress >= 1 ? 'completed' : (goal['status'] ?? 'active');

        processedGoals.add({
          ...goal,
          'current_value': current,
          'progress': progress,
          'display_status': status,
        });
      }

      if (mounted) {
        setState(() {
          _goals = processedGoals;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showMessage('${AppStrings.text(context, 'operation_failed')}: $e');
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  String _goalTypeLabel(String goalType) {
    switch (goalType) {
      case 'workouts_per_week': return AppStrings.text(context, 'workouts_per_week');
      case 'calories_per_week': return AppStrings.text(context, 'calories_per_week');
      case 'minutes_per_week': return AppStrings.text(context, 'minutes_per_week');
      case 'weight_target': return AppStrings.text(context, 'weight_target');
      default: return goalType;
    }
  }

  String _goalUnit(String goalType) {
    switch (goalType) {
      case 'workouts_per_week': return AppStrings.text(context, 'workouts');
      case 'calories_per_week': return 'kcal';
      case 'minutes_per_week': return AppStrings.text(context, 'min_short');
      case 'weight_target': return 'kg';
      default: return '';
    }
  }

  String _motivationText(double progress) {
    if (progress >= 1) return AppStrings.text(context, 'great_job_goal_completed');
    if (progress >= 0.75) return AppStrings.text(context, 'almost_there');
    if (progress >= 0.5) return AppStrings.text(context, 'doing_well');
    if (progress > 0) return AppStrings.text(context, 'nice_start');
    return AppStrings.text(context, 'start_today');
  }

  // --- THEME-AWARE BOTTOM SHEET ---
  Future<void> _showGoalBottomSheet({Map<String, dynamic>? goal}) async {
    final bool isEdit = goal != null;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final theme = Theme.of(context);

    String selectedGoalType = goal?['goal_type'] ?? 'workouts_per_week';
    final targetController = TextEditingController(text: goal?['target_value']?.toString() ?? '');
    String selectedStatus = goal?['status'] ?? 'active';
    DateTime? startDate = goal?['start_date'] != null ? DateTime.tryParse(goal!['start_date']) : DateTime.now();
    DateTime? endDate = goal?['end_date'] != null ? DateTime.tryParse(goal!['end_date']) : null;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Container(
              padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(context).viewInsets.bottom + 20),
              decoration: BoxDecoration(
                color: theme.cardColor, // FIXED: Now uses Dark Theme background
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(child: Container(width: 42, height: 5, decoration: BoxDecoration(color: Colors.grey.withOpacity(0.3), borderRadius: BorderRadius.circular(10)))),
                    const SizedBox(height: 16),
                    Text(
                      isEdit ? AppStrings.text(context, 'edit_goal') : AppStrings.text(context, 'create_goal'),
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: theme.textTheme.bodyLarge?.color),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: selectedGoalType,
                      dropdownColor: theme.cardColor,
                      decoration: InputDecoration(labelText: AppStrings.text(context, 'goal_type'), border: OutlineInputBorder(borderRadius: BorderRadius.circular(14))),
                      items: ['workouts_per_week', 'calories_per_week', 'minutes_per_week', 'weight_target'].map((type) =>
                          DropdownMenuItem(value: type, child: Text(_goalTypeLabel(type)))).toList(),
                      onChanged: (value) => setSheetState(() => selectedGoalType = value!),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: targetController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      style: TextStyle(color: theme.textTheme.bodyLarge?.color),
                      decoration: InputDecoration(labelText: '${AppStrings.text(context, 'target_value')} (${_goalUnit(selectedGoalType)})', border: OutlineInputBorder(borderRadius: BorderRadius.circular(14))),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: _primaryPurple, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                        onPressed: () async {
                          final target = double.tryParse(targetController.text.trim());
                          if (target == null || target <= 0) return;

                          if (isEdit) {
                            await _goalService.updateGoal(id: goal['id'], goalType: selectedGoalType, targetValue: target, startDate: startDate, endDate: endDate, status: selectedStatus);
                          } else {
                            await _goalService.addGoal(goalType: selectedGoalType, targetValue: target, startDate: startDate, endDate: endDate);
                          }
                          Navigator.pop(context);
                          _loadGoals();
                        },
                        child: Text(isEdit ? AppStrings.text(context, 'update_goal') : AppStrings.text(context, 'create_goal')),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // FIXED: Pulls color from Theme
  BoxDecoration _cardDecoration(BuildContext context) {
    return BoxDecoration(
      color: Theme.of(context).cardColor,
      borderRadius: BorderRadius.circular(20),
      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 12, offset: const Offset(0, 4))],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textColor = theme.textTheme.bodyLarge?.color;
    final softText = theme.textTheme.bodyMedium?.color?.withOpacity(0.7);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AppGradientBackground(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator(color: Colors.white))
            : Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadGoals,
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  children: [
                    Text(AppStrings.text(context, 'goals_subtitle'), style: TextStyle(color: Colors.white.withOpacity(0.92), fontSize: 15)),
                    const SizedBox(height: 16),
                    _buildOverview(context),
                    const SizedBox(height: 18),
                    if (_goals.isEmpty) _buildEmptyState(context)
                    else ..._goals.map((goal) => _buildGoalCard(context, goal, textColor, softText)).toList(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: theme.cardColor,
        foregroundColor: _primaryPurple,
        onPressed: () => _showGoalBottomSheet(),
        icon: const Icon(Icons.add),
        label: Text(AppStrings.text(context, 'add_goal')),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
    child: Row(
      children: [
        IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back, color: Colors.white)),
        Expanded(child: Text(AppStrings.text(context, 'my_goals'), textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold))),
        const SizedBox(width: 48),
      ],
    ),
  );

  Widget _buildOverview(BuildContext context) {
    final theme = Theme.of(context);
    final active = _goals.where((g) => g['display_status'] == 'active').length;
    final completed = _goals.where((g) => g['display_status'] == 'completed').length;
    double totalProg = _goals.isEmpty ? 0 : _goals.map((g) => g['progress'] as double).reduce((a, b) => a + b) / _goals.length;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(AppStrings.text(context, 'goals_overview'), style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: theme.textTheme.bodyLarge?.color)),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _summaryBox(context, AppStrings.text(context, 'active'), '$active', Colors.blue)),
              const SizedBox(width: 10),
              Expanded(child: _summaryBox(context, AppStrings.text(context, 'completed'), '$completed', Colors.green)),
              const SizedBox(width: 10),
              Expanded(child: _summaryBox(context, AppStrings.text(context, 'progress'), '${(totalProg * 100).toStringAsFixed(0)}%', _primaryPurple)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGoalCard(BuildContext context, Map<String, dynamic> goal, Color? textColor, Color? softText) {
    final progress = (goal['progress'] ?? 0.0) as double;
    final current = (goal['current_value'] ?? 0.0) as double;
    final target = ((goal['target_value'] ?? 0) as num).toDouble();
    final type = goal['goal_type']?.toString() ?? '';
    final status = goal['display_status']?.toString() ?? 'active';

    Color statusColor = status == 'completed' ? Colors.green : (status == 'paused' ? Colors.grey : _primaryPurple);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(_goalTypeLabel(type), style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor))),
              PopupMenuButton<String>(
                onSelected: (val) => val == 'edit' ? _showGoalBottomSheet(goal: goal) : _goalService.deleteGoal(goal['id']).then((_) => _loadGoals()),
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'edit', child: Text(AppStrings.text(context, 'edit_goal'))),
                  PopupMenuItem(value: 'delete', child: Text(AppStrings.text(context, 'delete'))),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text('${AppStrings.text(context, 'target')}: ${target.toStringAsFixed(0)} ${_goalUnit(type)}', style: TextStyle(color: softText, fontSize: 13)),
          Text('${AppStrings.text(context, 'current')}: ${current.toStringAsFixed(0)} ${_goalUnit(type)}', style: TextStyle(color: softText, fontSize: 13)),
          const SizedBox(height: 12),
          LinearProgressIndicator(value: progress, minHeight: 10, borderRadius: BorderRadius.circular(12), backgroundColor: Colors.grey.withOpacity(0.2), valueColor: AlwaysStoppedAnimation(statusColor)),
          const SizedBox(height: 10),
          Text('${(progress * 100).toStringAsFixed(1)}% ${AppStrings.text(context, 'complete')}', style: TextStyle(color: textColor, fontWeight: FontWeight.w600)),
          Text(_motivationText(progress), style: TextStyle(color: softText, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _summaryBox(BuildContext context, String t, String v, Color c) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: c.withOpacity(0.08), borderRadius: BorderRadius.circular(16)),
    child: Column(children: [
      Text(t, style: TextStyle(fontSize: 11, color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.6), fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      Text(v, style: TextStyle(fontSize: 18, color: c, fontWeight: FontWeight.bold)),
    ]),
  );

  Widget _buildEmptyState(BuildContext context) => Container(
    padding: const EdgeInsets.all(24),
    decoration: _cardDecoration(context),
    child: Column(children: [
      const Icon(Icons.flag_outlined, size: 48, color: _primaryPurple),
      const SizedBox(height: 12),
      Text(AppStrings.text(context, 'set_first_goal'), textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color)),
    ]),
  );
}