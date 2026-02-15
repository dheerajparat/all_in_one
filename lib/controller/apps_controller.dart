import 'package:flutter/material.dart';
import 'package:get/get.dart';

class AppsController extends GetxController {
  RxList<Map<String, dynamic>> apps = <Map<String, dynamic>>[
    {"name": "Routine", "page": "/routine", "icon": Icons.calendar_today},
    {"name": "Notes", "page": "/notes", "icon": Icons.note},
    {"name": "Reminders", "page": "/reminders", "icon": Icons.alarm},
    {"name": "Calendar", "page": "/calendar", "icon": Icons.event},
    {"name": "Weather", "page": "/weather", "icon": Icons.wb_sunny},
  ].obs;
}
