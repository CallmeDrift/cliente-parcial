import 'package:flutter/material.dart';
import '../services/message_service.dart';
import '../models/message.dart';

class ReceivedMessagesScreen extends StatefulWidget {
  const ReceivedMessagesScreen({super.key});

  @override
  State<ReceivedMessagesScreen> createState() => _ReceivedMessagesScreenState();
}

class _ReceivedMessagesScreenState extends State<ReceivedMessagesScreen> {
  final _messageService = MessageService();

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Mensajes'),
          bottom: const TabBar(
            indicatorColor: Color(0xFFB56BFF),
            tabs: [
              Tab(text: 'Recibidos'),
              Tab(text: 'Enviados'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildMessagesList(
              future: _messageService.getReceivedMessages(),
              isReceived: true,
            ),
            _buildMessagesList(
              future: _messageService.getSentMessages(),
              isReceived: false,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessagesList({
    required Future<List<Message>> future,
    required bool isReceived,
  }) {
    return FutureBuilder<List<Message>>(
      future: future,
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
                    const Icon(Icons.error_outline_rounded,
                        color: Color(0xFFB56BFF), size: 48),
                    const SizedBox(height: 12),
                    const Text(
                      'Error al cargar mensajes',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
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

        final messages = snapshot.data ?? [];

        if (messages.isEmpty) {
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
                    Icon(Icons.mail_outline_rounded,
                        color: Color(0xFFB56BFF), size: 48),
                    SizedBox(height: 12),
                    Text(
                      'No hay mensajes para mostrar',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Cuando existan mensajes, aparecerán aquí.',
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
          itemCount: messages.length,
          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final message = messages[index];
            final senderLabel = isReceived
                ? (message.senderName.isNotEmpty ? message.senderName : message.senderEmail)
                : (message.recipientName.isNotEmpty ? message.recipientName : message.recipientEmail);

            return Container(
              decoration: BoxDecoration(
                color: const Color(0xFF111017),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF2A2833)),
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatDateTime(message.timestamp),
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isReceived ? 'De: $senderLabel' : 'Para: ${message.recipientEmail}',
                    style: const TextStyle(
                      color: Color(0xFFB56BFF),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0D0C12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      message.body,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  String _formatDateTime(DateTime dateTime) {
    final local = dateTime.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final year = local.year.toString();
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');

    return '$day/$month/$year $hour:$minute';
  }
}
