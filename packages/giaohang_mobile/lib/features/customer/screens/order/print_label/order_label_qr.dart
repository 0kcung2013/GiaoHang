import 'package:qr/qr.dart';

String orderLabelQrSvg(Uri link) {
  final image = QrImage(
    QrCode.fromData(
      data: link.toString(),
      errorCorrectLevel: QrErrorCorrectLevel.M,
    ),
  );
  const quietZone = 4;
  final size = image.moduleCount + quietZone * 2;
  final path = StringBuffer();
  for (var row = 0; row < image.moduleCount; row++) {
    for (var col = 0; col < image.moduleCount; col++) {
      if (image.isDark(row, col)) {
        path.write('M${col + quietZone} ${row + quietZone}h1v1h-1z');
      }
    }
  }
  return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 $size $size">'
      '<rect width="$size" height="$size" fill="white"/>'
      '<path fill="black" shape-rendering="crispEdges" d="$path"/></svg>';
}
