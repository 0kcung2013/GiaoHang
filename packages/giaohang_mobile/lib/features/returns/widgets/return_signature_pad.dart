import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:giaohang_design/giaohang_design.dart';
import '../utils/return_confirmation_strings.dart';

/// Normalized points keep the signature stable when the layout changes size.
class ReturnSignature {
  const ReturnSignature(this.strokes);
  final List<List<Offset>> strokes;

  bool get isValid {
    var length = 0.0;
    for (final stroke in strokes) {
      for (var i = 1; i < stroke.length; i++) {
        length += (stroke[i] - stroke[i - 1]).distance;
      }
    }
    return length >= .15;
  }

  Future<Uint8List> toPng() async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    const size = Size(900, 300);
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    _SignaturePainter(strokes).paint(canvas, size);
    final picture = recorder.endRecording();
    final image = await picture.toImage(900, 300);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw StateError('SIGNATURE_EXPORT_FAILED');
      return data.buffer.asUint8List();
    } finally {
      image.dispose();
      picture.dispose();
    }
  }
}

class ReturnSignaturePad extends StatefulWidget {
  const ReturnSignaturePad({required this.onChanged, super.key});
  final ValueChanged<ReturnSignature?> onChanged;
  @override
  State<ReturnSignaturePad> createState() => _ReturnSignaturePadState();
}

class _ReturnSignaturePadState extends State<ReturnSignaturePad> {
  final _strokes = <List<Offset>>[];

  void _publish() => widget.onChanged(
    ReturnSignature([for (final stroke in _strokes) List.unmodifiable(stroke)]),
  );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          const Expanded(child: Text(ReturnConfirmationStrings.signature)),
          TextButton(
            onPressed: () {
              setState(_strokes.clear);
              widget.onChanged(null);
            },
            child: const Text(ReturnConfirmationStrings.signAgain),
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.sm),
      Semantics(
        label: ReturnConfirmationStrings.signatureRegion,
        child: AspectRatio(
          aspectRatio: 3,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: AppColors.border),
              borderRadius: AppRadius.md,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                Offset point(Offset local) => Offset(
                  (local.dx / constraints.maxWidth).clamp(0, 1),
                  (local.dy / constraints.maxHeight).clamp(0, 1),
                );
                return GestureDetector(
                  key: const Key('return-signature-pad'),
                  behavior: HitTestBehavior.opaque,
                  dragStartBehavior: DragStartBehavior.down,
                  onPanStart: (event) {
                    FocusScope.of(context).unfocus();
                    setState(() => _strokes.add([point(event.localPosition)]));
                  },
                  onPanUpdate: (event) => setState(
                    () => _strokes.last.add(point(event.localPosition)),
                  ),
                  onPanEnd: (_) => _publish(),
                  onPanCancel: _publish,
                  child: CustomPaint(painter: _SignaturePainter(_strokes)),
                );
              },
            ),
          ),
        ),
      ),
    ],
  );
}

class _SignaturePainter extends CustomPainter {
  _SignaturePainter(this.strokes);
  final List<List<Offset>> strokes;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF14263D)
      ..strokeWidth = size.width / 150
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    for (final stroke in strokes) {
      if (stroke.length < 2) continue;
      final path = Path()
        ..moveTo(stroke.first.dx * size.width, stroke.first.dy * size.height);
      for (final point in stroke.skip(1)) {
        path.lineTo(point.dx * size.width, point.dy * size.height);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SignaturePainter oldDelegate) => true;
}
