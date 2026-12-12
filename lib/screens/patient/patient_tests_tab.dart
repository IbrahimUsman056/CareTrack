import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/constants/app_colors.dart';
import '../../models/test_item.dart';
import '../../services/report_service.dart';
import '../../services/test_service.dart';
import '../../widgets/test_card.dart';
import '../common/report_viewer_screen.dart';
import '../../widgets/state_views.dart';

class PatientTestsTab extends StatefulWidget {
  final String patientId;

  const PatientTestsTab({super.key, required this.patientId});

  @override
  State<PatientTestsTab> createState() => _PatientTestsTabState();
}

class _PatientTestsTabState extends State<PatientTestsTab> {
  final _service = TestService();
  final _reports = ReportService();
  final _picker = ImagePicker();
  late final Stream<List<TestItem>> _stream;
  bool _uploading = false;

  @override
  void initState() {
    super.initState();
    _stream = _service.streamTests(widget.patientId);
  }

  void _showMessage(String text, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: error ? AppColors.red : null,
      ),
    );
  }

  Future<void> _upload(
      TestItem t,
      Uint8List bytes,
      String name,
      String type,
      ) async {
    if (bytes.length > ReportService.maxBytes) {
      _showMessage(
        'This file is too large (maximum about 700 KB). '
            'Try a photo instead, or a smaller file.',
        error: true,
      );
      return;
    }

    setState(() => _uploading = true);
    try {
      await _reports.upload(
        patientId: widget.patientId,
        testId: t.id,
        bytes: bytes,
        fileName: name,
        type: type,
      );
      _showMessage('Report uploaded');
    } catch (_) {
      _showMessage('Upload failed. Please try again.', error: true);
    }
    if (mounted) setState(() => _uploading = false);
  }

  Future<void> _pickImage(TestItem t, ImageSource source) async {
    final file = await _picker.pickImage(
      source: source,
      maxWidth: 1400,
      imageQuality: 60,
    );
    if (file == null) return;

    final bytes = await file.readAsBytes();
    await _upload(t, bytes, file.name, 'image');
  }

  Future<void> _pickPdf(TestItem t) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;

    final file = result.files.first;
    if (file.bytes == null) {
      _showMessage('Could not read that file.', error: true);
      return;
    }
    await _upload(t, file.bytes!, file.name, 'pdf');
  }

  void _view(TestItem t) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            ReportViewerScreen(patientId: widget.patientId, test: t),
      ),
    );
  }

  Future<void> _confirmRemove(TestItem t) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove report?'),
        content: Text('The report for "${t.name}" will be deleted.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Remove',
              style: TextStyle(color: AppColors.red),
            ),
          ),
        ],
      ),
    );

    if (ok == true) {
      try {
        await _reports.remove(widget.patientId, t.id);
        _showMessage('Report removed');
      } catch (_) {
        _showMessage('Could not remove the report.', error: true);
      }
    }
  }

  void _openSheet(TestItem t) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) {
        Widget action(
            IconData icon,
            String label,
            VoidCallback onTap, {
              Color color = AppColors.indigo,
            }) {
          return ListTile(
            leading: Icon(icon, color: color),
            title: Text(label),
            onTap: () {
              Navigator.pop(ctx);
              onTap();
            },
          );
        }

        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        t.hasReport
                            ? 'A report is attached. Uploading a new file '
                            'replaces it.'
                            : 'Optional: upload your report as a photo or '
                            'a PDF. You can do this at any time.',
                        style: const TextStyle(color: AppColors.greyText),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
                if (t.hasReport)
                  action(
                    Icons.visibility_outlined,
                    'View report',
                        () => _view(t),
                  ),
                action(
                  Icons.photo_camera_outlined,
                  'Take a photo',
                      () => _pickImage(t, ImageSource.camera),
                ),
                action(
                  Icons.photo_library_outlined,
                  'Choose photo from gallery',
                      () => _pickImage(t, ImageSource.gallery),
                ),
                action(
                  Icons.picture_as_pdf_outlined,
                  'Choose a PDF',
                      () => _pickPdf(t),
                ),
                if (t.hasReport)
                  action(
                    Icons.delete_outline,
                    'Remove report',
                        () => _confirmRemove(t),
                    color: AppColors.red,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (_uploading) const LinearProgressIndicator(),
        Expanded(
          child: StreamBuilder<List<TestItem>>(
            stream: _stream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) return const ErrorView();
              final tests = snapshot.data ?? [];

              if (tests.isEmpty) {
                return const Center(
                  child: Text(
                    'Your doctor has not added any tests yet.',
                    style: TextStyle(color: AppColors.greyText),
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: tests.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: Text(
                        'Tap a test to upload or view your report (optional).',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.greyText,
                        ),
                      ),
                    );
                  }

                  final t = tests[index - 1];
                  return TestCard(
                    test: t,
                    onTap: () => _openSheet(t),
                    trailing: Icon(
                      t.hasReport ? Icons.attach_file : Icons.upload_file,
                      color: AppColors.indigo,
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}