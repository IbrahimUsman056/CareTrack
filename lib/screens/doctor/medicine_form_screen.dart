import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/validators.dart';
import '../../models/medicine.dart';
import '../../services/patient_service.dart';
import '../../widgets/custom_text_field.dart';

class MedicineFormScreen extends StatefulWidget {
  final String patientId;
  final Medicine? medicine; // null = add new, not null = edit

  const MedicineFormScreen({
    super.key,
    required this.patientId,
    this.medicine,
  });

  @override
  State<MedicineFormScreen> createState() => _MedicineFormScreenState();
}

class _MedicineFormScreenState extends State<MedicineFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _service = PatientService();

  late final TextEditingController _nameController;
  late final TextEditingController _doseController;
  late final TextEditingController _notesController;

  late Set<String> _times;
  late Set<int> _days;
  bool _saving = false;

  bool get _isEdit => widget.medicine != null;

  @override
  void initState() {
    super.initState();
    final m = widget.medicine;
    _nameController = TextEditingController(text: m?.name ?? '');
    _doseController = TextEditingController(text: m?.dose ?? '');
    _notesController = TextEditingController(text: m?.notes ?? '');
    _times = m != null ? {...m.times} : <String>{};
    _days = m != null ? {...m.days} : {...Medicine.allDays};
  }

  @override
  void dispose() {
    _nameController.dispose();
    _doseController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.red),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    if (_times.isEmpty) {
      _showError('Please tick at least one time of day');
      return;
    }
    if (_days.isEmpty) {
      _showError('Please select at least one day');
      return;
    }

    setState(() => _saving = true);

    try {
      final medicine = Medicine(
        id: widget.medicine?.id ?? '',
        name: _nameController.text.trim(),
        dose: _doseController.text.trim(),
        notes: _notesController.text.trim(),
        days: _days.toList()..sort(),
        // keep the order Morning, Afternoon, Evening
        times: Medicine.allTimes.where(_times.contains).toList(),
      );

      if (_isEdit) {
        await _service.updateMedicine(widget.patientId, medicine);
      } else {
        await _service.addMedicine(widget.patientId, medicine);
      }

      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        _showError('Could not save. Please try again.');
      }
    }
  }

  Widget _heading(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontWeight: FontWeight.bold,
        color: AppColors.indigo,
        fontSize: 16,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Medicine' : 'Add Medicine')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CustomTextField(
                  controller: _nameController,
                  label: 'Medicine name',
                  icon: Icons.medication_outlined,
                  validator: (v) =>
                      Validators.required(v, 'the medicine name'),
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _doseController,
                  label: 'Dose (e.g. 500 mg, 1 tablet)',
                  icon: Icons.scale_outlined,
                ),
                const SizedBox(height: 24),

                // ---------- Times of day (checkboxes) ----------
                _heading('Time of day'),
                const Text(
                  'Tick every time this medicine is taken.',
                  style: TextStyle(fontSize: 12, color: AppColors.greyText),
                ),
                const SizedBox(height: 4),
                for (final time in Medicine.allTimes)
                  CheckboxListTile(
                    value: _times.contains(time),
                    onChanged: (checked) {
                      setState(() {
                        if (checked == true) {
                          _times.add(time);
                        } else {
                          _times.remove(time);
                        }
                      });
                    },
                    activeColor: AppColors.indigo,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    secondary: Icon(
                      Medicine.timeIcon(time),
                      color: AppColors.red,
                    ),
                    title: Text(Medicine.timeLabel(time)),
                  ),
                const SizedBox(height: 16),

                // ---------- Days of the week ----------
                Row(
                  children: [
                    _heading('Days'),
                    const Spacer(),
                    TextButton(
                      onPressed: () {
                        setState(() => _days = {...Medicine.allDays});
                      },
                      child: const Text(
                        'Select all days',
                        style: TextStyle(color: AppColors.red),
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final day in Medicine.allDays)
                      FilterChip(
                        label: Text(Medicine.dayName(day)),
                        selected: _days.contains(day),
                        selectedColor: AppColors.indigo,
                        showCheckmark: false,
                        labelStyle: TextStyle(
                          color: _days.contains(day)
                              ? AppColors.white
                              : AppColors.black,
                          fontWeight: FontWeight.w600,
                        ),
                        onSelected: (selected) {
                          setState(() {
                            if (selected) {
                              _days.add(day);
                            } else {
                              _days.remove(day);
                            }
                          });
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                CustomTextField(
                  controller: _notesController,
                  label: 'Notes (e.g. after meals)',
                  icon: Icons.notes_outlined,
                  maxLines: 2,
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(
                      color: AppColors.white,
                      strokeWidth: 2,
                    ),
                  )
                      : Text(_isEdit ? 'Save Changes' : 'Add Medicine'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}