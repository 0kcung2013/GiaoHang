import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

class CustomerWalletPinTheme extends StatelessWidget {
  const CustomerWalletPinTheme({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Theme(
    data: Theme.of(context).copyWith(
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.bgCard,
        surfaceTintColor: AppColors.bgCard,
        foregroundColor: SoftMinimalismColors.ink,
        titleTextStyle: AppTextStyles.headingMedium.copyWith(
          color: SoftMinimalismColors.ink,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: SoftMinimalismColors.accent,
          foregroundColor: SoftMinimalismColors.ink,
          minimumSize: const Size.fromHeight(52),
          textStyle: AppTextStyles.labelLarge,
          shape: const StadiumBorder(),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: SoftMinimalismColors.ink,
          minimumSize: const Size(48, 48),
          textStyle: AppTextStyles.labelMedium,
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: SoftMinimalismColors.accent,
      ),
    ),
    child: child,
  );
}
