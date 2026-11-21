import 'package:giaohang_domain/giaohang_domain.dart';

String formatOrderDateTime(DateTime value) {
  String twoDigits(int number) => number.toString().padLeft(2, '0');
  final vietnam = VietnamTime.toWallClock(value);
  final hour = twoDigits(vietnam.hour);
  final minute = twoDigits(vietnam.minute);
  final day = twoDigits(vietnam.day);
  final month = twoDigits(vietnam.month);
  return '$hour:$minute · $day/$month/${vietnam.year}';
}
