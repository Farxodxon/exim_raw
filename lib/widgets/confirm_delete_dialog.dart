// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

/// Umumiy tasdiqlash dialogi (kirim, katalog, bog'lanish o'chirish).
///
/// [children] — dialog oynasining asosiy qismi (masalan, [_deleteInfoRow] qatorlar).
/// [icon] — sarlavha yanidagi ogohlantirish ikonasi.
Future<bool?> showConfirmDeleteDialog({
  required BuildContext context,
  required String title,
  required List<Widget> children,
  IconData icon = Icons.warning,
  String warningText = "Bu amalni qaytarib bo'lmaydi.",
  String confirmText = "O'chirish",
  String cancelText = "Bekor",
}) {
  return showDialog<bool>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: context.palette.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Icon(icon, color: context.palette.warning, size: 28),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 18),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: children,
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              color: context.palette.danger.withValues(alpha: 0.1),
              child: Text(
                warningText,
                style: TextStyle(color: context.palette.danger, fontWeight: FontWeight.w600),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: Text(cancelText),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: context.palette.danger,
                      foregroundColor: context.palette.onAccent,
                    ),
                    onPressed: () => Navigator.pop(ctx, true),
                    child: Text(confirmText),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
