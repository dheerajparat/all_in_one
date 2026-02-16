import 'package:all_in_one/controller/apps_controller.dart';
import 'package:all_in_one/controller/routine_controller.dart';
import 'package:all_in_one/theme/theme_controller.dart';
import 'package:all_in_one/widget/widgets.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class Homepage extends StatefulWidget {
  const Homepage({super.key});

  @override
  State<Homepage> createState() => _HomepageState();
}

class _HomepageState extends State<Homepage> {
  final ThemeController controller = Get.find();
  final AppsController appsController = Get.find();
  final RoutineController routineController = Get.find();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const Icon(Icons.apps),
        actions: [
          IconButton(icon: const Icon(Icons.settings), onPressed: () {}),
        ],
        title: const Text("All in One"),
      ),
      body: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: Obx(() => _todayRoutineCard(context)),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Text(
              "Apps",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: Obx(() {
              return GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                ),
                itemCount: appsController.apps.length,
                itemBuilder: (BuildContext context, int index) {
                  return AppListTile(
                    icon: appsController.apps[index]["icon"]!,
                    index: index,
                    name: appsController.apps[index]["name"]!,
                    page: appsController.apps[index]["page"]!,
                  );
                },
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _todayRoutineCard(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final todayKey = routineController.today;
    final todayLabel = routineController.dayLabel(todayKey);
    final periods = routineController.periods;

    final todayItems = periods
        .map((period) {
          final subject = routineController.routine[period]?[todayKey];
          if (subject == null || subject.trim().isEmpty || subject == "-") {
            return null;
          }
          return (period: period, subject: subject);
        })
        .whereType<({String period, String subject})>()
        .toList();

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => Get.toNamed("/routine"),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: colorScheme.primaryContainer.withValues(alpha: 0.65),
          border: Border.all(color: colorScheme.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.today, color: colorScheme.onPrimary),
                const SizedBox(width: 8),
                Text(
                  "Today's Routine - $todayLabel",
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (todayItems.isEmpty)
              Text(
                "Aaj ke liye routine add nahi hai.",
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              )
            else
              ...todayItems.map(
                (item) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(
                    "${item.period.toUpperCase()} • ${item.subject}",
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
