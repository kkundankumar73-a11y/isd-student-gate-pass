import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../services/ist_clock.dart';
import '../theme/app_theme.dart';

/// Displays the official ISD School Logo cleanly.
class IsdLogoWidget extends StatelessWidget {
  final double height;
  const IsdLogoWidget({super.key, this.height = 56});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Container(
        color: Colors.white,
        padding: const EdgeInsets.all(4),
        child: Image.asset(
          'assets/images/isd_logo.png',
          height: height,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => Container(
            height: height,
            width: height * 0.8,
            color: IsdTheme.bottleGreen,
            alignment: Alignment.center,
            child: const Text(
              'ISD',
              style: TextStyle(
                color: IsdTheme.goldenYellow,
                fontWeight: FontWeight.w900,
                fontSize: 18,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class StudentAvatar extends StatelessWidget {
  final Student student;
  final double radius;
  const StudentAvatar({super.key, required this.student, this.radius = 24});

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: Color(student.avatarColorValue),
      child: Text(
        student.initials,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: radius * 0.72,
        ),
      ),
    );
  }
}

class StatusBadge extends StatelessWidget {
  final String label;
  final Color color;

  const StatusBadge({super.key, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

/// Interactive finger-drawing Digital Signature Pad (zero external plugins).
class SignaturePad extends StatefulWidget {
  final ValueChanged<bool> onChanged;
  const SignaturePad({super.key, required this.onChanged});

  @override
  State<SignaturePad> createState() => SignaturePadState();
}

class SignaturePadState extends State<SignaturePad> {
  final List<List<Offset>> _strokes = [];

  bool get hasSignature => _strokes.any((s) => s.length > 1);

  void clear() {
    setState(() => _strokes.clear());
    widget.onChanged(false);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 130,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: hasSignature ? IsdTheme.bottleGreen : Colors.grey.shade400,
              width: 1.5,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: GestureDetector(
              onPanStart: (d) {
                setState(() => _strokes.add([d.localPosition]));
              },
              onPanUpdate: (d) {
                setState(() {
                  if (_strokes.isEmpty) _strokes.add([]);
                  _strokes.last.add(d.localPosition);
                });
                widget.onChanged(hasSignature);
              },
              child: CustomPaint(
                painter: _SignaturePainter(_strokes),
                child: hasSignature
                    ? const SizedBox.expand()
                    : Center(
                        child: Text(
                          'Sign here with finger',
                          style: TextStyle(
                            color: Colors.grey.shade400,
                            fontSize: 14,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              hasSignature ? 'Signature captured' : 'Signature required',
              style: TextStyle(
                fontSize: 12,
                color: hasSignature
                    ? IsdTheme.statusInsideGreen
                    : Colors.grey.shade600,
              ),
            ),
            TextButton.icon(
              onPressed: clear,
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('Clear'),
            ),
          ],
        ),
      ],
    );
  }
}

class _SignaturePainter extends CustomPainter {
  final List<List<Offset>> strokes;
  _SignaturePainter(this.strokes);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF111827)
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    for (final stroke in strokes) {
      for (int i = 0; i < stroke.length - 1; i++) {
        canvas.drawLine(stroke[i], stroke[i + 1], paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SignaturePainter oldDelegate) => true;
}

/// Deterministic scannable-style QR visual badge for Student IDs & Digital Gate Passes.
class SimpleQrCodeBox extends StatelessWidget {
  final String data;
  final double size;

  const SimpleQrCodeBox({super.key, required this.data, this.size = 92});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: IsdTheme.bottleGreen, width: 1.5),
      ),
      child: CustomPaint(
        painter: _QrMatrixPainter(data),
      ),
    );
  }
}

class _QrMatrixPainter extends CustomPainter {
  final String data;
  _QrMatrixPainter(this.data);

  @override
  void paint(Canvas canvas, Size size) {
    const int n = 15;
    final cell = size.width / n;
    final paint = Paint()..color = const Color(0xFF0A2E1A);

    void drawFinder(int r0, int c0) {
      for (int r = 0; r < 5; r++) {
        for (int c = 0; c < 5; c++) {
          final isBorder = r == 0 || r == 4 || c == 0 || c == 4;
          final isCenter = r == 2 && c == 2;
          if (isBorder || isCenter) {
            canvas.drawRect(
              Rect.fromLTWH((c0 + c) * cell, (r0 + r) * cell, cell, cell),
              paint,
            );
          }
        }
      }
    }

    drawFinder(0, 0);
    drawFinder(0, n - 5);
    drawFinder(n - 5, 0);

    int hash = 2166136261;
    for (final code in data.codeUnits) {
      hash ^= code;
      hash = (hash * 16777619) & 0x7fffffff;
    }

    for (int r = 0; r < n; r++) {
      for (int c = 0; c < n; c++) {
        final inFinder = (r < 6 && c < 6) ||
            (r < 6 && c >= n - 6) ||
            (r >= n - 6 && c < 6);
        if (inFinder) continue;
        final bit = ((hash >> ((r * 7 + c * 13) % 24)) ^ (r * c + data.length)) & 1;
        if (bit == 1) {
          canvas.drawRect(
            Rect.fromLTWH(c * cell, r * cell, cell, cell),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QrMatrixPainter oldDelegate) =>
      oldDelegate.data != data;
}

/// Digital Gate Pass Dialog shown right after Student Check-Out.
void showDigitalGatePassDialog(BuildContext context, GatePassTransaction tx) {
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      titlePadding: EdgeInsets.zero,
      title: Container(
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          color: IsdTheme.bottleGreen,
          borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
        ),
        child: Row(
          children: [
            const IsdLogoWidget(height: 44),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'DIGITAL GATE PASS',
                    style: TextStyle(
                      color: IsdTheme.goldenYellow,
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                    ),
                  ),
                  Text(
                    tx.passNo,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: SimpleQrCodeBox(data: tx.passNo, size: 108)),
            const SizedBox(height: 12),
            _PassRow('Student', '${tx.studentName} (${tx.hostelRollNo})'),
            _PassRow('Class', tx.classSection),
            _PassRow('Purpose', tx.purposeName),
            _PassRow(
              'Accompanying',
              tx.goingHomeAlone
                  ? 'GOING HOME ALONE (Independent)'
                  : '${tx.accompanyingPersonName} (${tx.accompanyingRelation})',
            ),
            _PassRow('Mobile', tx.accompanyingMobile),
            _PassRow('Checkout Time', IstClock.formatDateTime(tx.checkoutTimeIso)),
            if (tx.expectedReturnTime.isNotEmpty)
              _PassRow('Expected Return', tx.expectedReturnTime),
            _PassRow(
              '6 PM Reminder',
              tx.requiresReturnReminder ? 'ACTIVE (6:00 PM IST)' : 'OFF (Home)',
            ),
            if (tx.managementApproved)
              _PassRow('Approved By', tx.approvedBy),
            _PassRow('Issued By', tx.checkoutStaffName),
          ],
        ),
      ),
      actions: [
        ElevatedButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Done'),
        ),
      ],
    ),
  );
}

class _PassRow extends StatelessWidget {
  final String k;
  final String v;
  const _PassRow(this.k, this.v);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              '$k:',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: Color(0xFF4B5563),
              ),
            ),
          ),
          Expanded(
            child: Text(
              v,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: Color(0xFF111827),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
