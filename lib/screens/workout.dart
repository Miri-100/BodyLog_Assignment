import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:bodylog/services/workout_service.dart';
import 'package:bodylog/services/app_strings.dart';

class WorkoutsPage extends StatefulWidget {
  const WorkoutsPage({super.key});

  @override
  State<WorkoutsPage> createState() => _WorkoutsPageState();
}

class _WorkoutsPageState extends State<WorkoutsPage> {
  final WorkoutService _workoutService = WorkoutService();
  bool _isAscending = false;

  final List<String> _activities = [
    'Running',
    'Cycling',
    'Swimming',
    'Hike',
    'Gym',
    'HIIT'
  ];

  bool _needsDistance(String name) =>
      ['Running', 'Cycling', 'Swimming', 'Hike'].contains(name);

  // --- DELETE LOGIC ---
  void _confirmDelete(int workoutId) {
    final theme = Theme.of(context);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: theme.cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(AppStrings.text(context, 'delete_record_title')),
        content: Text(AppStrings.text(context, 'delete_confirm_msg')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppStrings.text(context, 'cancel'), style: const TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () async {
              await _workoutService.deleteWorkout(workoutId);
              if (mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(AppStrings.text(context, 'deleted')), behavior: SnackBarBehavior.floating)
                );
              }
            },
            child: Text(AppStrings.text(context, 'delete')),
          ),
        ],
      ),
    );
  }

  // --- EDIT CONFIRMATION ---
  void _confirmEdit(Workout updatedWorkout) {
    final theme = Theme.of(context);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: theme.cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(AppStrings.text(context, 'save_changes')),
        content: Text("${AppStrings.text(context, 'update_msg')} ${AppStrings.text(context, updatedWorkout.name)}?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppStrings.text(context, 'go_back'), style: const TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF667EEA)),
            onPressed: () async {
              await _workoutService.updateWorkout(updatedWorkout);
              if (mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(AppStrings.text(context, 'updated')), behavior: SnackBarBehavior.floating)
                );
              }
            },
            child: Text(AppStrings.text(context, 'confirm')),
          ),
        ],
      ),
    );
  }

  // --- MAIN INPUT DIALOG (ADD/EDIT) ---
  void _showWorkoutDialog([Workout? workout]) {
    final isEdit = workout != null;
    String selectedActivity = workout?.name ?? _activities[0];
    final durCtrl = TextEditingController(text: workout?.duration.toString() ?? '');
    final calCtrl = TextEditingController(text: workout?.calories.toString() ?? '');
    final distCtrl = TextEditingController(text: workout?.distance?.toString() ?? '');
    final notesCtrl = TextEditingController(text: workout?.notes ?? '');
    DateTime selectedDate = workout?.workoutDate ?? DateTime.now();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: Theme.of(context).cardColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(isEdit ? AppStrings.text(context, 'edit_record') : AppStrings.text(context, 'add_workout')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: selectedActivity,
                  dropdownColor: Theme.of(context).cardColor,
                  decoration: InputDecoration(labelText: AppStrings.text(context, 'activity')),
                  items: _activities.map((a) => DropdownMenuItem(
                      value: a,
                      child: Text(AppStrings.text(context, a))
                  )).toList(),
                  onChanged: (val) => setDialogState(() => selectedActivity = val!),
                ),
                TextField(controller: durCtrl, decoration: InputDecoration(labelText: AppStrings.text(context, 'duration_min')), keyboardType: TextInputType.number),
                if (_needsDistance(selectedActivity))
                  TextField(controller: distCtrl, decoration: InputDecoration(labelText: AppStrings.text(context, 'distance_km')), keyboardType: TextInputType.number),
                TextField(controller: calCtrl, decoration: InputDecoration(labelText: AppStrings.text(context, 'calories')), keyboardType: TextInputType.number),
                TextField(controller: notesCtrl, decoration: InputDecoration(labelText: AppStrings.text(context, 'notes')), maxLines: 2),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text("${AppStrings.text(context, 'date')}: ${selectedDate.day}/${selectedDate.month}/${selectedDate.year}"),
                  trailing: const Icon(Icons.calendar_today, size: 20),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: selectedDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                    );
                    if (picked != null) setDialogState(() => selectedDate = picked);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: Text(AppStrings.text(context, 'cancel'))),
            ElevatedButton(
              onPressed: () async {
                final user = Supabase.instance.client.auth.currentUser;
                if (user == null) return;

                int dur = int.tryParse(durCtrl.text) ?? 0;
                double? dist = _needsDistance(selectedActivity) ? double.tryParse(distCtrl.text) : null;
                double? calculatedPace = (dist != null && dist > 0) ? (dur / 60) / dist : null;

                final item = Workout(
                  id: workout?.id,
                  userId: user.id,
                  name: selectedActivity,
                  duration: dur,
                  calories: int.tryParse(calCtrl.text) ?? 0,
                  distance: dist,
                  pace: calculatedPace,
                  notes: notesCtrl.text,
                  workoutDate: selectedDate,
                );

                if (isEdit) {
                  Navigator.pop(context);
                  _confirmEdit(item);
                } else {
                  await _workoutService.createWorkout(item);
                  if (mounted) Navigator.pop(context);
                }
              },
              child: Text(isEdit ? AppStrings.text(context, 'save_changes') : AppStrings.text(context, 'save')),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.only(top: 60, left: 20, right: 20, bottom: 25),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
                begin: Alignment.topLeft, end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (Navigator.canPop(context))
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: const Icon(Icons.arrow_back, color: Colors.white),
                      ),
                    const SizedBox(width: 15),
                    Text(
                        AppStrings.text(context, 'activity_history'),
                        style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _buildSortButton(context),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<Workout>>(
              stream: _workoutService.getWorkoutsStream(ascending: _isAscending),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return _buildEmptyState(context);
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(15),
                  itemCount: snapshot.data!.length,
                  itemBuilder: (context, i) => _buildCard(context, snapshot.data![i]),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF764BA2),
        onPressed: () => _showWorkoutDialog(),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildCard(BuildContext context, Workout w) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Card(
      color: theme.cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      margin: const EdgeInsets.only(bottom: 15),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          children: [
            Row(
              children: [
                _buildActivityIcon(w.name),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          AppStrings.text(context, w.name),
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: theme.textTheme.bodyLarge?.color)
                      ),
                      Text("${w.workoutDate.day}/${w.workoutDate.month}/${w.workoutDate.year}", style: TextStyle(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.5), fontSize: 12)),
                    ],
                  ),
                ),
                _buildActionButtons(context, w),
              ],
            ),
            const SizedBox(height: 15),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey[50],
                borderRadius: BorderRadius.circular(15),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  if (w.distance != null) _statItem(context, "dist", "${w.distance}km"),
                  _statItem(context, "dur", "${w.duration}m"),
                  if (w.pace != null) _statItem(context, "speed", w.displaySpeed),
                  _statItem(context, "kcal", "${w.calories}"),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _statItem(BuildContext context, String key, String value) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(
            AppStrings.text(context, key).toUpperCase(),
            style: TextStyle(fontSize: 9, color: theme.textTheme.bodyMedium?.color?.withOpacity(0.6), fontWeight: FontWeight.bold)
        ),
        const SizedBox(height: 2),
        Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: theme.textTheme.bodyLarge?.color)),
      ],
    );
  }

  Widget _buildSortButton(BuildContext context) {
    return PopupMenuButton<bool>(
      onSelected: (val) => setState(() => _isAscending = val),
      itemBuilder: (context) => [
        PopupMenuItem(value: false, child: Text(AppStrings.text(context, 'latest_first'))),
        PopupMenuItem(value: true, child: Text(AppStrings.text(context, 'oldest_first'))),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(15)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
                _isAscending ? AppStrings.text(context, 'oldest_first') : AppStrings.text(context, 'latest_first'),
                style: const TextStyle(color: Colors.white)
            ),
            const Icon(Icons.keyboard_arrow_down, color: Colors.white, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildActivityIcon(String name) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: const Color(0xFF667EEA).withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
      child: Icon(_getIcon(name), color: const Color(0xFF667EEA)),
    );
  }

  IconData _getIcon(String name) {
    switch (name) {
      case 'Running': return Icons.directions_run;
      case 'Cycling': return Icons.directions_bike;
      case 'Swimming': return Icons.pool;
      case 'Hike': return Icons.terrain;
      case 'Gym': return Icons.fitness_center;
      case 'HIIT': return Icons.bolt;
      default: return Icons.fitness_center;
    }
  }

  Widget _buildActionButtons(BuildContext context, Workout w) {
    return Row(
      children: [
        if (w.notes != null && w.notes!.isNotEmpty)
          IconButton(icon: const Icon(Icons.notes, size: 20, color: Colors.grey), onPressed: () => _showNotes(w.notes!)),
        IconButton(onPressed: () => _showWorkoutDialog(w), icon: const Icon(Icons.edit_outlined, size: 20, color: Colors.blueGrey)),
        IconButton(onPressed: () => _confirmDelete(w.id!), icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20)),
      ],
    );
  }

  void _showNotes(String notes) {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(AppStrings.text(context, 'workout_notes')),
        content: Text(notes),
        actions: [TextButton(onPressed: () => Navigator.pop(c), child: Text(AppStrings.text(context, 'close')))],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.history, size: 60, color: Colors.grey.withOpacity(0.3)),
          const SizedBox(height: 10),
          Text(AppStrings.text(context, 'no_workouts_found'), style: const TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }
}