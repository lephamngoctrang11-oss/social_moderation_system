import 'package:flutter/material.dart';

enum FeedbackTone { neutral, success, warning, error }

void showAppFeedback(
  BuildContext context,
  String message, {
  FeedbackTone tone = FeedbackTone.neutral,
}) {
  final (icon, color) = switch (tone) {
    FeedbackTone.success => (Icons.check_circle_outline_rounded, const Color(0xFF65D6A1)),
    FeedbackTone.warning => (Icons.info_outline_rounded, const Color(0xFFFFC76A)),
    FeedbackTone.error => (Icons.error_outline_rounded, const Color(0xFFFF7777)),
    FeedbackTone.neutral => (Icons.notifications_none_rounded, const Color(0xFFB9B3FF)),
  };

  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF20212A),
        elevation: 8,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        content: Row(
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 10),
            Expanded(child: Text(message, style: const TextStyle(color: Colors.white))),
          ],
        ),
      ),
    );
}
