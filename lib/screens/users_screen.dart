import 'dart:convert';
import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../widgets/animated_page_route.dart';
import 'detailed-user.dart';

ImageProvider? _imageFromFoto(String foto) {
  if (foto.isEmpty) return null;
  if (foto.startsWith('http://') || foto.startsWith('https://')) {
    return NetworkImage(foto);
  }

  try {
    final cleanBase64 = foto.startsWith('data:image') && foto.contains(',')
        ? foto.split(',').last
        : foto;
    final normalizedBase64 = cleanBase64.replaceAll(RegExp(r'\s+'), '');
    final bytes = base64Decode(normalizedBase64);
    return MemoryImage(bytes);
  } catch (_) {
    return null;
  }
}

class UsersScreen extends StatelessWidget {
  const UsersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = AuthService();

    return FutureBuilder<List<Map<String, dynamic>>>(
      future: authService.getUsers(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFFB56BFF)),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF111017),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFF2A2833)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off_rounded,
                        color: Color(0xFFB56BFF), size: 48),
                    const SizedBox(height: 12),
                    const Text(
                      'No se pudieron cargar los usuarios',
                      textAlign: TextAlign.center,
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final users = snapshot.data ?? [];

        if (users.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: const Color(0xFF111017),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFF2A2833)),
                ),
                child: const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.people_outline_rounded,
                        color: Color(0xFFB56BFF), size: 48),
                    SizedBox(height: 12),
                    Text(
                      'No hay usuarios registrados',
                      textAlign: TextAlign.center,
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Cuando existan usuarios, aparecerán aquí con su foto y email.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
          itemCount: users.length,
          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final user = users[index];
            final foto = (user['foto'] ?? '').toString();
            final fotoProvider = _imageFromFoto(foto);
            final nombreCompleto = (user['nombre'] ?? 'Sin nombre').toString();
            final email = (user['email'] ?? 'Sin email').toString();

            return Container(
              decoration: BoxDecoration(
                color: const Color(0xFF111017),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFF2A2833)),
              ),
              child: ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                onTap: () {
                  Navigator.of(context).push(
                    AnimatedPageRoute(
                      builder: (context) => DetailedUserScreen(user: user),
                      transitionDuration: const Duration(milliseconds: 500),
                    ),
                  );
                },
                leading: CircleAvatar(
                  radius: 28,
                  backgroundColor: const Color(0xFF1A1723),
                  backgroundImage: fotoProvider,
                  child: fotoProvider == null
                      ? const Icon(Icons.person_rounded,
                          color: Color(0xFFB56BFF))
                      : null,
                ),
                title: Text(
                  nombreCompleto,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    email,
                    style: const TextStyle(color: Colors.white70),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
