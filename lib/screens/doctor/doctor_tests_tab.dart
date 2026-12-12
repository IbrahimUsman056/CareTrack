import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../models/test_item.dart';
import '../../services/test_service.dart';
import '../../widgets/test_card.dart';
import '../common/report_viewer_screen.dart';
import '../../widgets/state_views.dart';

class DoctorTestsTab extends StatefulWidget {
  final String patientId;

  const DoctorTestsTab({super.key, required this.patientId});

  @override
  State<DoctorTestsTab> createState() => _DoctorTestsTabState();
}

class _DoctorTestsTabState extends State<DoctorTestsTab> {
  final _service = TestService();
  late final Stream<List<TestItem>> _stream;

  @override
  void initState() {
    super.initState();
    _stream = _service.streamTests(widget.patientId);
  }

  Future<void> _confirmDelete(TestItem t) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete test?'),
        content: Text(t.name),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.red),
            ),
          ),
        ],
      ),
    );
    if (ok == true) await _service.deleteTest(widget.patientId, t.id);
  }

  Future<void> _showAddDialog() async {
    final nameController = TextEditingController();
    final notesController = TextEditingController();
    DateTime? dueDate;
    String? error;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Add Test'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Test name (e.g. HbA1c)',
                  ),
                ),
                TextField(
                  controller: notesController,
                  decoration: const InputDecoration(
                    labelText: 'Notes (optional)',
                  ),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () async {
                    final now = DateTime.now();
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: dueDate ?? now,
                      firstDate: DateTime(now.year - 1),
                      lastDate: DateTime(now.year + 2),
                    );
                    if (picked != null) {
                      setDialogState(() => dueDate = picked);
                    }
                  },
                  icon: const Icon(Icons.calendar_today),
                  label: Text(
                    dueDate == null
                        ? 'Select due date'
                        : DateFormat('dd MMM yyyy').format(dueDate!),
                  ),
                ),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      error!,
                      style: const TextStyle(color: AppColors.red),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(minimumSize: const Size(80, 40)),
              onPressed: () async {
                if (nameController.text.trim().isEmpty || dueDate == null) {
                  setDialogState(
                        () => error = 'Enter a test name and a due date',
                  );
                  return;
                }
                await _service.addTest(
                  widget.patientId,
                  TestItem(
                    id: '',
                    name: nameController.text.trim(),
                    dueDate: DateTime(
                      dueDate!.year,
                      dueDate!.month,
                      dueDate!.day,
                    ),
                    notes: notesController.text.trim(),
                  ),
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddDialog,
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder<List<TestItem>>(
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
                'No tests added yet.\nTap + to add one.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.greyText),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
            itemCount: tests.length,
            itemBuilder: (context, index) {
              final t = tests[index];
              return TestCard(
                test: t,
                onTap: () {
                  if (t.hasReport) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ReportViewerScreen(
                          patientId: widget.patientId,
                          test: t,
                        ),
                      ),
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('No report uploaded for this test yet'),
                      ),
                    );
                  }
                },
                trailing: PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'toggle') {
                      _service.setDone(widget.patientId, t.id, !t.isDone);
                    } else {
                      _confirmDelete(t);
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'toggle',
                      child: Text(
                        t.isDone ? 'Mark as pending' : 'Mark as done',
                      ),
                    ),
                    const PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}