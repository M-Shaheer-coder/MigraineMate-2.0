import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;

import '../../services/data_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // Replace these two values with your Cloudinary details.
  static const String cloudName = 'mvgmw6wx';
  static const String uploadPreset = 'migraine_upload';

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  XFile? _selectedImage;
  String? _photoUrl;

  bool _loading = true;
  bool _saving = false;
  bool _removePhoto = false;

  String _email = '';
  DateTime? _createdAt;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw Exception('Please sign in first.');
      }

      final profile = await DataService().getProfile();

      if (!mounted) return;

      final createdValue = profile?['createdAt'];

      setState(() {
        _nameController.text =
            (profile?['name'] ?? user.displayName ?? '').toString();

        _email = user.email ?? '';

        _photoUrl = (profile?['photoURL'] ?? user.photoURL)?.toString();

        if (createdValue is Timestamp) {
          _createdAt = createdValue.toDate();
        }

        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _loading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load profile: $e')),
      );
    }
  }

  Future<void> _pickImage() async {
    try {
      final image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1200,
      );

      if (image == null || !mounted) return;

      setState(() {
        _selectedImage = image;
        _removePhoto = false;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not select picture: $e')),
      );
    }
  }

  Future<String> _uploadImage(XFile image) async {
    if (cloudName == 'YOUR_CLOUDINARY_CLOUD_NAME' ||
        uploadPreset == 'YOUR_UNSIGNED_UPLOAD_PRESET') {
      throw Exception(
        'Please configure your Cloudinary cloud name and upload preset.',
      );
    }

    final url = Uri.parse(
      'https://api.cloudinary.com/v1_1/$cloudName/image/upload',
    );

    final bytes = await image.readAsBytes();

    final request = http.MultipartRequest('POST', url);

    request.fields['upload_preset'] = uploadPreset;

    request.files.add(
      http.MultipartFile.fromBytes(
        'file',
        bytes,
        filename: image.name,
      ),
    );

    final streamedResponse = await request.send().timeout(
          const Duration(seconds: 60),
        );

    final response = await http.Response.fromStream(streamedResponse);

    final data = jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode != 200) {
      throw Exception(
        data['error']?['message']?.toString() ?? 'Image upload failed.',
      );
    }

    final secureUrl = data['secure_url']?.toString();

    if (secureUrl == null || secureUrl.isEmpty) {
      throw Exception('Cloudinary did not return an image URL.');
    }

    return secureUrl;
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in again.')),
      );
      return;
    }

    setState(() => _saving = true);

    try {
      String? finalPhotoUrl = _photoUrl;

      if (_selectedImage != null) {
        finalPhotoUrl = await _uploadImage(_selectedImage!);
      } else if (_removePhoto) {
        finalPhotoUrl = null;
      }

      final newName = _nameController.text.trim();

      await DataService().updateProfile({
        'name': newName,
        'email': user.email,
        'photoURL': finalPhotoUrl,
      });

      await user.updateDisplayName(newName);
      await user.updatePhotoURL(finalPhotoUrl);
      await user.reload();

      if (!mounted) return;

      setState(() {
        _photoUrl = finalPhotoUrl;
        _selectedImage = null;
        _removePhoto = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile updated successfully!'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save profile: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Widget _buildProfilePicture() {
    if (_selectedImage != null) {
      return FutureBuilder(
        future: _selectedImage!.readAsBytes(),
        builder: (context, snapshot) {
          if (snapshot.hasData) {
            return CircleAvatar(
              radius: 58,
              backgroundImage: MemoryImage(snapshot.data!),
            );
          }

          return const CircleAvatar(
            radius: 58,
            child: CircularProgressIndicator(),
          );
        },
      );
    }

    if (!_removePhoto && _photoUrl != null && _photoUrl!.isNotEmpty) {
      return CircleAvatar(
        radius: 58,
        backgroundColor: const Color(0xFF263D60),
        backgroundImage: NetworkImage(_photoUrl!),
        onBackgroundImageError: (_, __) {},
      );
    }

    return const CircleAvatar(
      radius: 58,
      backgroundColor: Color(0xFF263D60),
      child: Icon(
        Icons.person,
        size: 55,
        color: Color(0xFF72E5ED),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B1028),
      appBar: AppBar(
        title: const Text('My Profile'),
        backgroundColor: Colors.transparent,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const SizedBox(height: 12),
                  Center(
                    child: Stack(
                      children: [
                        _buildProfilePicture(),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: InkWell(
                            onTap: _saving ? null : _pickImage,
                            borderRadius: BorderRadius.circular(30),
                            child: const CircleAvatar(
                              radius: 20,
                              backgroundColor: Color(0xFF39D9E8),
                              child: Icon(
                                Icons.camera_alt,
                                color: Color(0xFF10152E),
                                size: 20,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: TextButton.icon(
                      onPressed: _saving ? null : _pickImage,
                      icon: const Icon(Icons.photo_library_outlined),
                      label: const Text('Choose profile picture'),
                    ),
                  ),
                  if (_photoUrl != null || _selectedImage != null)
                    Center(
                      child: TextButton(
                        onPressed: _saving
                            ? null
                            : () {
                                setState(() {
                                  _selectedImage = null;
                                  _removePhoto = true;
                                });
                              },
                        child: const Text(
                          'Remove profile picture',
                          style: TextStyle(color: Colors.redAccent),
                        ),
                      ),
                    ),
                  const SizedBox(height: 20),
                  const Center(
                    child: Text(
                      'Your Wellness Profile',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Center(
                    child: Text(
                      'Manage your personal account information.',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF202747),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.12),
                      ),
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Personal Information',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 22),
                          TextFormField(
                            controller: _nameController,
                            decoration: const InputDecoration(
                              labelText: 'Full Name',
                              prefixIcon: Icon(Icons.person_outline),
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Please enter your name';
                              }

                              return null;
                            },
                          ),
                          const SizedBox(height: 18),
                          TextFormField(
                            initialValue: _email,
                            readOnly: true,
                            decoration: const InputDecoration(
                              labelText: 'Email Address',
                              prefixIcon: Icon(Icons.email_outlined),
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 18),
                          if (_createdAt != null)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(
                                Icons.calendar_today_outlined,
                                color: Color(0xFF39D9E8),
                              ),
                              title: const Text('Member since'),
                              subtitle: Text(
                                '${_createdAt!.day}/${_createdAt!.month}/${_createdAt!.year}',
                              ),
                            ),
                          const SizedBox(height: 20),
                          FilledButton.icon(
                            onPressed: _saving ? null : _saveProfile,
                            icon: const Icon(Icons.save_outlined),
                            label: Text(
                              _saving ? 'Saving...' : 'Save Changes',
                            ),
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.all(16),
                              backgroundColor: const Color(0xFF39D9E8),
                              foregroundColor: const Color(0xFF10152E),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Your profile information is stored in your '
                    'personal account. Your profile picture is hosted '
                    'separately by Cloudinary.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white60,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
