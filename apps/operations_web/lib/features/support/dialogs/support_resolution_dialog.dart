import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../constants/support_ticket_strings.dart';

class SupportResolutionDialog extends StatefulWidget {
  const SupportResolutionDialog({super.key});
  @override
  State<SupportResolutionDialog> createState() =>
      _SupportResolutionDialogState();
}

class _SupportResolutionDialogState extends State<SupportResolutionDialog> {
  final _controller = TextEditingController();
  String? _error;
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xl,
      ),
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.lg),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                SupportTicketStrings.finishCase,
                style: AppTextStyles.headingMedium.copyWith(
                  color: colors.onSurface,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                SupportTicketStrings.finishCaseHint,
                style: AppTextStyles.bodySmall.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              TextField(
                key: const Key('support-resolution-field'),
                controller: _controller,
                minLines: 3,
                maxLines: 6,
                maxLength: 4000,
                decoration: InputDecoration(
                  labelText: SupportTicketStrings.caseResolution,
                  hintText: SupportTicketStrings.finishCaseResolutionHint,
                  hintMaxLines: 2,
                  errorText: _error,
                  errorMaxLines: 2,
                  filled: true,
                  fillColor:
                      theme.inputDecorationTheme.fillColor ??
                      colors.surfaceContainerLowest,
                  border: const OutlineInputBorder(borderRadius: AppRadius.md),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: AppSpacing.sm,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Hủy'),
                  ),
                  FilledButton(
                    onPressed: () {
                      final value = _controller.text.trim();
                      if (value.length < 3) {
                        setState(
                          () => _error =
                              SupportTicketStrings.finishCaseResolutionRequired,
                        );
                        return;
                      }
                      Navigator.pop(context, value);
                    },
                    child: const Text('Xác nhận'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
