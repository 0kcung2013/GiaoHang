import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../business_format.dart';
import '../widgets/business_charts.dart';

Future<DateTimeRange?> showBusinessDateRangeDialog(
  BuildContext context, {
  required DateTimeRange range,
  required DateTime firstDate,
  required DateTime lastDate,
  required DateTime currentDate,
}) => showDialog<DateTimeRange>(
  context: context,
  barrierLabel: 'Đóng lịch',
  builder: (context) => LayoutBuilder(
    builder: (context, bounds) {
      final media = MediaQuery.of(context);
      final size = Size(
        (bounds.maxWidth - 24).clamp(0, 540).toDouble(),
        (bounds.maxHeight - 32).clamp(0, 630).toDouble(),
      );
      final theme = Theme.of(context);
      final shape = RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: BusinessVisual.line),
      );
      return Localizations.override(
        context: context,
        locale: const Locale('vi'),
        delegates: GlobalMaterialLocalizations.delegates,
        child: MediaQuery(
          data: media.copyWith(size: size),
          child: Theme(
            data: theme.copyWith(
              colorScheme: theme.colorScheme.copyWith(
                primary: BusinessVisual.accent,
              ),
              datePickerTheme: theme.datePickerTheme.copyWith(
                shape: shape,
                rangePickerShape: shape,
                backgroundColor: Colors.white,
                rangePickerBackgroundColor: Colors.white,
                rangePickerHeaderBackgroundColor: BusinessVisual.tint,
                rangePickerHeaderForegroundColor: BusinessVisual.ink,
                rangePickerHeaderHeadlineStyle: theme.textTheme.titleLarge
                    ?.copyWith(fontSize: size.width < 400 ? 16 : 22),
                rangeSelectionBackgroundColor: BusinessVisual.tintActive,
                rangePickerElevation: 8,
                dividerColor: BusinessVisual.line,
              ),
            ),
            child: DateRangePickerDialog(
              key: const ValueKey('business-date-range-dialog'),
              firstDate: firstDate,
              lastDate: lastDate,
              currentDate: currentDate,
              initialDateRange: range,
              calendarDelegate: const _BusinessGregorianCalendar(),
              helpText: 'Chọn khoảng thời gian',
              saveText: 'Áp dụng',
              confirmText: 'Áp dụng',
              cancelText: 'Hủy',
              fieldStartLabelText: 'Từ ngày',
              fieldEndLabelText: 'Đến ngày',
            ),
          ),
        ),
      );
    },
  ),
);

class _BusinessGregorianCalendar extends GregorianCalendarDelegate {
  const _BusinessGregorianCalendar();

  @override
  String formatShortMonthDay(
    DateTime date,
    MaterialLocalizations localizations,
  ) => businessDay(date).substring(0, 5);

  @override
  String formatShortDate(DateTime date, MaterialLocalizations localizations) =>
      businessDay(date);
}
