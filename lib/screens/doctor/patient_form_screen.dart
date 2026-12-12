import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/phone_utils.dart';
import '../../core/utils/validators.dart';
import '../../models/patient.dart';
import '../../providers/auth_provider.dart';
import '../../services/patient_invite_service.dart';
import '../../services/patient_service.dart';
import '../../widgets/custom_text_field.dart';
import 'patient_invite_screen.dart';
import '../../models/reading.dart';

class PatientFormScreen extends StatefulWidget {
  final Patient? patient; // null = add new, not null = edit

  const PatientFormScreen({super.key, this.patient});

  @override
  State<PatientFormScreen> createState() => _PatientFormScreenState();
}

class _PatientFormScreenState extends State<PatientFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _service = PatientService();
  final _inviteService = PatientInviteService();

  late final TextEditingController _nameController;
  late final TextEditingController _ageController;
  late final TextEditingController _phoneController;
  late final TextEditingController _conditionController;
  late final TextEditingController _careController;
  late final TextEditingController _followUpController;

  String _gender = 'Male';
  bool _saving = false;
  late Set<String> _monitored; // readings this patient should record

  bool get _isEdit => widget.patient != null;

  @override
  void initState() {
    super.initState();
    final p = widget.patient;
    _nameController = TextEditingController(text: p?.name ?? '');
    _ageController =
        TextEditingController(text: p != null ? p.age.toString() : '');
    _phoneController = TextEditingController(text: p?.phone ?? '');
    _conditionController = TextEditingController(text: p?.condition ?? '');
    _careController = TextEditingController(text: p?.careInstructions ?? '');
    _followUpController = TextEditingController(text: p?.followUpPlan ?? '');
    if (p != null && p.gender.isNotEmpty) _gender = p.gender;
    _monitored = p != null ? {...p.monitoredReadings} : <String>{};
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _phoneController.dispose();
    _conditionController.dispose();
    _careController.dispose();
    _followUpController.dispose();
    super.dispose();
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.red),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_monitored.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one reading to monitor'),
          backgroundColor: AppColors.red,
        ),
      );
      return;
    }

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
        email: widget.patient?.email ?? '', // kept for older patients
        condition: _conditionController.text.trim(),
        careInstructions: _careController.text.trim(),
        followUpPlan: _followUpController.text.trim(),
        monitoredReadings: Reading.allTypes.where(_monitored.contains).toList(),
      );

      if (_isEdit) {
        await _service.updatePatient(patient);
        if (mounted) Navigator.pop(context);
      } else {
        final invite = await _inviteService.createPatient(
          patient: patient,
          doctorId: doctorId,
        );
        if (!mounted) return;

        // Show the code + password screen instead of this form
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => PatientInviteScreen(invite: invite),
          ),
        );
      }
    } on FirebaseAuthException catch (e) {
      _fail(
        e.code == 'network-request-failed'
            ? 'No internet connection.'
            : 'Could not create the patient login. Please try again.',
      );
    } catch (_) {
      _fail('Could not save. Please check your internet and try again.');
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
                  label: 'WhatsApp number (e.g. 03001234567)',
                  icon: Icons.chat_outlined,
                  keyboardType: TextInputType.phone,
                  validator: (v) => PhoneUtils.isValid(v ?? '')
                      ? null
                      : 'Enter a valid WhatsApp number',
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
                const Text(
                  'Readings to monitor',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.indigo,
                    fontSize: 16,
                  ),
                ),
                const Text(
                  'Your patient sees these first. They can still record the '
                      'other readings if needed.',
                  style: TextStyle(fontSize: 12, color: AppColors.greyText),
                ),
                const SizedBox(height: 4),
                for (final type in Reading.allTypes)
                  CheckboxListTile(
                    value: _monitored.contains(type),
                    onChanged: (checked) {
                      setState(() {
                        if (checked == true) {
                          _monitored.add(type);
                        } else {
                          _monitored.remove(type);
                        }
                      });
                    },
                    activeColor: AppColors.indigo,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    secondary: Icon(
                      Reading.iconFor(type),
                      color: AppColors.red,
                    ),
                    title: Text(Reading.labelFor(type)),
                    subtitle: Text(Reading.unitFor(type)),
                  ),
                if (!_isEdit) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.indigo.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: AppColors.indigo,
                          size: 20,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'A patient code and a temporary password will be '
                                'created. On the next screen you can send them to '
                                'the patient on WhatsApp.',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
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