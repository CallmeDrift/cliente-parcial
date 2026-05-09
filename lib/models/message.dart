class Message {
  final String title;
  final String body;
  final String senderName;
  final String senderEmail;
  final String recipientName;
  final String recipientEmail;
  final String deviceToken;
  final String? firebaseResponse;
  final DateTime timestamp;

  Message({
    required this.title,
    required this.body,
    required this.senderName,
    required this.senderEmail,
    required this.recipientName,
    required this.recipientEmail,
    required this.deviceToken,
    this.firebaseResponse,
    required this.timestamp,
  });

  static String _nameFromEmail(String email) {
    final localPart = email.split('@').first.trim();
    return localPart.isEmpty ? 'Sin nombre' : localPart;
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'body': body,
      'senderName': senderName,
      'senderEmail': senderEmail,
      'recipientName': recipientName,
      'recipientEmail': recipientEmail,
      'deviceToken': deviceToken,
      'firebaseResponse': firebaseResponse,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory Message.fromMap(Map<String, dynamic> map) {
    final senderEmail = map['senderEmail'] ?? '';
    final recipientEmail = map['recipientEmail'] ?? '';
    final senderName = (map['senderName'] ?? '').toString().trim();
    final recipientName = (map['recipientName'] ?? '').toString().trim();

    return Message(
      title: map['title'] ?? '',
      body: map['body'] ?? '',
      senderName: senderName.isNotEmpty ? senderName : _nameFromEmail(senderEmail.toString()),
      senderEmail: senderEmail,
      recipientName: recipientName.isNotEmpty ? recipientName : _nameFromEmail(recipientEmail.toString()),
      recipientEmail: recipientEmail,
      deviceToken: map['deviceToken'] ?? '',
      firebaseResponse: map['firebaseResponse'],
      timestamp: DateTime.parse(map['timestamp'] ?? DateTime.now().toIso8601String()),
    );
  }

  @override
  String toString() {
    return 'Message(title: $title, senderName: $senderName, senderEmail: $senderEmail, recipientName: $recipientName, recipientEmail: $recipientEmail, timestamp: $timestamp)';
  }
}
