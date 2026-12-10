import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/validators.dart';
import '../../models/patient.dart';
import '../../providers/auth_provider.dart';
import '../../services/patient_service.dart';
import '../../widgets/custom_text_field.dart';

class PatientFormScreen extends StatefulWidget {
  final Patient? patient; // null = add new, not null = edit

  const PatientFormScreen({super.key, this.patient});

  @override
  State<PatientFormScreen> createState() => _PatientFormScreenState();
}

class _PatientFormScreenState extends State<PatientFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _service = PatientService();

  late final TextEditingController _nameController;
  late final TextEditingController _ageController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _conditionController;
  late final TextEditingController _careController;
  late final TextEditingController _followUpController;

  String _gender = 'Male';
  bool _saving = false;

  bool get _isEdit => widget.patient != null;

  @override
  void initState() {
    super.initState();
    final p = widget.patient;
    _nameController = TextEditingController(text: p?.name ?? '');
    _ageController =
        TextEditingController(text: p != null ? p.age.toString() : '');
    _phoneController = TextEditingController(text: p?.phone ?? '');
    _emailController = TextEditingController(text: p?.email ?? '');
    _conditionController = TextEditingController(text: p?.condition ?? '');
    _careController = TextEditingController(text: p?.careInstructions ?? '');
    _followUpController = TextEditingController(text: p?.followUpPlan ?? '');
    if (p != null && p.gender.isNotEmpty) _gender = p.gender;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _conditionController.dispose();
    _careController.dispose();
    _followUpController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final doctorId = context.read<AuthProvider>().user!.uid;
    setState(() => _saving = true);

    try {
      final patient = Patient(
        id: widget.patient?.id ?? '',
        doctorId: widget.patient?.doctorId ?? doctorId,
        name: _nameController.text.trim(),
        age: int.parse(_ageController.text.trim()),
        gender: _gender,
        phone: _phoneController.text.trim(),
        email: _emailController.text.trim().toLowerCase(),
        condition: _conditionController.text.trim(),
        careInstructions: _careController.text.trim(),
        followUpPlan: _followUpController.text.trim(),
      );

      if (_isEdit) {
        await _service.updatePatient(patient);
      } else {
        await _service.addPatient(patient);
      }

      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save. Please try again.'),
            backgroundColor: AppColors.red,
          ),
        );
      }
    }
  }

  Widget _genderChip(String value) {
    final selected = _gender == value;
    return ChoiceChip(
      label: Text(value),
      selected: selected,
      selectedColor: AppColors.indigo,
      showCheckmark: false,
      labelStyle: TextStyle(
        color: selected ? AppColors.white : AppColors.black,
        fontWeight: FontWeight.w600,
      ),
      onSelected: (_) => setState(() => _gender = value),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Patient' : 'Add Patient')),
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
                  label: 'Full name',
                  icon: Icons.person_outline,
                  validator: (v) => Validators.required(v, 'the patient name'),
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _ageController,
                  label: 'Age',
                  icon: Icons.cake_outlined,
                  keyboardType: TextInputType.number,
                  validator: (v) {
                    final age = int.tryParse((v ?? '').trim());
                    if (age == null || age < 0 || age > 120) {
                      return 'Enter a valid age';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                const Text(
                  'Gender',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    _genderChip('Male'),
                    _genderChip('Female'),
                    _genderChip('Other'),
                  ],
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _phoneController,
                  label: 'Phone number',
                  icon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  validator: (v) => Validators.required(v, 'a phone number'),
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _emailController,
                  label: 'Patient email (used for their login)',
                  icon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  validator: Validators.email,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _conditionController,
                  label: 'Condition (e.g. Diabetes)',
                  icon: Icons.monitor_heart_outlined,
                  validator: (v) => Validators.required(v, 'the condition'),
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _careController,
                  label: 'Care instructions',
                  icon: Icons.assignment_outlined,
                  maxLines: 3,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _followUpController,
                  label: 'Follow-up plan',
                  icon: Icons.event_note_outlined,
                  maxLines: 3,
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
                      : Text(_isEdit ? 'Save Changes' : 'Add Patient'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}