import 'dart:async';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:mobile_scanner/mobile_scanner.dart';

import '../controller/routine_controller.dart';

class ImportRoutinePage extends StatefulWidget {
  const ImportRoutinePage({super.key});

  @override
  State<ImportRoutinePage> createState() => _ImportRoutinePageState();
}

class _ImportRoutinePageState extends State<ImportRoutinePage> {
  final RoutineController controller = Get.find();
  final TextEditingController _urlController = TextEditingController();
  bool _isLoading = false;
  bool _mergeWithExisting = false;

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _setLoadingWhile(Future<void> Function() task) async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      await task();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _importFromFile() async {
    await _setLoadingWhile(() async {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ["json"],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;

      final file = result.files.single;
      final bytes = file.bytes;
      final content = bytes == null
          ? null
          : utf8.decode(bytes, allowMalformed: true);

      if (content == null || content.trim().isEmpty) {
        _showError("File read nahi hui ya empty hai.");
        return;
      }
      await _importJson(content);
    });
  }

  Future<void> _importFromUrl() async {
    await _setLoadingWhile(() async {
      final input = _urlController.text.trim();
      if (input.isEmpty) {
        _showError("URL required hai.");
        return;
      }
      await _importFromUrlValue(input);
    });
  }

  Future<void> _importFromClipboard() async {
    await _setLoadingWhile(() async {
      final clip = await Clipboard.getData("text/plain");
      final text = clip?.text?.trim() ?? "";
      if (text.isEmpty) {
        _showError("Clipboard me JSON text nahi mila.");
        return;
      }
      await _importJson(text);
    });
  }

  Future<void> _importFromQr() async {
    if (_isLoading) return;
    final payload = await Get.to<String>(() => const QrScannerPage());
    if (payload == null || payload.trim().isEmpty) return;

    await _setLoadingWhile(() async {
      if (_looksLikeHttpUrl(payload)) {
        await _importFromUrlValue(payload.trim());
      } else {
        await _importJson(payload);
      }
    });
  }

  Future<void> _importFromUrlValue(String input) async {
    final uri = Uri.tryParse(input);
    if (uri == null || !(uri.isScheme("http") || uri.isScheme("https"))) {
      _showError("Valid http/https URL do.");
      return;
    }

    http.Response response;
    try {
      response = await http.get(uri).timeout(const Duration(seconds: 15));
    } on TimeoutException {
      _showError("URL request timeout ho gaya.");
      return;
    } catch (_) {
      _showError("URL fetch nahi ho paya.");
      return;
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      _showError("URL response error: ${response.statusCode}");
      return;
    }

    await _importJson(response.body);
  }

  Future<void> _importJson(String rawJson) async {
    RoutineImportPreview preview;
    try {
      preview = await controller.validateRoutineJson(rawJson);
    } on FormatException catch (e) {
      _showError(e.message);
      return;
    } catch (_) {
      _showError("Unsupported JSON structure.");
      return;
    }

    if (!mounted) return;
    final confirmed = await _showConfirmDialog(preview);
    if (!mounted || confirmed != true) return;

    final result = await controller.applyImportedRoutine(
      preview.parsedRoutine,
      mergeWithExisting: _mergeWithExisting,
    );
    if (!mounted) return;

    if (!result.isSuccess) {
      _showError(result.message);
      return;
    }

    Get.snackbar(
      "Import Successful",
      result.message,
      snackPosition: SnackPosition.BOTTOM,
    );
    Get.back();
  }

  Future<bool?> _showConfirmDialog(RoutineImportPreview preview) {
    return Get.dialog<bool>(
      AlertDialog(
        title: const Text("Confirm Import"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Periods: ${preview.periodsCount}"),
            Text("Total entries: ${preview.entriesCount}"),
            const SizedBox(height: 10),
            Text(
              _mergeWithExisting
                  ? "Mode: Merge with existing routine"
                  : "Mode: Replace existing routine",
            ),
            const SizedBox(height: 10),
            const Text("Kya aap pakka save karna chahte ho?"),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text("Cancel"),
          ),
          FilledButton(
            onPressed: () => Get.back(result: true),
            child: const Text("Yes, Save"),
          ),
        ],
      ),
    );
  }

  void _showError(String message) {
    Get.snackbar(
      "Import Failed",
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.red.shade700,
      colorText: Colors.white,
    );
  }

  bool _looksLikeHttpUrl(String value) {
    final uri = Uri.tryParse(value.trim());
    return uri != null && (uri.isScheme("http") || uri.isScheme("https"));
  }

  Future<void> _copySampleJson() async {
    const sample = '''
{
  "period1": {
    "monday": "Math",
    "tuesday": "Physics"
  },
  "period2": {
    "wednesday": "English"
  }
}
''';
    await Clipboard.setData(const ClipboardData(text: sample));
    if (!mounted) return;
    Get.snackbar(
      "Template Copied",
      "Sample JSON clipboard me copy ho gaya.",
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Import Routine JSON")),
      body: AbsorbPointer(
        absorbing: _isLoading,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              "Valid JSON structure: {\"period1\": {\"monday\": \"Math\"}} or {\"routine\": {...}}",
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _copySampleJson,
                icon: const Icon(Icons.copy),
                label: const Text("Copy Sample JSON"),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                leading: const Icon(Icons.upload_file),
                title: const Text("Import from File"),
                subtitle: const Text("Pick .json file from storage"),
                trailing: const Icon(Icons.chevron_right),
                onTap: _importFromFile,
              ),
            ),
            const SizedBox(height: 10),
            Card(
              child: ListTile(
                leading: const Icon(Icons.qr_code_scanner),
                title: const Text("Import from QR Code"),
                subtitle: const Text("QR me JSON ya URL ho sakta hai"),
                trailing: const Icon(Icons.chevron_right),
                onTap: _importFromQr,
              ),
            ),
            const SizedBox(height: 10),
            Card(
              child: ListTile(
                leading: const Icon(Icons.content_paste),
                title: const Text("Import from Clipboard"),
                subtitle: const Text(
                  "Copied JSON ko direct validate/import karo",
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: _importFromClipboard,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _urlController,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: "Import from URL",
                hintText: "https://example.com/routine.json",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 48,
              child: ElevatedButton.icon(
                onPressed: _importFromUrl,
                icon: const Icon(Icons.link),
                label: const Text("Fetch and Import"),
              ),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text("Merge with existing routine"),
              subtitle: const Text(
                "On: existing data rakhega, matching day/period overwrite honge.",
              ),
              value: _mergeWithExisting,
              onChanged: (value) => setState(() => _mergeWithExisting = value),
            ),
            if (_isLoading) ...[
              const SizedBox(height: 20),
              const Center(child: CircularProgressIndicator()),
            ],
          ],
        ),
      ),
    );
  }
}

class QrScannerPage extends StatefulWidget {
  const QrScannerPage({super.key});

  @override
  State<QrScannerPage> createState() => _QrScannerPageState();
}

class _QrScannerPageState extends State<QrScannerPage> {
  final MobileScannerController _scannerController = MobileScannerController();
  bool _handled = false;

  @override
  void dispose() {
    _scannerController.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    String? value;
    for (final code in capture.barcodes) {
      final raw = code.rawValue?.trim();
      if (raw != null && raw.isNotEmpty) {
        value = raw;
        break;
      }
    }
    if (value == null || value.isEmpty) return;

    _handled = true;
    _scannerController.stop();
    Get.back(result: value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Scan QR")),
      body: MobileScanner(controller: _scannerController, onDetect: _onDetect),
    );
  }
}
