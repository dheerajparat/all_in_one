import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../controller/routine_controller.dart';

class Routine extends StatefulWidget {
  const Routine({super.key});

  @override
  State<Routine> createState() => _RoutineState();
}

class _RoutineState extends State<Routine> {
  final RoutineController controller = Get.find();

  // Define fixed dimensions for a cleaner grid look
  static const double _cellWidth = 120;
  static const double _cellHeight = 60;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: const Text(
          "Class Routine",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 2,
        actions: [
          Row(
            children: [
              Text("Today Only"),
              Obx(
                () => Switch(
                  activeThumbColor: colorScheme.secondary,
                  value: controller.showTodayOnly.value,
                  activeTrackColor: colorScheme.onSecondary.withValues(
                    alpha: 0.5,
                  ),
                  onChanged: (val) => controller.showTodayOnly.value = val,
                ),
              ),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Obx(() {
        final periods = controller.periods;

        // Logic remains exactly the same
        final visibleDayKeys = controller.showTodayOnly.value
            ? [controller.today]
            : controller.dayKeys;

        if (periods.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.calendar_today_outlined,
                  size: 64,
                  color: colorScheme.outline,
                ),
                const SizedBox(height: 16),
                Text(
                  "No routine available",
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: colorScheme.onSurface,
                  ),
                ),
                TextButton.icon(
                  onPressed: () => Get.toNamed("/routine/addroutine"),
                  icon: const Icon(Icons.add),
                  label: const Text("Create Routine"),
                ),
              ],
            ),
          );
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Outer container for rounded corners and border
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: colorScheme.outlineVariant),
                  borderRadius: BorderRadius.circular(12),
                ),
                clipBehavior: Clip.antiAlias,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Row
                      Row(
                        children: [
                          _headerCell(context, "Period / Day", isCorner: true),
                          ...visibleDayKeys.map(
                            (day) =>
                                _headerCell(context, controller.dayLabel(day)),
                          ),
                        ],
                      ),
                      // Data Rows
                      ...periods.map((period) {
                        return Row(
                          children: [
                            _sideCell(context, period.toUpperCase()),
                            ...visibleDayKeys.map((day) {
                              final subject =
                                  controller.routine[period]?[day] ?? "-";
                              return _dataCell(
                                context,
                                subject,
                                highlight: day == controller.today,
                              );
                            }),
                          ],
                        );
                      }),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      }),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openFabActions,
        icon: const Icon(Icons.add),
        label: const Text("Routine Actions"),
        elevation: 3,
      ),
    );
  }

  Future<void> _openFabActions() async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.edit_calendar),
                title: const Text("Add Routine"),
                subtitle: const Text("Manually add/update one entry"),
                onTap: () {
                  Get.back();
                  Get.toNamed("/routine/addroutine");
                },
              ),
              ListTile(
                leading: const Icon(Icons.file_download_outlined),
                title: const Text("Import Routine JSON"),
                subtitle: const Text("File / QR / URL import"),
                onTap: () {
                  Get.back();
                  Get.toNamed("/routine/import");
                },
              ),
              ListTile(
                leading: const Icon(Icons.copy_all_outlined),
                title: const Text("Copy Current Routine JSON"),
                subtitle: const Text("Backup/share ke liye clipboard me copy"),
                onTap: () async {
                  await _copyRoutineJson();
                  if (mounted) Get.back();
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  Future<void> _copyRoutineJson() async {
    final jsonText = controller.exportRoutineJson(pretty: true);
    await Clipboard.setData(ClipboardData(text: jsonText));
    if (!mounted) return;
    Get.snackbar(
      "Copied",
      "Current routine JSON clipboard me copy ho gaya.",
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  // Header Cell (Top Row)
  Widget _headerCell(
    BuildContext context,
    String text, {
    bool isCorner = false,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: _cellWidth,
      height: _cellHeight,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        // Darker color for the top row
        color: isCorner
            ? colorScheme.tertiaryContainer
            : colorScheme.primaryContainer,
        border: Border(
          right: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.5),
          ),
          bottom: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.bold,
          color: isCorner
              ? colorScheme.onTertiaryContainer
              : colorScheme.onPrimaryContainer,
        ),
      ),
    );
  }

  // Side Cell (Left Column - Period Names)
  Widget _sideCell(BuildContext context, String text) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: _cellWidth,
      height: _cellHeight, // Consistent height
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
        border: Border(
          right: BorderSide(color: colorScheme.outlineVariant),
          bottom: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w800,
          color: colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }

  // Data Cell (The actual subjects)
  Widget _dataCell(
    BuildContext context,
    String text, {
    bool highlight = false,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    // Check if the cell is empty/dash
    final bool isEmpty = text == "-" || text.isEmpty;

    return Container(
      width: _cellWidth,
      height: _cellHeight, // Consistent height
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        // Highlight logic
        color: highlight
            ? colorScheme.primary.withValues(alpha: 0.1)
            : colorScheme.surface,
        border: Border(
          right: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.5),
          ),
          bottom: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        text,
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: textTheme.bodyMedium?.copyWith(
          color: isEmpty ? colorScheme.outline : colorScheme.onSurface,
          fontWeight: highlight ? FontWeight.w600 : FontWeight.normal,
        ),
      ),
    );
  }
}
