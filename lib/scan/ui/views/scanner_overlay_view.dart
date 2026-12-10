import 'package:flutter/material.dart';

/// Large, spacious viewfinder frame making it effortless to frame CCCD,
/// VNeID screens, QR codes, and wide 2-line Passport MRZ.
class ScannerOverlayView extends StatelessWidget {
  const ScannerOverlayView({
    super.key,
    required this.laserAnimation,
  });

  final Animation<double> laserAnimation;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final boxWidth = constraints.maxWidth * 0.92;
        final maxBoxHeight = (constraints.maxHeight - 202.0).clamp(
          120.0,
          constraints.maxHeight,
        );
        final desiredMinHeight = (boxWidth * 0.92).clamp(120.0, maxBoxHeight);
        final desiredMaxHeight =
            (boxWidth * 1.18).clamp(desiredMinHeight, maxBoxHeight);
        final boxHeight = (constraints.maxHeight * 0.54).clamp(
          desiredMinHeight,
          desiredMaxHeight,
        );
        final left = (constraints.maxWidth - boxWidth) / 2;
        final maxTop = constraints.maxHeight - boxHeight - 110;
        final top = maxTop >= 92.0
            ? ((constraints.maxHeight - boxHeight) / 2 - 14).clamp(92.0, maxTop)
            : ((constraints.maxHeight - boxHeight) / 2)
                .clamp(0.0, constraints.maxHeight - boxHeight);
        final scanRect = Rect.fromLTWH(left, top, boxWidth, boxHeight);

        return IgnorePointer(
          child: Stack(
            children: [
              RepaintBoundary(
                child: CustomPaint(
                  size: Size(constraints.maxWidth, constraints.maxHeight),
                  painter: ScannerOverlayPainter(scanRect: scanRect),
                ),
              ),
              AnimatedBuilder(
                animation: laserAnimation,
                builder: (context, child) {
                  final y = scanRect.top +
                      14 +
                      (scanRect.height - 28) * laserAnimation.value;
                  return Positioned(
                    left: scanRect.left + 12,
                    top: y,
                    width: scanRect.width - 24,
                    child: child!,
                  );
                },
                child: RepaintBoundary(
                  child: Container(
                    height: 2.5,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Colors.transparent,
                          Color(0xFF2DD4BF),
                          Color(0xFF5EEAD4),
                          Color(0xFF2DD4BF),
                          Colors.transparent,
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF2DD4BF).withValues(alpha: 0.7),
                          blurRadius: 10,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class ScannerOverlayPainter extends CustomPainter {
  ScannerOverlayPainter({required this.scanRect});

  final Rect scanRect;

  @override
  void paint(Canvas canvas, Size size) {
    final fullRect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(scanRect, const Radius.circular(20));

    final overlayPaint = Paint()..color = Colors.black.withValues(alpha: 0.50);
    final cutoutPath = Path()
      ..addRect(fullRect)
      ..addRRect(rrect)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(cutoutPath, overlayPaint);

    final borderPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.32)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawRRect(rrect, borderPaint);

    final cornerPaint = Paint()
      ..color = const Color(0xFF2DD4BF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round;

    const cornerLen = 32.0;
    const r = 20.0;
    final l = scanRect.left;
    final t = scanRect.top;
    final ri = scanRect.right;
    final b = scanRect.bottom;

    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(l, t + cornerLen)
        ..lineTo(l, t + r)
        ..quadraticBezierTo(l, t, l + r, t)
        ..lineTo(l + cornerLen, t),
      cornerPaint,
    );
    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(ri - cornerLen, t)
        ..lineTo(ri - r, t)
        ..quadraticBezierTo(ri, t, ri, t + r)
        ..lineTo(ri, t + cornerLen),
      cornerPaint,
    );
    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(l, b - cornerLen)
        ..lineTo(l, b - r)
        ..quadraticBezierTo(l, b, l + r, b)
        ..lineTo(l + cornerLen, b),
      cornerPaint,
    );
    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(ri - cornerLen, b)
        ..lineTo(ri - r, b)
        ..quadraticBezierTo(ri, b, ri, b - r)
        ..lineTo(ri, b - cornerLen),
      cornerPaint,
    );
  }

  @override
  bool shouldRepaint(covariant ScannerOverlayPainter oldDelegate) {
    return oldDelegate.scanRect != scanRect;
  }
}
