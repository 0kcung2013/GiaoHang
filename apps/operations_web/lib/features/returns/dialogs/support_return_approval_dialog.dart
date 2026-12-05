import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/return_approval_strings.dart';
import '../services/return_route_quote_service.dart';
import '../widgets/support_return_approval_content.dart';

Future<ReturnApprovalDraft?> showSupportReturnApprovalDialog({
  required BuildContext context,
  required RiskReport report,
  required ReturnRouteQuoteService quoteService,
}) {
  return showDialog<ReturnApprovalDraft>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _SupportReturnApprovalDialog(
      report: report,
      quoteService: quoteService,
    ),
  );
}

class _SupportReturnApprovalDialog extends StatefulWidget {
  const _SupportReturnApprovalDialog({
    required this.report,
    required this.quoteService,
  });
  final RiskReport report;
  final ReturnRouteQuoteService quoteService;

  @override
  State<_SupportReturnApprovalDialog> createState() =>
      _SupportReturnApprovalDialogState();
}

class _SupportReturnApprovalDialogState
    extends State<_SupportReturnApprovalDialog> {
  final _instructionController = TextEditingController();
  final _scrollController = ScrollController();
  final _contentKey = GlobalKey();
  ReturnRouteQuote? _quote;
  bool _quoting = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _calculateQuote();
    });
  }

  @override
  void dispose() {
    _instructionController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _calculateQuote() async {
    final order = widget.report.order;
    final lat = order.pickupLat;
    final lng = order.pickupLng;
    if (lat == null || lng == null || order.pickupAddress.trim().isEmpty) {
      setState(() {
        _quote = null;
        _quoting = false;
        _error = ReturnApprovalStrings.missingPickup;
      });
      return;
    }
    setState(() {
      _quote = null;
      _quoting = true;
      _error = null;
    });
    try {
      final quote = await widget.quoteService.quote(
        riskReportId: widget.report.id,
        order: order,
        destinationLat: lat,
        destinationLng: lng,
      );
      if (mounted) setState(() => _quote = quote);
    } catch (_) {
      if (mounted) setState(() => _error = ReturnApprovalStrings.routeError);
    } finally {
      if (mounted) setState(() => _quoting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dialogBg = isDark ? const Color(0xFF061329) : AppColors.bgCard;
    final headerBg = isDark ? ReviewHudColors.surfaceStrong : AppColors.bgCard;
    final dividerColor = isDark
        ? ReviewHudColors.borderSubtle
        : AppColors.border;

    return Dialog(
      backgroundColor: dialogBg,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.xl,
        side: BorderSide(
          color: isDark ? ReviewHudColors.borderStrong : AppColors.border,
          width: isDark ? 1.2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      insetPadding: const EdgeInsets.all(AppSpacing.lg),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600, maxHeight: 720),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final scrollWholeDialog = constraints.maxHeight < 260;
            final content = Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ColoredBox(
                  color: headerBg,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.md,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: isDark
                                ? ReviewHudColors.cyan.withValues(alpha: 0.14)
                                : AppColors.accentLight,
                            borderRadius: AppRadius.md,
                            border: isDark
                                ? Border.all(color: ReviewHudColors.border)
                                : null,
                          ),
                          child: Icon(
                            Icons.keyboard_return_rounded,
                            size: 20,
                            color: isDark
                                ? ReviewHudColors.cyan
                                : AppColors.accent,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ReturnApprovalStrings.title,
                                style: AppTextStyles.headingMedium.copyWith(
                                  color: isDark
                                      ? ReviewHudColors.text
                                      : AppColors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? ReviewHudColors.cyan.withValues(
                                          alpha: 0.14,
                                        )
                                      : AppColors.bgLight,
                                  borderRadius: AppRadius.sm,
                                  border: Border.all(
                                    color: isDark
                                        ? ReviewHudColors.border
                                        : AppColors.border,
                                  ),
                                ),
                                child: Text(
                                  widget.report.order.trackingCode,
                                  style: AppTextStyles.mono.copyWith(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: isDark
                                        ? ReviewHudColors.cyan
                                        : AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          tooltip: ReturnApprovalStrings.close,
                          icon: Icon(
                            Icons.close_rounded,
                            color: isDark
                                ? ReviewHudColors.textSecondary
                                : AppColors.textSecondary,
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Divider(height: 1, color: dividerColor),
                if (scrollWholeDialog)
                  _buildContent()
                else
                  Flexible(child: _buildContent()),
                Divider(height: 1, color: dividerColor),
                ColoredBox(
                  color: headerBg,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Row(
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          style: TextButton.styleFrom(
                            minimumSize: const Size(76, 48),
                            foregroundColor: isDark
                                ? ReviewHudColors.textSecondary
                                : AppColors.textSecondary,
                            side: isDark
                                ? const BorderSide(
                                    color: ReviewHudColors.border,
                                  )
                                : null,
                            textStyle: AppTextStyles.labelMedium,
                            shape: const RoundedRectangleBorder(
                              borderRadius: AppRadius.md,
                            ),
                          ),
                          child: const Text(ReturnApprovalStrings.cancel),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: FilledButton.icon(
                            key: const Key('approve-order-return'),
                            onPressed:
                                _quote == null || _quoting || _error != null
                                ? null
                                : _submit,
                            icon: const Icon(Icons.check_rounded, size: 20),
                            label: const Text(
                              ReturnApprovalStrings.approve,
                              textAlign: TextAlign.center,
                            ),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(48, 48),
                              backgroundColor: isDark
                                  ? ReviewHudColors.cyan
                                  : AppColors.accent,
                              foregroundColor: isDark
                                  ? const Color(0xFF03101E)
                                  : AppColors.textOnAccent,
                              disabledBackgroundColor: isDark
                                  ? ReviewHudColors.surfaceSubtle
                                  : null,
                              disabledForegroundColor: isDark
                                  ? ReviewHudColors.textMuted
                                  : null,
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.lg,
                                vertical: AppSpacing.md,
                              ),
                              textStyle: AppTextStyles.labelLarge.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                              shape: const RoundedRectangleBorder(
                                borderRadius: AppRadius.md,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
            return scrollWholeDialog
                ? SingleChildScrollView(child: content)
                : content;
          },
        ),
      ),
    );
  }

  Widget _buildContent() => Scrollbar(
    key: _contentKey,
    controller: _scrollController,
    thumbVisibility: true,
    child: SingleChildScrollView(
      controller: _scrollController,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: SupportReturnApprovalContent(
        order: widget.report.order,
        quote: _quote,
        quoting: _quoting,
        error: _error,
        instructionController: _instructionController,
        onRecalculate: _calculateQuote,
      ),
    ),
  );

  void _submit() {
    if (_quote == null || _quoting || _error != null) return;
    final quote = _quote!;
    final order = widget.report.order;
    final returnFee = order.returnFee;
    Navigator.pop(
      context,
      ReturnApprovalDraft(
        reportId: widget.report.id,
        reasonCode: ReturnApprovalStrings.defaultReasonCode,
        destinationType: ReturnDestinationType.sender,
        destinationAddress: order.pickupAddress.trim(),
        destinationLat: order.pickupLat!,
        destinationLng: order.pickupLng!,
        routeOriginLat: quote.originLat,
        routeOriginLng: quote.originLng,
        routeDistanceMeters: quote.distanceMeters,
        routeDurationSeconds: quote.durationSeconds,
        quoteSource: quote.source,
        feePayer: ReturnFeePayer.platform,
        customerReturnCharge: 0,
        driverReturnEarning: returnFee,
        instruction: _instructionController.text.trim().isEmpty
            ? null
            : _instructionController.text.trim(),
      ),
    );
  }
}
