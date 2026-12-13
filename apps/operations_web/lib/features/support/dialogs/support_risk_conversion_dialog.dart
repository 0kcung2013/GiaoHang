import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import '../constants/support_risk_conversion_strings.dart';

class SupportRiskConversionDraft {
  const SupportRiskConversionDraft({
    required this.category,
    required this.severity,
    required this.title,
    required this.description,
    this.component,
  });

  final RiskCategory category;
  final RiskSeverity severity;
  final String title;
  final String description;
  final String? component;
}

Future<SupportRiskConversionDraft?> showSupportRiskConversionDialog(
  BuildContext context, {
  required String initialTitle,
  required String initialDescription,
  required bool needsComponent,
}) {
  return showDialog<SupportRiskConversionDraft>(
    context: context,
    builder: (_) => _SupportRiskConversionDialog(
      initialTitle: initialTitle,
      initialDescription: initialDescription,
      needsComponent: needsComponent,
    ),
  );
}

class _SupportRiskConversionDialog extends StatefulWidget {
  const _SupportRiskConversionDialog({
    required this.initialTitle,
    required this.initialDescription,
    required this.needsComponent,
  });

  final String initialTitle;
  final String initialDescription;
  final bool needsComponent;

  @override
  State<_SupportRiskConversionDialog> createState() =>
      _SupportRiskConversionDialogState();
}

class _SupportRiskConversionDialogState
    extends State<_SupportRiskConversionDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _description;
  final _component = TextEditingController();
  RiskCategory _category = RiskCategory.other;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.initialTitle);
    _description = TextEditingController(text: widget.initialDescription);
    _category = _inferInitialCategory(widget.initialTitle);
  }

  static RiskCategory _inferInitialCategory(String title) {
    final t = title.toLowerCase();
    if (t.contains('chậm') || t.contains('trễ')) {
      return RiskCategory.deliveryDelay;
    }
    if (t.contains('địa chỉ')) return RiskCategory.suspiciousAddress;
    if (t.contains('hỏng') || t.contains('thất lạc') || t.contains('mất hàng')) {
      return RiskCategory.cargoIssue;
    }
    if (t.contains('cod') || t.contains('thanh toán') || t.contains('phí')) {
      return RiskCategory.payment;
    }
    if (t.contains('liên lạc') ||
        t.contains('từ chối') ||
        t.contains('đóng cửa') ||
        t.contains('không lấy được')) {
      return RiskCategory.contactIssue;
    }
    return RiskCategory.other;
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _component.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.pop(
      context,
      SupportRiskConversionDraft(
        category: _category,
        severity: RiskSeverity.medium,
        title: _title.text.trim(),
        description: _description.text.trim(),
        component: widget.needsComponent ? _component.text.trim() : null,
      ),
    );
  }

  Color _fieldFill(ThemeData theme) =>
      theme.inputDecorationTheme.fillColor ??
      theme.colorScheme.surfaceContainerLowest;

  InputDecoration _decoration(
    ThemeData theme,
    String label, {
    String? hint,
    String? helper,
  }) => InputDecoration(
    labelText: label,
    hintText: hint,
    helperText: helper,
    floatingLabelBehavior: FloatingLabelBehavior.always,
    labelStyle: AppTextStyles.bodyMedium.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    ),
    hintStyle: AppTextStyles.bodySmall.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    ),
    helperStyle: AppTextStyles.bodySmall.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    ),
    helperMaxLines: 2,
    errorMaxLines: 3,
    filled: true,
    fillColor: _fieldFill(theme),
    contentPadding: const EdgeInsets.all(AppSpacing.md),
    border: const OutlineInputBorder(borderRadius: AppRadius.md),
  );

  Widget _classification(ThemeData theme) =>
      DropdownButtonFormField<RiskCategory>(
        initialValue: _category,
        isExpanded: true,
        menuMaxHeight: 280,
        borderRadius: AppRadius.md,
        style: AppTextStyles.bodyMedium.copyWith(
          color: theme.colorScheme.onSurface,
        ),
        dropdownColor:
            theme.dialogTheme.backgroundColor ??
            theme.colorScheme.surfaceContainer,
        focusColor: _fieldFill(theme),
        decoration: _decoration(theme, SupportRiskConversionStrings.category),
        items: SupportRiskConversionStrings.categories.entries
            .map(
              (entry) =>
                  DropdownMenuItem(value: entry.key, child: Text(entry.value)),
            )
            .toList(),
        onChanged: (value) =>
            setState(() => _category = value ?? RiskCategory.other),
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final fieldStyle = AppTextStyles.bodyMedium.copyWith(
      color: colors.onSurface,
    );
    return Dialog(
      insetPadding: const EdgeInsets.all(AppSpacing.lg),
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.xl),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: 560,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Text(
                SupportRiskConversionStrings.heading,
                style: AppTextStyles.headingLarge.copyWith(
                  color: colors.onSurface,
                ),
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.xs,
                  AppSpacing.xl,
                  AppSpacing.xl,
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        key: const Key('support-risk-title'),
                        controller: _title,
                        style: fieldStyle,
                        textInputAction: TextInputAction.next,
                        decoration: _decoration(
                          theme,
                          SupportRiskConversionStrings.title,
                          hint: SupportRiskConversionStrings.titleHint,
                        ),
                        validator: (value) => (value?.trim().length ?? 0) < 3
                            ? SupportRiskConversionStrings.titleError
                            : null,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      TextFormField(
                        key: const Key('support-risk-description'),
                        controller: _description,
                        style: fieldStyle,
                        minLines: 3,
                        maxLines: 6,
                        keyboardType: TextInputType.multiline,
                        decoration: _decoration(
                          theme,
                          SupportRiskConversionStrings.description,
                          hint: SupportRiskConversionStrings.descriptionHint,
                          helper: SupportRiskConversionStrings.descriptionHelp,
                        ),
                        validator: (value) => (value?.trim().length ?? 0) < 10
                            ? SupportRiskConversionStrings.descriptionError
                            : null,
                      ),
                      if (widget.needsComponent) ...[
                        const SizedBox(height: AppSpacing.lg),
                        TextFormField(
                          key: const Key('support-risk-component'),
                          controller: _component,
                          style: fieldStyle,
                          textInputAction: TextInputAction.next,
                          decoration: _decoration(
                            theme,
                            SupportRiskConversionStrings.component,
                            hint: SupportRiskConversionStrings.componentHint,
                          ),
                          validator: (value) => (value?.trim().length ?? 0) < 2
                              ? SupportRiskConversionStrings.componentError
                              : null,
                        ),
                      ],
                      const SizedBox(height: AppSpacing.lg),
                      _classification(theme),
                    ],
                  ),
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: OverflowBar(
                alignment: MainAxisAlignment.end,
                spacing: AppSpacing.sm,
                overflowSpacing: AppSpacing.sm,
                children: [
                  TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(64, 52),
                      textStyle: AppTextStyles.labelMedium,
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: const Text(SupportRiskConversionStrings.cancel),
                  ),
                  FilledButton(
                    key: const Key('confirm-support-risk-conversion'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 52),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xl,
                      ),
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadius.md,
                      ),
                      textStyle: AppTextStyles.labelLarge,
                    ),
                    onPressed: _submit,
                    child: const Text(SupportRiskConversionStrings.create),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
