import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../models/models.dart';

/// Displays a product photo chosen from the LOCAL device (stored as compressed
/// base64 bytes so it works offline on Android, iOS, and Web with no URL or paid
/// cloud storage). Falls back cleanly to a crisp custom-painted visor shield.
class VisorProductImage extends StatelessWidget {
  const VisorProductImage({
    super.key,
    required this.product,
    this.width = 74,
    this.height = 74,
    this.borderRadius = 12,
  });

  final VisorProduct product;
  final double width;
  final double height;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    final raw = product.imageBase64.trim();

    Widget fallback() => _IllustratedVisor(product: product);

    Uint8List? bytes;
    if (raw.isNotEmpty) {
      try {
        bytes = base64Decode(raw);
      } catch (_) {
        bytes = null;
      }
    }

    return ClipRRect(
      borderRadius: radius,
      child: SizedBox(
        width: width,
        height: height,
        child: bytes != null
            ? Image.memory(
                bytes,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                errorBuilder: (_, __, ___) => fallback(),
              )
            : fallback(),
      ),
    );
  }
}

class VisorBytesPreview extends StatelessWidget {
  const VisorBytesPreview({
    super.key,
    required this.base64Data,
    this.size = 76,
    this.borderRadius = 12,
  });

  final String base64Data;
  final double size;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    Uint8List? bytes;
    if (base64Data.isNotEmpty) {
      try {
        bytes = base64Decode(base64Data);
      } catch (_) {
        bytes = null;
      }
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(borderRadius),
          border: Border.all(color: const Color(0xFFCBD5E1)),
        ),
        child: bytes != null
            ? Image.memory(bytes, fit: BoxFit.cover)
            : const Icon(
                Icons.add_photo_alternate_outlined,
                color: Color(0xFF475569),
                size: 28,
              ),
      ),
    );
  }
}

class _IllustratedVisor extends StatelessWidget {
  const _IllustratedVisor({required this.product});

  final VisorProduct product;

  @override
  Widget build(BuildContext context) {
    final tint = Color(product.colorHex);
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: CustomPaint(
        painter: _VisorShieldPainter(
          tint: tint,
          isMirror: product.category.toLowerCase().contains('mirror') ||
              product.name.toLowerCase().contains('mirror'),
          isClear: product.category.toLowerCase().contains('local') ||
              product.category.toLowerCase().contains('standard') ||
              product.name.toLowerCase().contains('clear'),
        ),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              product.category.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 7.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.4,
                color: Color(0xFF334155),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VisorShieldPainter extends CustomPainter {
  _VisorShieldPainter({
    required this.tint,
    required this.isMirror,
    required this.isClear,
  });

  final Color tint;
  final bool isMirror;
  final bool isClear;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final path = Path()
      ..moveTo(w * 0.12, h * 0.34)
      ..quadraticBezierTo(w * 0.5, h * 0.10, w * 0.88, h * 0.34)
      ..quadraticBezierTo(w * 0.94, h * 0.56, w * 0.80, h * 0.67)
      ..quadraticBezierTo(w * 0.5, h * 0.78, w * 0.20, h * 0.67)
      ..quadraticBezierTo(w * 0.06, h * 0.56, w * 0.12, h * 0.34)
      ..close();

    final rect = Rect.fromLTWH(0, 0, w, h);
    final fillPaint = Paint()
      ..shader = (isMirror
              ? const LinearGradient(
                  colors: [
                    Color(0xFF334155),
                    Color(0xFF0369A1),
                    Color(0xFF0D9488),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : LinearGradient(
                  colors: isClear
                      ? [
                          const Color(0xFFE2E8F0),
                          const Color(0xFFCBD5E1),
                        ]
                      : [
                          tint.withValues(alpha: 0.92),
                          tint.withValues(alpha: 0.65),
                        ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ))
          .createShader(rect);

    canvas.drawPath(path, fillPaint);

    final glossPath = Path()
      ..moveTo(w * 0.22, h * 0.38)
      ..quadraticBezierTo(w * 0.44, h * 0.22, w * 0.64, h * 0.32)
      ..quadraticBezierTo(w * 0.42, h * 0.36, w * 0.24, h * 0.50)
      ..close();
    canvas.drawPath(
      glossPath,
      Paint()..color = Colors.white.withValues(alpha: isClear ? 0.7 : 0.32),
    );

    final clipPaint = Paint()..color = const Color(0xFF0F172A);
    canvas.drawCircle(Offset(w * 0.16, h * 0.44), w * 0.045, clipPaint);
    canvas.drawCircle(Offset(w * 0.84, h * 0.44), w * 0.045, clipPaint);

    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = const Color(0xFF334155).withValues(alpha: 0.75),
    );
  }

  @override
  bool shouldRepaint(covariant _VisorShieldPainter oldDelegate) =>
      oldDelegate.tint != tint ||
      oldDelegate.isMirror != isMirror ||
      oldDelegate.isClear != isClear;
}
