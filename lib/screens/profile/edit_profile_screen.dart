import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../data/countries.dart';
import '../../models/app_user.dart';
import '../../services/cloudinary_service.dart';
import '../../services/firestore_service.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/primary_button.dart';

class EditProfileScreen extends StatefulWidget {
  final AppUser user;
  const EditProfileScreen({super.key, required this.user});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firestore = FirestoreService();
  late final TextEditingController _firstName;
  late final TextEditingController _lastName;
  late final TextEditingController _username;
  late final TextEditingController _age;
  late final TextEditingController _occupation;
  late final TextEditingController _city;
  late final TextEditingController _zip;
  late final TextEditingController _bio;

  String? _sex, _hobby, _habit, _status, _country;
  String? _photoUrl;
  Uint8List? _localImageBytes;
  bool _saving = false;
  bool _uploadingPhoto = false;
  List<String> _interestTags = [];

  static const List<String> _allTags = [
    'Language Practice', 'Travel Tips', 'Gaming',
    'Serious Dating', 'Just Venting', 'Music', 'Fitness', 'Tech',
  ];

  @override
  void initState() {
    super.initState();
    final u = widget.user;
    _firstName = TextEditingController(text: u.firstName);
    _lastName = TextEditingController(text: u.lastName);
    _username = TextEditingController(text: u.username);
    _age = TextEditingController(text: u.age?.toString() ?? '');
    _occupation = TextEditingController(text: u.occupation);
    _city = TextEditingController(text: u.city);
    _zip = TextEditingController(text: u.zip);
    _bio = TextEditingController(text: u.bio);
    _photoUrl = u.photoUrl.isNotEmpty ? u.photoUrl : null;
    _sex = u.sex.isNotEmpty ? u.sex : null;
    _hobby = u.hobby.isNotEmpty ? u.hobby : null;
    _habit = u.habit.isNotEmpty ? u.habit : null;
    _status = u.status.isNotEmpty ? u.status : null;
    _country = u.country.isNotEmpty ? u.country : null;
    _interestTags = List<String>.from(u.interestTags);
  }

  Future<void> _pickAndUpload() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (picked == null) return;
    setState(() => _uploadingPhoto = true);
    try {
      setState(() => _localImageBytes = null);
      final bytes = await picked.readAsBytes();
      setState(() => _localImageBytes = bytes);
      final url = await CloudinaryService.uploadImage(picked);
      if (url != null) {
        setState(() => _photoUrl = url);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Photo upload failed. Check your internet connection.'), backgroundColor: Colors.red),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Upload error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      setState(() => _uploadingPhoto = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await _firestore.updateProfile(widget.user.uid, {
        'firstName': _firstName.text.trim(),
        'lastName': _lastName.text.trim(),
        'username': _username.text.trim(),
        'age': int.tryParse(_age.text.trim()),
        'occupation': _occupation.text.trim(),
        'city': _city.text.trim(),
        'zip': _zip.text.trim(),
        'bio': _bio.text.trim(),
        if (_photoUrl != null) 'photoUrl': _photoUrl,
        'sex': _sex ?? '',
        'hobby': _hobby ?? '',
        'habit': _habit ?? '',
        'status': _status ?? '',
        'country': _country ?? '',
        'interestTags': _interestTags,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated successfully!')),
        );
        Navigator.pop(context);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profile')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _photoUploadSection(),
              const SizedBox(height: 20),
              CustomTextField(controller: _firstName, label: 'First name', icon: Icons.badge_outlined,
                  validator: (v) => (v == null || v.isEmpty) ? 'Required' : null),
              CustomTextField(controller: _lastName, label: 'Last name', icon: Icons.badge_outlined),
              CustomTextField(controller: _username, label: 'Username', icon: Icons.alternate_email),
              CustomTextField(controller: _age, label: 'Age', icon: Icons.cake_outlined, keyboardType: TextInputType.number),
              CustomTextField(controller: _occupation, label: 'Occupation', icon: Icons.work_outline),
              _dropdown('Sex', _sex, ProfileOptions.sex, (v) => setState(() => _sex = v)),
              CustomTextField(controller: _city, label: 'City', icon: Icons.location_city_outlined),
              _countryPicker(),
              CustomTextField(controller: _zip, label: 'Zip', icon: Icons.markunread_mailbox_outlined),
              _dropdown('Hobby', _hobby, ProfileOptions.hobbies, (v) => setState(() => _hobby = v)),
              _dropdown('Habit', _habit, ProfileOptions.habits, (v) => setState(() => _habit = v)),
              _dropdown('Status', _status, ProfileOptions.statuses, (v) => setState(() => _status = v)),
              CustomTextField(controller: _bio, label: 'Bio', icon: Icons.notes_outlined),
              const SizedBox(height: 8),
              _interestTagsPicker(),
              const SizedBox(height: 20),
              PrimaryButton(label: 'Save Changes', loading: _saving, onPressed: _save),
            ],
          ),
        ),
      ),
    );
  }

  Widget _photoUploadSection() {
    return Center(
      child: GestureDetector(
        onTap: _uploadingPhoto ? null : _pickAndUpload,
        child: Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.maroon.withValues(alpha: 0.08),
            boxShadow: glowShadow(),
            image: _localImageBytes != null
                ? DecorationImage(image: MemoryImage(_localImageBytes!), fit: BoxFit.cover)
                : _photoUrl != null
                    ? DecorationImage(image: NetworkImage(_photoUrl!), fit: BoxFit.cover)
                    : null,
          ),
          child: _uploadingPhoto
              ? const CircularProgressIndicator(color: AppColors.pink)
              : (_localImageBytes == null && _photoUrl == null)
                  ? const Icon(Icons.add_a_photo, size: 40, color: AppColors.maroon)
                  : null,
        ),
      ),
    );
  }

  Widget _countryPicker() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: DropdownButtonFormField<String>(
        initialValue: _country,
        decoration: const InputDecoration(labelText: 'Country', prefixIcon: Icon(Icons.flag_outlined)),
        items: kCountries
            .map((c) => DropdownMenuItem(value: c.name, child: Text('${c.flag}  ${c.name}')))
            .toList(),
        onChanged: (v) => setState(() => _country = v),
      ),
    );
  }

  Widget _dropdown(String label, String? value, List<String> options, ValueChanged<String?> onChanged) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: DropdownButtonFormField<String>(
        initialValue: value,
        decoration: InputDecoration(labelText: label),
        items: options.map((o) => DropdownMenuItem(value: o, child: Text(o))).toList(),
        onChanged: onChanged,
      ),
    );
  }

  Widget _interestTagsPicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Interest Tags',
            style: TextStyle(
                color: AppColors.mutedText, fontSize: 13, fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _allTags.map((tag) {
            final selected = _interestTags.contains(tag);
            return GestureDetector(
              onTap: () => setState(() {
                if (selected) {
                  _interestTags.remove(tag);
                } else {
                  _interestTags.add(tag);
                }
              }),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: selected ? AppColors.maroon : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: selected ? AppColors.maroon : Colors.grey.shade300),
                ),
                child: Text(tag,
                    style: TextStyle(
                        fontSize: 12,
                        color: selected ? Colors.white : AppColors.mutedText,
                        fontWeight:
                            selected ? FontWeight.w600 : FontWeight.normal)),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
