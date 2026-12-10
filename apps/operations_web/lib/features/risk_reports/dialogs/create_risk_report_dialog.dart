import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support/widgets/support_work_theme.dart';
import '../models/risk_report.dart';
import '../utils/risk_report_ui.dart';
import '../widgets/risk_scope_selector.dart';

class CreateRiskReportDialog extends StatefulWidget {
  const CreateRiskReportDialog({super.key});

  @override
  State<CreateRiskReportDialog> createState() => _CreateRiskReportDialogState();
}

class _CreateRiskReportDialogState extends State<CreateRiskReportDialog> {
  final _formKey = GlobalKey<FormState>();
  final _trackingCode = TextEditingController();
  final _component = TextEditingController();
  final _title = TextEditingController();
  final _description = TextEditingController();
  RiskCategory _category = RiskCategory.deliveryDelay;
  RiskScope _scope = RiskScope.order;

  @override
  void dispose() {
    _trackingCode.dispose();
    _component.dispose();
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(
      RiskReportDraft(
        trackingCode: _trackingCode.text,
        scope: _scope,
        component: _scope == RiskScope.system ? _component.text : null,
        category: _category,
        severity: RiskSeverity.medium,
        title: _title.text,
        description: _description.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = isSupportWorkSurface(context);
    final screen = MediaQuery.sizeOf(context);
    return Dialog(
      insetPadding: const EdgeInsets.all(AppSpacing.lg),
      backgroundColor: Colors.transparent,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 620,
          maxHeight: screen.height - AppSpacing.xl3,
        ),
        child: Material(
          color: isDark ? SupportWorkColors.panel : AppColors.bgCard,
          shape: RoundedRectangleBorder(
            borderRadius: isDark
                ? SupportWorkRadius.modalBorder
                : AppRadius.xl,
            side: isDark
                ? const BorderSide(color: SupportWorkColors.borderStrong)
                : BorderSide.none,
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _DialogHeader(onClose: () => Navigator.pop(context)),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.xl2),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _Label(text: 'Phạm vi sự cố'),
                        const SizedBox(height: AppSpacing.sm),
                        RiskScopeSelector(
                          value: _scope,
                          onChanged: (value) => setState(() {
                            _scope = value;
                            if (value == RiskScope.system) {
                              _category = RiskCategory.system;
                            }
                          }),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        _Label(
                          text: _scope == RiskScope.order
                              ? 'Mã vận đơn'
                              : 'Thành phần hệ thống',
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        TextFormField(
                          key: const Key('risk-tracking-code-field'),
                          controller: _scope == RiskScope.order
                              ? _trackingCode
                              : _component,
                          textCapitalization: TextCapitalization.characters,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: isDark ? SupportWorkColors.text : null,
                          ),
                          decoration: _decoration(
                            isDark: isDark,
                            hint: _scope == RiskScope.order
                                ? 'Ví dụ: GH-00001'
                                : 'Ví dụ: Đăng nhập, Theo dõi, OSRM',
                            icon: _scope == RiskScope.order
                                ? Icons.inventory_2_outlined
                                : Icons.dns_outlined,
                          ),
                          validator: (value) => (value?.trim().isEmpty ?? true)
                              ? _scope == RiskScope.order
                                    ? 'Vui lòng nhập mã vận đơn.'
                                    : 'Vui lòng nhập thành phần bị ảnh hưởng.'
                              : null,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        _SelectField<RiskCategory>(
                          label: 'Loại sự cố',
                          value: _category,
                          items: RiskCategory.values,
                          itemLabel: RiskReportUi.categoryLabel,
                          onChanged: (value) =>
                              setState(() => _category = value),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        _Label(text: 'Tiêu đề'),
                        const SizedBox(height: AppSpacing.sm),
                        TextFormField(
                          key: const Key('risk-title-field'),
                          controller: _title,
                          maxLength: 160,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: isDark ? SupportWorkColors.text : null,
                          ),
                          decoration: _decoration(
                            isDark: isDark,
                            hint: 'Mô tả ngắn vấn đề cần chú ý',
                            icon: Icons.title_rounded,
                          ),
                          validator: (value) => (value?.trim().length ?? 0) < 3
                              ? 'Tiêu đề cần ít nhất 3 ký tự.'
                              : null,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        _Label(text: 'Mô tả và bằng chứng'),
                        const SizedBox(height: AppSpacing.sm),
                        TextFormField(
                          key: const Key('risk-description-field'),
                          controller: _description,
                          maxLength: 4000,
                          minLines: 4,
                          maxLines: 7,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: isDark ? SupportWorkColors.text : null,
                          ),
                          decoration: _decoration(
                            isDark: isDark,
                            hint:
                                'Nêu dấu hiệu, thời điểm và dữ liệu liên quan',
                            icon: Icons.notes_rounded,
                            alignIconTop: true,
                          ),
                          validator: (value) => (value?.trim().length ?? 0) < 10
                              ? 'Mô tả cần ít nhất 10 ký tự.'
                              : null,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: isDark ? SupportWorkColors.bgPage : AppColors.bgLight,
                  border: Border(
                    top: BorderSide(
                      color: isDark
                          ? SupportWorkColors.border
                          : AppColors.border,
                    ),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      style: isDark
                          ? TextButton.styleFrom(
                              foregroundColor: SupportWorkColors.textSecondary,
                            )
                          : null,
                      child: const Text('Hủy'),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    FilledButton.icon(
                      key: const Key('submit-risk-report-button'),
                      onPressed: _submit,
                      style: FilledButton.styleFrom(
                        backgroundColor: isDark
                            ? SupportWorkColors.cyan
                            : AppColors.accent,
                        foregroundColor: isDark
                            ? SupportWorkColors.textOnCyan
                            : AppColors.textOnAccent,
                        minimumSize: Size(48, isDark ? 42 : 44),
                        shape: isDark
                            ? const RoundedRectangleBorder(
                                borderRadius: SupportWorkRadius.controlBorder,
                              )
                            : null,
                      ),
                      icon: const Icon(Icons.send_rounded, size: 18),
                      label: const Text('Gửi báo cáo'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _decoration({
    required bool isDark,
    required String hint,
    required IconData icon,
    bool alignIconTop = false,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: AppTextStyles.bodyMedium.copyWith(
        color: isDark ? SupportWorkColors.textMuted : AppColors.textMuted,
      ),
      prefixIcon: Padding(
        padding: EdgeInsets.only(top: alignIconTop ? AppSpacing.sm : 0),
        child: Icon(
          icon,
          color: isDark
              ? SupportWorkColors.textSecondary
              : AppColors.textSecondary,
          size: 20,
        ),
      ),
      prefixIconConstraints: const BoxConstraints(minWidth: 48),
      filled: true,
      fillColor: isDark ? SupportWorkColors.bgPage : AppColors.bgLight,
      border: const OutlineInputBorder(borderRadius: AppRadius.md),
      enabledBorder: OutlineInputBorder(
        borderRadius: AppRadius.md,
        borderSide: BorderSide(
          color: isDark ? SupportWorkColors.border : AppColors.border,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: AppRadius.md,
        borderSide: BorderSide(
          color: isDark ? SupportWorkColors.cyan : AppColors.accent,
          width: 1.5,
        ),
      ),
    );
  }
}

class _DialogHeader extends StatelessWidget {
  const _DialogHeader({required this.onClose});
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final isDark = isSupportWorkSurface(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: isDark ? SupportWorkColors.border : AppColors.border,
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isDark
                  ? SupportWorkColors.panelElevated
                  : AppColors.accentLight,
              borderRadius: AppRadius.md,
            ),
            child: Icon(
              Icons.gpp_maybe_outlined,
              color: isDark ? SupportWorkColors.warning : AppColors.accent,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Báo cáo rủi ro',
                  style: AppTextStyles.headingMedium.copyWith(
                    color: isDark ? SupportWorkColors.text : null,
                  ),
                ),
                Text(
                  'Theo dõi sự cố theo đơn hoặc toàn hệ thống',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: isDark
                        ? SupportWorkColors.textSecondary
                        : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Đóng',
            onPressed: onClose,
            color: isDark ? SupportWorkColors.textSecondary : null,
            icon: const Icon(Icons.close_rounded),
          ),
        ],
      ),
    );
  }
}

class _SelectField<T> extends StatelessWidget {
  const _SelectField({
    required this.label,
    required this.value,
    required this.items,
    required this.itemLabel,
    required this.onChanged,
  });

  final String label;
  final T value;
  final List<T> items;
  final String Function(T) itemLabel;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final isDark = isSupportWorkSurface(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Label(text: label),
        const SizedBox(height: AppSpacing.sm),
        DropdownButtonFormField<T>(
          initialValue: value,
          isExpanded: true,
          dropdownColor: isDark ? SupportWorkColors.panelElevated : null,
          style: AppTextStyles.bodyMedium.copyWith(
            color: isDark ? SupportWorkColors.text : AppColors.textPrimary,
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: isDark ? SupportWorkColors.bgPage : AppColors.bgLight,
            border: const OutlineInputBorder(borderRadius: AppRadius.md),
            enabledBorder: OutlineInputBorder(
              borderRadius: AppRadius.md,
              borderSide: BorderSide(
                color: isDark ? SupportWorkColors.border : AppColors.border,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: AppRadius.md,
              borderSide: BorderSide(
                color: isDark ? SupportWorkColors.cyan : AppColors.accent,
                width: 1.5,
              ),
            ),
          ),
          items: items
              .map(
                (item) => DropdownMenuItem<T>(
                  value: item,
                  child: Text(itemLabel(item)),
                ),
              )
              .toList(),
          onChanged: (value) {
            if (value != null) onChanged(value);
          },
        ),
      ],
    );
  }
}

class _Label extends StatelessWidget {
  const _Label({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final isDark = isSupportWorkSurface(context);
    return Text(
      text,
      style: AppTextStyles.labelMedium.copyWith(
        color: isDark ? SupportWorkColors.text : AppColors.textPrimary,
      ),
    );
  }
}
