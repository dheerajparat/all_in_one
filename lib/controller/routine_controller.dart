import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RoutineController extends GetxController {
  static const String _storageKey = "routine_data";
  static const MethodChannel _widgetChannel = MethodChannel(
    "routine_widget_channel",
  );

  static const Map<String, Map<String, String>> _defaultRoutine = {};

  final List<String> dayKeys = const [
    "monday",
    "tuesday",
    "wednesday",
    "thursday",
    "friday",
    "saturday",
    "sunday",
  ];

  final Map<String, String> dayLabels = const {
    "monday": "Monday",
    "tuesday": "Tuesday",
    "wednesday": "Wednesday",
    "thursday": "Thursday",
    "friday": "Friday",
    "saturday": "Saturday",
    "sunday": "Sunday",
  };

  RxMap<String, Map<String, String>> routine =
      <String, Map<String, String>>{}.obs;

  RxBool showTodayOnly = false.obs;

  @override
  void onInit() {
    super.onInit();
    _loadRoutine();
  }

  String get today {
    final now = DateTime.now();
    return dayKeys[now.weekday - 1];
  }

  List<String> get periods => routine.keys.toList()..sort();

  String dayLabel(String dayKey) => dayLabels[dayKey] ?? dayKey;

  void addOrUpdateEntry({
    required String period,
    required String day,
    required String subject,
  }) {
    final normalizedPeriod = period.trim().toLowerCase();
    final normalizedDay = day.trim().toLowerCase();
    final normalizedSubject = subject.trim();

    if (normalizedPeriod.isEmpty ||
        normalizedSubject.isEmpty ||
        !dayKeys.contains(normalizedDay)) {
      return;
    }

    final existing = Map<String, String>.from(routine[normalizedPeriod] ?? {});
    existing[normalizedDay] = normalizedSubject;
    routine[normalizedPeriod] = existing;
    routine.refresh();
    _saveRoutine();
  }

  Future<void> _loadRoutine() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_storageKey);
    if (jsonString == null || jsonString.trim().isEmpty) {
      routine.assignAll(_deepCopyRoutine(_defaultRoutine));
      await _saveRoutine();
      return;
    }

    try {
      final decoded = jsonDecode(jsonString);
      if (decoded is! Map<String, dynamic>) {
        routine.assignAll(_deepCopyRoutine(_defaultRoutine));
        await _saveRoutine();
        return;
      }

      final parsed = <String, Map<String, String>>{};
      for (final entry in decoded.entries) {
        if (entry.key.trim().isEmpty || entry.value is! Map) {
          continue;
        }

        final dayMap = <String, String>{};
        final rawDays = entry.value as Map;
        for (final dayEntry in rawDays.entries) {
          final dayKey = dayEntry.key.toString().trim().toLowerCase();
          final subject = dayEntry.value.toString().trim();
          if (dayKeys.contains(dayKey) && subject.isNotEmpty) {
            dayMap[dayKey] = subject;
          }
        }

        if (dayMap.isNotEmpty) {
          parsed[entry.key.toString().trim().toLowerCase()] = dayMap;
        }
      }

      if (parsed.isEmpty) {
        routine.assignAll(_deepCopyRoutine(_defaultRoutine));
        await _saveRoutine();
      } else {
        routine.assignAll(parsed);
        await _refreshWidget();
      }
    } catch (_) {
      routine.assignAll(_deepCopyRoutine(_defaultRoutine));
      await _saveRoutine();
    }
  }

  Future<void> _saveRoutine() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(routine));
    await _refreshWidget();
  }

  Future<void> _refreshWidget() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _widgetChannel.invokeMethod("refreshRoutineWidget");
    } catch (_) {
      // Widget channel may be unavailable on non-Android debug targets.
    }
  }

  Map<String, Map<String, String>> _deepCopyRoutine(
    Map<String, Map<String, String>> source,
  ) {
    return source.map(
      (period, dayMap) => MapEntry(period, Map<String, String>.from(dayMap)),
    );
  }
}
