import 'package:flutter/material.dart';
import '../../../core/theme/mobile_ui_style.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../core/models/order_model.dart';
import '../../../core/models/review_model.dart';
import '../../../core/providers/customer_providers.dart';
import '../../../core/services/review_service.dart';
import '../../../core/utils/customer_order_feedback_window.dart';
import '../review_strings.dart';
import 'review_choices.dart';
import 'review_header.dart';
import 'review_actions.dart';

class ReviewFormSheet extends ConsumerStatefulWidget {
  const ReviewFormSheet({
    super.key,
    required this.order,
    required this.direction,
    this.recipientName,
  });
  final OrderModel order;
  final String direction;
  final String? recipientName;

  @override
  ConsumerState<ReviewFormSheet> createState() => _ReviewFormSheetState();
}

class _ReviewFormSheetState extends ConsumerState<ReviewFormSheet> {
  final _comment = TextEditingController();
  final _tags = <String>{};
  int _rating = 0;
  bool _submitting = false;
  String? _error;
  bool get _toDriver => widget.direction == ReviewDirection.customerToDriver;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || _rating < 1) return;
    if (_toDriver &&
        !CustomerOrderFeedbackWindow.isOpen(widget.order.actualDeliveredAt)) {
      setState(() => _error = CustomerOrderFeedbackWindow.expiredMessage);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final service = ref.read(reviewServiceProvider);
      final receipt = await (_toDriver
          ? service.submitCustomerDriverReview(
              orderId: widget.order.id,
              rating: _rating,
              comment: _comment.text,
              tags: _tags.toList(),
            )
          : service.submitDriverCustomerReview(
              orderId: widget.order.id,
              rating: _rating,
              comment: _comment.text,
              tags: _tags.toList(),
            ));
      if (!mounted) return;
      if (_toDriver) {
        ref.invalidate(orderReviewProvider(widget.order.id));
        ref.invalidate(assignedDriverProvider(widget.order.id));
      } else {
        ref.invalidate(driverCustomerReviewProvider(widget.order.id));
      }
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop(true);
      if (receipt['already_reviewed'] == true) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text(ReviewStrings.alreadyRecorded),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = error is ReviewException
            ? error.message
            : ReviewService.submitError;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = MobileUiStyle.of(context);
    final media = MediaQuery.of(context);
    final inset = media.size.width < 360 ? AppSpacing.md : AppSpacing.xl;
    final gap = media.size.height < 640 ? AppSpacing.sm : AppSpacing.lg;
    return PopScope(
      canPop: !_submitting,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.bgWarm, style.bgCard],
            stops: const [0, .30],
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(inset, gap, inset, gap),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ReviewHeader(
                    title: _toDriver
                        ? ReviewStrings.driverTitle
                        : ReviewStrings.customerTitle,
                    recipientName: widget.recipientName,
                    trackingCode: widget.order.trackingCode,
                    rating: _rating,
                  ),
                  SizedBox(
                    height: media.size.height < 640
                        ? AppSpacing.xs
                        : AppSpacing.md,
                  ),
                  ReviewChoices(
                    rating: _rating,
                    tags: _tags,
                    enabled: !_submitting,
                    options: _toDriver
                        ? customerDriverReviewTags
                        : driverCustomerReviewTags,
                    onRating: (value) => setState(() {
                      _rating = value;
                      _error = null;
                    }),
                    onTag: (id, selected) => setState(() {
                      selected ? _tags.add(id) : _tags.remove(id);
                    }),
                  ),
                  SizedBox(height: gap),
                  _CommentField(controller: _comment, enabled: !_submitting),
                  if (_error != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        _error!,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: style.error,
                        ),
                      ),
                    ),
                  ],
                  SizedBox(height: gap),
                  ReviewActions(
                    submitting: _submitting,
                    onSubmit: _rating == 0 ? null : _submit,
                    onSkip: () => Navigator.of(context).pop(false),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CommentField extends StatelessWidget {
  const _CommentField({required this.controller, required this.enabled});
  final TextEditingController controller;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final style = MobileUiStyle.of(context);
    return TextField(
      controller: controller,
      enabled: enabled,
      minLines: 2,
      maxLines: 4,
      maxLength: ReviewService.maxCommentLength,
      style: AppTextStyles.bodyMedium.copyWith(color: style.primary),
      cursorColor: style.primary,
      decoration: InputDecoration(
        hintText: ReviewStrings.commentHint,
        hintMaxLines: 2,
        hintStyle: AppTextStyles.bodyMedium.copyWith(
          color: SoftMinimalismColors.muted,
        ),
        filled: true,
        fillColor: style.bgCard,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        enabledBorder: const OutlineInputBorder(
          borderRadius: AppRadius.lg,
          borderSide: BorderSide(color: SoftMinimalismColors.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.lg,
          borderSide: BorderSide(color: style.accent, width: 1.6),
        ),
        helperText: ReviewStrings.optional,
        helperMaxLines: 2,
        helperStyle: AppTextStyles.bodySmall.copyWith(
          color: SoftMinimalismColors.muted,
        ),
        counterStyle: AppTextStyles.bodySmall.copyWith(
          color: SoftMinimalismColors.muted,
        ),
      ),
    );
  }
}
