import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RoutineImportResult {
  final bool isSuccess;
  final String message;
  final int periodsCount;

  const RoutineImportResult._({
    required this.isSuccess,
    required this.message,
    required this.periodsCount,
  });

  factory RoutineImportResult.success({
    required String message,
    required int periodsCount,
  }) {
    return RoutineImportResult._(
      isSuccess: true,
      message: message,
      periodsCount: periodsCount,
    );
  }

  factory RoutineImportResult.failure(String message) {
    return RoutineImportResult._(
      isSuccess: false,
      message: message,
      periodsCount: 0,
    );
  }
}

class RoutineImportPreview {
  final Map<String, Map<String, String>> parsedRoutine;
  final int periodsCount;
  final int entriesCount;

  const RoutineImportPreview({
    required this.parsedRoutine,
    required this.periodsCount,
    required this.entriesCount,
  });
}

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
      final parsed = _parseRoutinePayload(decoded, strict: false);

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

  Future<RoutineImportPreview> validateRoutineJson(String rawJson) async {
    final trimmed = rawJson.trim();
    if (trimmed.isEmpty) {
      throw const FormatException("JSON empty hai.");
    }

    dynamic decoded;
    try {
      decoded = jsonDecode(trimmed);
    } catch (_) {
      throw const FormatException("Invalid JSON format.");
    }

    final parsed = _parseRoutinePayload(decoded, strict: true);
    final entriesCount = parsed.values.fold<int>(
      0,
      (sum, dayMap) => sum + dayMap.length,
    );
    return RoutineImportPreview(
      parsedRoutine: parsed,
      periodsCount: parsed.length,
      entriesCount: entriesCount,
    );
  }

  Future<RoutineImportResult> applyImportedRoutine(
    Map<String, Map<String, String>> parsedRoutine, {
    required bool mergeWithExisting,
  }) async {
    if (parsedRoutine.isEmpty) {
      return RoutineImportResult.failure("Routine data empty hai.");
    }

    final merged = mergeWithExisting
        ? _mergeRoutineData(
            Map<String, Map<String, String>>.from(routine),
            parsedRoutine,
          )
        : parsedRoutine;

    routine.assignAll(merged);
    routine.refresh();
    await _saveRoutine();

    final modeText = mergeWithExisting ? "merge" : "replace";
    return RoutineImportResult.success(
      message: "Routine $modeText ho gaya (${merged.length} periods).",
      periodsCount: merged.length,
    );
  }

  Future<RoutineImportResult> importFromJsonString(String rawJson) async {
    try {
      final preview = await validateRoutineJson(rawJson);
      return applyImportedRoutine(
        preview.parsedRoutine,
        mergeWithExisting: false,
      );
    } on FormatException catch (e) {
      return RoutineImportResult.failure(e.message);
    } catch (_) {
      return RoutineImportResult.failure("Unsupported JSON structure.");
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
      await _widgetChannel.invokeMethod("refreshRoutineWidget", {
        "routineJson": jsonEncode(routine),
      });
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

  Map<String, Map<String, String>> _mergeRoutineData(
    Map<String, Map<String, String>> existing,
    Map<String, Map<String, String>> incoming,
  ) {
    final merged = _deepCopyRoutine(existing);
    for (final entry in incoming.entries) {
      final period = entry.key;
      final dayMap = Map<String, String>.from(merged[period] ?? {});
      dayMap.addAll(entry.value);
      merged[period] = dayMap;
    }
    return merged;
  }

  String exportRoutineJson({bool pretty = true}) {
    final plain = _deepCopyRoutine(
      Map<String, Map<String, String>>.from(routine),
    );
    if (pretty) {
      const encoder = JsonEncoder.withIndent("  ");
      return encoder.convert(plain);
    }
    return jsonEncode(plain);
  }

  Map<String, Map<String, String>> _parseRoutinePayload(
    dynamic decoded, {
    required bool strict,
  }) {
    final container = _extractContainer(decoded);
    if (container == null) {
      if (strict) {
        throw const FormatException(
          "Expected routine object (period -> {day: subject}).",
        );
      }
      return {};
    }

    final parsed = <String, Map<String, String>>{};
    for (final entry in container.entries) {
      final period = entry.key.trim().toLowerCase();
      if (period.isEmpty) {
        if (strict) throw const FormatException("Period name empty hai.");
        continue;
      }

      if (entry.value is! Map) {
        if (strict) {
          throw FormatException(
            "Period '$period' ka value object hona chahiye.",
          );
        }
        continue;
      }

      final rawDays = entry.value as Map;
      final dayMap = <String, String>{};
      for (final dayEntry in rawDays.entries) {
        final rawDay = dayEntry.key.toString().trim().toLowerCase();
        if (!dayKeys.contains(rawDay)) {
          if (strict) {
            throw FormatException(
              "Invalid day key '$rawDay'. Allowed: ${dayKeys.join(", ")}.",
            );
          }
          continue;
        }

        if (dayEntry.value is! String) {
          if (strict) {
            throw FormatException(
              "Subject string hona chahiye (period '$period', day '$rawDay').",
            );
          }
          continue;
        }

        final subject = (dayEntry.value as String).trim();
        if (subject.isEmpty) {
          if (strict) {
            throw FormatException(
              "Subject empty nahi hona chahiye (period '$period', day '$rawDay').",
            );
          }
          continue;
        }
        dayMap[rawDay] = subject;
      }

      if (dayMap.isEmpty) {
        if (strict) {
          throw FormatException(
            "Period '$period' me at least ek valid day entry honi chahiye.",
          );
        }
        continue;
      }

      parsed[period] = dayMap;
    }

    if (strict && parsed.isEmpty) {
      throw const FormatException("No valid routine entries found.");
    }
    return parsed;
  }

  Map<String, dynamic>? _extractContainer(dynamic decoded) {
    if (decoded is! Map) return null;

    final map = decoded.map((key, value) => MapEntry(key.toString(), value));

    if (map.containsKey("routine") && map["routine"] is Map) {
      return (map["routine"] as Map).map(
        (key, value) => MapEntry(key.toString(), value),
      );
    }
    return map;
  }
}
