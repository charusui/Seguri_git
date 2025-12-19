import 'dart:convert';

class ScanLog {
  final String sender;
  final String message;
  final bool isSafe;
  final String type;
  final String explanation;
  final DateTime timestamp;

  ScanLog({
    required this.sender,
    required this.message,
    required this.isSafe,
    required this.type,
    required this.explanation,
    required this.timestamp,
  });

  // Convert to JSON (For Saving to Storage)
  Map<String, dynamic> toMap() {
    return {
      'sender': sender,
      'message': message,
      'isSafe': isSafe,
      'type': type,
      'explanation': explanation,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  // Create from JSON (For Loading from Storage)
  factory ScanLog.fromMap(Map<String, dynamic> map) {
    return ScanLog(
      sender: map['sender'],
      message: map['message'],
      isSafe: map['isSafe'],
      type: map['type'],
      explanation: map['explanation'],
      timestamp: DateTime.parse(map['timestamp']),
    );
  }

  String toJson() => json.encode(toMap());
  factory ScanLog.fromJson(String source) => ScanLog.fromMap(json.decode(source));
}