import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../support/widgets/support_work_theme.dart';
import '../constants/journey_strings.dart';

class JourneyEmptyState extends StatelessWidget {
  const JourneyEmptyState({
    required this.title,
    this.subtitle,
    this.onRetry,
    this.isError = false,
    super.key,
  });
  final String title;
  final String? subtitle;
  final VoidCallback? onRetry;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final errorStyle = isError || onRetry != null;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 360),
          padding: const EdgeInsets.all(18),
          decoration: errorStyle
              ? BoxDecoration(
                  color: SupportWorkColors.errorSoft,
                  borderRadius: SupportWorkRadius.controlBorder,
                  border: Border.all(color: SupportWorkColors.errorBorder),
                )
              : null,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (errorStyle)
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: SupportWorkColors.errorSoft,
                    borderRadius: SupportWorkRadius.controlBorder,
                    border: Border.all(color: SupportWorkColors.errorBorder),
                  ),
                  child: const Icon(
                    CupertinoIcons.exclamationmark_triangle,
                    size: 20,
                    color: SupportWorkColors.error,
                  ),
                )
              else
                const SupportWorkIconBadge(
                  icon: CupertinoIcons.location_north,
                  size: 46,
                  iconSize: 20,
                ),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: SupportWorkText.sans(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: errorStyle
                      ? SupportWorkColors.error
                      : SupportWorkColors.text,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 6),
                Text(
                  subtitle!,
                  textAlign: TextAlign.center,
                  style: SupportWorkText.sans(
                    fontSize: 12.5,
                    color: SupportWorkColors.textSecondary,
                    height: 1.45,
                  ),
                ),
              ],
              if (onRetry != null) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: onRetry,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: SupportWorkColors.error,
                    side: const BorderSide(
                      color: SupportWorkColors.errorBorder,
                    ),
                    shape: const RoundedRectangleBorder(
                      borderRadius: SupportWorkRadius.controlBorder,
                    ),
                  ),
                  icon: const Icon(
                    CupertinoIcons.arrow_2_circlepath,
                    size: 14,
                    color: SupportWorkColors.error,
                  ),
                  label: const Text(JourneyStrings.retry),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
