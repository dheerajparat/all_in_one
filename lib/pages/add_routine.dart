import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controller/routine_controller.dart';

class AddRoutine extends StatefulWidget {
  const AddRoutine({super.key});

  @override
  State<AddRoutine> createState() => _AddRoutineState();
}

class _AddRoutineState extends State<AddRoutine> {
  final RoutineController controller = Get.find();

  final _formKey = GlobalKey<FormState>();
  final TextEditingController _subjectController = TextEditingController();
  final TextEditingController _newPeriodController = TextEditingController();

  String? _selectedPeriod;
  String _selectedDay = "monday";

  List<String> get _periodOptions => controller.periods;
  bool get _isNewPeriod => _selectedPeriod == "__new__";

  @override
  void dispose() {
    _subjectController.dispose();
    _newPeriodController.dispose();
    super.dispose();
  }

  void _saveRoutine() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final period = _isNewPeriod ? _newPeriodController.text : _selectedPeriod;
    if (period == null || period.trim().isEmpty) return;

    controller.addOrUpdateEntry(
      period: period,
      day: _selectedDay,
      subject: _subjectController.text,
    );

    Get.back();
    Get.snackbar(
      "Saved",
      "Routine updated successfully",
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(seconds: 2),
    );
  }

  @override
  Widget build(BuildContext context) {
    final periodOptions = _periodOptions;

    if (_selectedPeriod == null && periodOptions.isNotEmpty) {
      _selectedPeriod = periodOptions.first;
    } else if (_selectedPeriod != "__new__" &&
        _selectedPeriod != null &&
        !periodOptions.contains(_selectedPeriod)) {
      _selectedPeriod = periodOptions.isNotEmpty ? periodOptions.first : null;
    }

    return Scaffold(
      appBar: AppBar(title: const Text("Add Routine")),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<String>(
              initialValue: _selectedPeriod,
              decoration: const InputDecoration(
                labelText: "Period",
                border: OutlineInputBorder(),
              ),
              hint: const Text("Select period"),
              items: [
                ...periodOptions.map(
                  (period) => DropdownMenuItem(
                    value: period,
                    child: Text(period.toUpperCase()),
                  ),
                ),
                const DropdownMenuItem(
                  value: "__new__",
                  child: Text("Add New Period"),
                ),
              ],
              onChanged: (value) => setState(() => _selectedPeriod = value),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return "Please select a period";
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            if (_isNewPeriod)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: TextFormField(
                  controller: _newPeriodController,
                  decoration: const InputDecoration(
                    labelText: "New Period Name",
                    border: OutlineInputBorder(),
                    hintText: "e.g. period3",
                  ),
                  validator: (value) {
                    if (!_isNewPeriod) return null;
                    if (value == null || value.trim().isEmpty) {
                      return "Please enter period name";
                    }
                    return null;
                  },
                ),
              ),
            DropdownButtonFormField<String>(
              initialValue: _selectedDay,
              decoration: const InputDecoration(
                labelText: "Day",
                border: OutlineInputBorder(),
              ),
              items: controller.dayKeys
                  .map(
                    (dayKey) => DropdownMenuItem(
                      value: dayKey,
                      child: Text(controller.dayLabel(dayKey)),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedDay = value);
                }
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _subjectController,
              decoration: const InputDecoration(
                labelText: "Subject",
                border: OutlineInputBorder(),
                hintText: "e.g. Mathematics",
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return "Please enter subject";
                }
                return null;
              },
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: _saveRoutine,
                child: const Text("Save Routine"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
