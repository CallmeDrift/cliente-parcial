import 'dart:convert';
import 'package:flutter/material.dart';
import '../services/message_service.dart';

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

class DetailedUserScreen extends StatelessWidget {
	final Map<String, dynamic> user;

	const DetailedUserScreen({super.key, required this.user});

	void _openMessageSheet(BuildContext context, String nombre, String emailDestinatario) {
		final messageController = TextEditingController();
		final messageService = MessageService();
		final recipientToken = (user['tokenFCM'] ?? user['token'] ?? 'sin_token').toString();

		showModalBottomSheet(
			context: context,
			isScrollControlled: true,
			backgroundColor: const Color(0xFF111017),
			shape: const RoundedRectangleBorder(
				borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
			),
			builder: (sheetContext) {
				return SafeArea(
					child: SingleChildScrollView(
						padding: EdgeInsets.only(
							left: 20,
							right: 20,
							top: 20,
							bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
						),
						child: Column(
							mainAxisSize: MainAxisSize.min,
							crossAxisAlignment: CrossAxisAlignment.stretch,
							children: [
								const Text(
									'Enviar mensaje',
									style: TextStyle(
										color: Colors.white,
										fontSize: 20,
										fontWeight: FontWeight.w700,
									),
								),
								const SizedBox(height: 8),
								Text(
									'Escribe un mensaje para $nombre.',
									style: const TextStyle(color: Colors.white70),
								),
								const SizedBox(height: 16),
								TextField(
									controller: messageController,
									maxLines: 4,
									style: const TextStyle(color: Colors.white),
									decoration: const InputDecoration(
										labelText: 'Mensaje',
										alignLabelWithHint: true,
									),
								),
								const SizedBox(height: 18),
								SizedBox(
									height: 50,
									child: ElevatedButton(
										onPressed: () async {
											final messageText = messageController.text.trim();
											if (messageText.isEmpty) return;
											try {
													final senderEmail = messageService.getCurrentUserEmail();
													final senderName = messageService.getCurrentUserName();
												await messageService.sendMessage(
													title: 'Nuevo mensaje de $senderEmail',
													body: messageText,
														senderName: senderName,
													senderEmail: senderEmail,
														recipientName: nombre,
													recipientEmail: emailDestinatario,
													deviceToken: recipientToken,
												);
												if (sheetContext.mounted) {
													Navigator.pop(sheetContext);
												}
												if (context.mounted) {
													ScaffoldMessenger.of(context).showSnackBar(
														SnackBar(
															content: Text('Mensaje enviado a $nombre'),
															backgroundColor: const Color(0xFFB56BFF),
														),
													);
												}
											} catch (e) {
												if (context.mounted) {
													ScaffoldMessenger.of(context).showSnackBar(
														SnackBar(
															content: Text('Error al enviar: $e'),
															backgroundColor: Colors.red,
														),
													);
												}
											}
										},
										style: ElevatedButton.styleFrom(
											backgroundColor: const Color(0xFFB56BFF),
											foregroundColor: Colors.white,
											shape: RoundedRectangleBorder(
												borderRadius: BorderRadius.circular(16),
											),
										),
										child: const Text('Enviar mensaje'),
									),
								),
							],
						),
					),
				);
			},
		);
	}

	@override
	Widget build(BuildContext context) {
		final nombre = (user['nombre'] ?? 'Sin nombre').toString();
		final email = (user['email'] ?? 'Sin email').toString();
		final foto = (user['foto'] ?? '').toString();
		final fotoProvider = _imageFromFoto(foto);
		final telefono =
				(user['telefono'] ?? 'Sin telefono')
						.toString();
		final cargo = (user['cargo'] ?? 'Sin cargo').toString();

		return Scaffold(
			appBar: AppBar(title: const Text('Perfil de usuario')),
			body: Padding(
				padding: const EdgeInsets.all(20),
				child: Column(
					crossAxisAlignment: CrossAxisAlignment.center,
					children: [
						CircleAvatar(
							radius: 54,
							backgroundColor: const Color(0xFF1A1723),
							backgroundImage: fotoProvider,
							child: fotoProvider == null
									? const Icon(Icons.person_rounded,
											size: 46, color: Color(0xFFB56BFF))
									: null,
						),
						const SizedBox(height: 24),
						_ProfileField(title: 'Nombre completo', value: nombre),
						_ProfileField(title: 'Email', value: email),
						_ProfileField(title: 'Numero telefonico', value: telefono),
						_ProfileField(title: 'Cargo', value: cargo),
						const SizedBox(height: 8),
						SizedBox(
							width: double.infinity,
							height: 52,
							child: ElevatedButton(
								onPressed: () => _openMessageSheet(context, nombre, email),
								style: ElevatedButton.styleFrom(
									backgroundColor: const Color(0xFFB56BFF),
									foregroundColor: Colors.white,
									shape: RoundedRectangleBorder(
										borderRadius: BorderRadius.circular(16),
									),
								),
								child: const Text(
									'Enviar mensaje',
									style: TextStyle(fontWeight: FontWeight.w700),
								),
							),
						),
					],
				),
			),
		);
	}
}

class _ProfileField extends StatelessWidget {
	final String title;
	final String value;

	const _ProfileField({required this.title, required this.value});

	@override
	Widget build(BuildContext context) {
		return Container(
			width: double.infinity,
			margin: const EdgeInsets.only(bottom: 12),
			padding: const EdgeInsets.all(14),
			decoration: BoxDecoration(
				color: const Color(0xFF111017),
				borderRadius: BorderRadius.circular(14),
				border: Border.all(color: const Color(0xFF2A2833)),
			),
			child: Column(
				crossAxisAlignment: CrossAxisAlignment.start,
				children: [
					Text(
						title,
						style: const TextStyle(
							color: Colors.white70,
							fontSize: 12,
							fontWeight: FontWeight.w500,
						),
					),
					const SizedBox(height: 6),
					Text(
						value,
						style: const TextStyle(
							color: Colors.white,
							fontSize: 15,
							fontWeight: FontWeight.w600,
						),
					),
				],
			),
		);
	}
}

