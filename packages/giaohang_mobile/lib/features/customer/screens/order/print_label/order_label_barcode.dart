import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

/// Deterministic visual 1D barcode bar widths (alternating black/white units)
/// derived from the tracking code for both Flutter preview and A6 HTML print.
List<int> orderLabelBarcodeModules(String code) {
  final text = code.trim().isEmpty ? 'GIAOHANG' : code.trim().toUpperCase();
  final modules = <int>[2, 1, 1, 2, 1, 2]; // Start guard
  for (final unit in text.codeUnits) {
    final v = unit & 0x7F;
    modules.addAll([
      1 + (v % 3),
      1 + ((v >> 2) % 2),
      1 + ((v >> 3) % 3),
      1 + ((v >> 5) % 2),
    ]);
  }
  modules.addAll([2, 1, 2, 1, 1, 2]); // Stop guard
  return modules;
}

/// Pure-HTML/CSS vector-sharp 1D barcode (uses flex divs, no extra `<svg>` tag).
String orderLabelBarcodeHtml(String code) {
  final modules = orderLabelBarcodeModules(code);
  final buf = StringBuffer('<div class="barcode" aria-hidden="true">');
  for (var i = 0; i < modules.length; i++) {
    final isBar = i.isEven;
    buf.write(
      '<i style="flex:${modules[i]};background:${isBar ? '#000' : 'transparent'}"></i>',
    );
  }
  buf.write('</div>');
  return buf.toString();
}

class OrderLabelBarcode extends StatelessWidget {
  const OrderLabelBarcode({super.key, required this.code, this.height = 30});

  final String code;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: height,
      child: CustomPaint(
        painter: _BarcodePainter(orderLabelBarcodeModules(code)),
      ),
    );
  }
}

class _BarcodePainter extends CustomPainter {
  const _BarcodePainter(this.modules);

  final List<int> modules;

  @override
  void paint(Canvas canvas, Size size) {
    final totalUnits = modules.fold<int>(0, (sum, w) => sum + w);
    if (totalUnits <= 0 || size.width <= 0 || size.height <= 0) return;
    final unitWidth = size.width / totalUnits;
    final paint = Paint()..color = AppColors.textPrimary;
    var x = 0.0;
    for (var i = 0; i < modules.length; i++) {
      final w = modules[i] * unitWidth;
      if (i.isEven) {
        canvas.drawRect(Rect.fromLTWH(x, 0, w, size.height), paint);
      }
      x += w;
    }
  }

  @override
  bool shouldRepaint(covariant _BarcodePainter oldDelegate) =>
      oldDelegate.modules != modules;
}
