import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import '../../core/constants/app_colors.dart';
import '../../models/test_item.dart';
import '../../services/report_service.dart';

class ReportViewerScreen extends StatefulWidget {
  final String patientId;
  final TestItem test;

  const ReportViewerScreen({
    super.key,
    required this.patientId,
    required this.test,
  });

  @override
  State<ReportViewerScreen> createState() => _ReportViewerScreenState();
}

class _ReportViewerScreenState extends State<ReportViewerScreen> {
  final _service = ReportService();
  late final Future<Uint8List?> _future;
  bool _opening = false;

  @override
  void initState() {
    super.initState();
    _future = _service.download(widget.patientId, widget.test.id);
  }

  // PDFs are saved to a temporary file and opened in the phone's PDF app
  Future<void> _openPdf(Uint8List bytes) async {
    setState(() => _opening = true);
    String? error;

    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/report_${widget.test.id}.pdf');
      await file.writeAsBytes(bytes, flush: true);
      final result = await OpenFilex.open(file.path);
      if (result.type != ResultType.done) {
        error = 'No app found to open PDF files on this phone.';
      }
    } catch (_) {
      error = 'Could not open the PDF.';
    }

    if (!mounted) return;
    setState(() => _opening = false);

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: AppColors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.test;

    return Scaffold(
      appBar: AppBar(title: Text(t.name)),
      body: FutureBuilder<Uint8List?>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final bytes = snapshot.data;
          if (snapshot.hasError || bytes == null) {
            return const Center(
              child: Text(
                'Could not load the report.',
                style: TextStyle(color: AppColors.red),
              ),
            );
          }

          final info = [
            t.reportName,
            '${(bytes.length / 1024).round()} KB',
            if (t.reportUploadedAt != null)
              'Uploaded ${DateFormat('dd MMM yyyy').format(t.reportUploadedAt!)}',
          ].join(' • ');

          if (t.reportType == 'pdf') {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.picture_as_pdf,
                      size: 80,
                      color: AppColors.red,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      info,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.greyText),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: _opening ? null : () => _openPdf(bytes),
                      icon: const Icon(Icons.open_in_new),
                      label: Text(_opening ? 'Opening...' : 'Open PDF'),
                    ),
                  ],
                ),
              ),
            );
          }

          // Image: pinch to zoom
          return Column(
            children: [
              Expanded(
                child: InteractiveViewer(
                  minScale: 0.5,
                  maxScale: 5,
                  child: Center(
                    child: Image.memory(
                      bytes,
                      errorBuilder: (_, __, ___) =>
                      const Text('This image cannot be displayed'),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  info,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.greyText,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}