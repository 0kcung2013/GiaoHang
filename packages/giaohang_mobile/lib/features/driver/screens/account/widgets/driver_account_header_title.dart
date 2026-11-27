import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../utils/driver_account_strings.dart';
import '../utils/driver_account_style.dart';

class DriverAccountHeaderTitle extends StatelessWidget {
  const DriverAccountHeaderTitle({
    super.key,
    this.title = DriverAccountStrings.title,
  });

  final String title;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (constraints.maxWidth >= 135 &&
            MediaQuery.textScalerOf(context).scale(14) < 18)
          Text(
            DriverAccountStrings.brand,
            maxLines: 1,
            style: AppTextStyles.labelSmall.copyWith(
              color: DriverAccountStyle.accentInk,
              fontSize: 10,
              letterSpacing: .5,
            ),
          ),
        Text(title, style: DriverAccountStyle.heading),
      ],
    ),
  );
}
