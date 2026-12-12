import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../models/reading.dart';
import '../../services/reading_service.dart';
import '../../widgets/custom_text_field.dart';

class AddReadingScreen extends StatefulWidget {
  final String patientId;
  final String? initialType;
  final List<String> monitored; // readings the doctor asked for

  const AddReadingScreen({
    super.key,
    required this.patientId,
    this.initialType,
    this.monitored = Reading.defaultMonitored,
  });

  @override
  State<AddReadingScreen> createState() => _AddReadingScreenState();
}

class _AddReadingScreenState extends State<AddReadingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _service = ReadingService();
  final _valueController = TextEditingController();
  final _value2Controller = TextEditingController();
  final _noteController = TextEditingController();

  late String _type;
  DateTime _date = DateTime.now();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _type = widget.initialType ?? Reading.sortedFor(widget.monitored).first;
  }

  @override
  void dispose() {
    _valueController.dispose();
    _value2Controller.dispose();
    _noteController.dispose();
    super.dispose();
  }

  String? _checkRange(String? v, int min, int max) {
    final n = double.tryParse((v ?? '').trim());
    if (n == null) return 'Enter a number';
    if (n < min || n > max) return 'Enter a value between $min and $max';
    return null;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _date = picked);
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.red),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final value = double.parse(_valueController.text.trim());
    double? value2;

    if (_type == Reading.bp) {
      value2 = double.parse(_value2Controller.text.trim());
      if (value <= value2) {
        _showError('Systolic must be higher than diastolic');
        return;
      }
    }

    // Chosen date + current time
    final now = DateTime.now();
    final dateTime =
    DateTime(_date.year, _date.month, _date.day, now.hour, now.minute);

    setState(() => _saving = true);

    try {
      await _service.addReading(
        widget.patientId,
        Reading(
          id: '',
          type: _type,
          value: value,
          value2: value2,
          note: _noteController.text.trim(),
          dateTime: dateTime,
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        _showError('Could not save. Please try again.');
      }
    }
  }

  Widget _typeChip(String type) {
    final selected = _type == type;
    return ChoiceChip(
      label: Text(Reading.labelFor(type)),
      avatar: Icon(
        Reading.iconFor(type),
        size: 18,
        color: selected ? AppColors.white : AppColors.indigo,
      ),
      selected: selected,
      selectedColor: AppColors.indigo,
      showCheckmark: false,
      labelStyle: TextStyle(
        color: selected ? AppColors.white : AppColors.black,
        fontWeight: FontWeight.w600,
      ),
      onSelected: (_) {
        setState(() {
          _type = type;
          _valueController.clear();
          _value2Controller.clear();
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    const numberKeyboard = TextInputType.numberWithOptions(decimal: true);
    final assigned =
    Reading.allTypes.where(widget.monitored.contains).toList();
    final others = Reading.allTypes
        .where((type) => !widget.monitored.contains(type))
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Add Reading')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Reading type',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final type in assigned) _typeChip(type),
                  ],
                ),
                if (others.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'Other readings',
                    style: TextStyle(fontSize: 12, color: AppColors.greyText),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final type in others) _typeChip(type),
                    ],
                  ),
                ],
                const SizedBox(height: 20),

                // Sugar and weight: one field. Blood pressure: two fields.
                if (_type == Reading.bp) ...[
                  CustomTextField(
                    controller: _valueController,
                    label: 'Systolic (upper) mmHg',
                    icon: Icons.favorite_outline,
                    keyboardType: numberKeyboard,
                    validator: (v) => _checkRange(v, 50, 300),
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    controller: _value2Controller,
                    label: 'Diastolic (lower) mmHg',
                    icon: Icons.favorite_outline,
                    keyboardType: numberKeyboard,
                    validator: (v) => _checkRange(v, 30, 200),
                  ),
                ] else
                  CustomTextField(
                    controller: _valueController,
                    label: Reading.inputLabel(_type),
                    icon: Reading.iconFor(_type),
                    keyboardType: numberKeyboard,
                    validator: (v) => _checkRange(
                      v,
                      Reading.minFor(_type),
                      Reading.maxFor(_type),
                    ),
                  ),

                const SizedBox(height: 16),
                InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.lightGrey,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_outlined,
                          color: AppColors.indigo,
                        ),
                        const SizedBox(width: 12),
                        Text(DateFormat('dd MMM yyyy').format(_date)),
                        const Spacer(),
                        const Text(
                          'Change',
                          style: TextStyle(color: AppColors.red),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _noteController,
                  label: 'Note (optional, e.g. after lunch)',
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
                      : const Text('Save Reading'),
                ),
                const SizedBox(height: 16),
                const Text(
                  'CareTrack records your readings for your clinic to review. '
                      'It does not give medical advice.',
                  style: TextStyle(color: AppColors.greyText, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}