import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/auth_service.dart';
import '../services/firebase_service.dart';
import '../services/message_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _nombreCtrl = TextEditingController();
  final _telefonoCtrl = TextEditingController();
  final _cargoCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  final _auth = AuthService();
  final _picker = ImagePicker();
  bool _loading = false;
  Uint8List? _previewImage;
  String? _fotoBase64;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _nombreCtrl.dispose();
    _telefonoCtrl.dispose();
    _cargoCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final selected = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1280,
      );

      if (selected == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No seleccionaste ninguna imagen')),
        );
        return;
      }

      final bytes = await selected.readAsBytes();
      setState(() {
        _previewImage = bytes;
        _fotoBase64 = base64Encode(bytes);
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo abrir la galeria: $e')),
      );
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_fotoBase64 == null || _fotoBase64!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona una imagen de perfil')),
      );
      return;
    }
    setState(() => _loading = true);
    try {
      final registerResponse = await _auth.register(
        email: _emailCtrl.text.trim(),
        password: _passwordCtrl.text,
        foto: _fotoBase64!,
        nombreCompleto: _nombreCtrl.text.trim(),
        telefono: _telefonoCtrl.text.trim(),
        cargo: _cargoCtrl.text.trim(),
        tokenFCM: FirebaseService().fcmToken,
      );
      await MessageService().setCurrentUserNameFromAuthResponse(
        registerResponse,
      );
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/users');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF05040A),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: const Color(0xFF111017),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFF2A2833)),
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Crear cuenta',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Completa los campos para registrar un usuario nuevo.',
                        style: TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 20),
                      _FlatField(
                        controller: _emailCtrl,
                        label: 'Email',
                        icon: Icons.alternate_email_rounded,
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) =>
                            (v == null || v.isEmpty) ? 'Required' : null,
                      ),
                      const SizedBox(height: 14),
                      _FlatField(
                        controller: _passwordCtrl,
                        label: 'Password',
                        icon: Icons.lock_rounded,
                        obscureText: true,
                        validator: (v) {
                          if (v == null || v.isEmpty) {
                            return 'Required';
                          } else {
                            return null;
                          }
                        },
                      ),
                      const SizedBox(height: 14),
                      OutlinedButton.icon(
                        onPressed: _pickImage,
                        icon: const Icon(Icons.image_rounded),
                        label: Text(
                          _previewImage == null
                              ? 'Seleccionar imagen de perfil'
                              : 'Cambiar imagen',
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (_previewImage != null)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.memory(
                            _previewImage!,
                            height: 120,
                            width: 120,
                            fit: BoxFit.cover,
                          ),
                        ),
                      const SizedBox(height: 14),
                      _FlatField(
                        controller: _nombreCtrl,
                        label: 'Nombre completo',
                        icon: Icons.person_rounded,
                        validator: (v) {
                          if (v == null || v.isEmpty) {
                            return 'Required';
                          } else {
                            return null;
                          }
                        },
                      ),
                      const SizedBox(height: 14),
                      _FlatField(
                        controller: _telefonoCtrl,
                        label: 'Telefono',
                        icon: Icons.phone_rounded,
                        keyboardType: TextInputType.phone,
                        validator: (v) {
                          if (v == null || v.isEmpty) {
                            return 'Required';
                          } else {
                            return null;
                          }
                        },
                      ),
                      const SizedBox(height: 14),
                      _FlatField(
                        controller: _cargoCtrl,
                        label: 'Cargo',
                        icon: Icons.work_rounded,
                        validator: (v) {
                          if (v == null || v.isEmpty) {
                            return 'Required';
                          } else {
                            return null;
                          }
                        },
                      ),
                      const SizedBox(height: 22),
                      _loading
                          ? const Center(
                              child: CircularProgressIndicator(
                                color: Color(0xFFB56BFF),
                              ),
                            )
                          : _FlatActionButton(
                              label: 'Registrarse',
                              onPressed: _submit,
                            ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FlatField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final TextInputType? keyboardType;
  final bool obscureText;
  final String? Function(String?)? validator;

  const _FlatField({
    required this.controller,
    required this.label,
    required this.icon,
    this.keyboardType,
    this.obscureText = false,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      validator: validator,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: const Color(0xFFB56BFF)),
      ),
    );
  }
}

class _FlatActionButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;

  const _FlatActionButton({required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFB56BFF),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
        ),
        onPressed: onPressed,
        child: Text(label),
      ),
    );
  }
}
