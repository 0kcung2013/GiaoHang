import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../core/theme/mobile_ui_style.dart';
import '../assistant_strings.dart';
import '../models/assistant_models.dart';
import 'assistant_brand_icon.dart';
import 'assistant_card_view.dart';

class AssistantMessageBubble extends StatefulWidget {
  const AssistantMessageBubble({
    super.key,
    required this.exchange,
    required this.onHandoff,
    this.handoffBusy = false,
    this.onRetry,
    this.onTrackOrder,
    this.onSuggestion,
  });

  final AssistantExchange exchange;
  final VoidCallback onHandoff;
  final bool handoffBusy;
  final VoidCallback? onRetry;
  final void Function(String trackingCode)? onTrackOrder;
  final void Function(AssistantSuggestion suggestion)? onSuggestion;

  @override
  State<AssistantMessageBubble> createState() => _AssistantMessageBubbleState();
}

class _AssistantMessageBubbleState extends State<AssistantMessageBubble> {
  bool _sourcesExpanded = false;

  @override
  Widget build(BuildContext context) {
    final style = MobileUiStyle.of(context);
    final exchange = widget.exchange;
    final reply = exchange.reply;
    final isLoading = reply == null && !exchange.failed;
    final emphasizeSupport = exchange.failed || (reply?.needsSupport ?? false);

    final dataCards =
        reply?.cards.where((c) => c.type != 'faq').toList() ?? const [];
    final sourceCards =
        reply?.cards.where((c) => c.type == 'faq').toList() ?? const [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // User message bubble — deep navy with crisp white text and chat tail.
        Align(
          alignment: Alignment.centerRight,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 320),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              color: style.primary,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
                bottomLeft: Radius.circular(20),
                bottomRight: Radius.circular(6),
              ),
              boxShadow: AppShadow.subtle,
            ),
            child: Text(
              exchange.question,
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textOnDark,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        // Assistant reply bubble — elevated card with branded AI emblem.
        Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: style.bgCard,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(6),
              topRight: Radius.circular(20),
              bottomLeft: Radius.circular(20),
              bottomRight: Radius.circular(20),
            ),
            border: Border.all(color: style.border),
            boxShadow: AppShadow.subtle,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const AssistantBrandIcon(size: 24),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      AssistantStrings.title,
                      style: AppTextStyles.labelMedium.copyWith(
                        color: style.primary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Semantics(
                liveRegion: true,
                child: SelectableText(
                  reply?.answer ??
                      (exchange.failed
                          ? AssistantStrings.unavailable
                          : AssistantStrings.thinking),
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: style.textPrimary,
                    height: 1.55,
                  ),
                ),
              ),
              if (isLoading) ...[
                const SizedBox(height: AppSpacing.md),
                ClipRRect(
                  borderRadius: AppRadius.full,
                  child: LinearProgressIndicator(
                    minHeight: 3,
                    color: style.accent,
                    backgroundColor: style.accentLight,
                  ),
                ),
              ],
              if (dataCards.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                for (final card in dataCards)
                  AssistantCardView(
                    card: card,
                    onTrackOrder: widget.onTrackOrder,
                  ),
              ],
              if (sourceCards.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                Align(
                  alignment: Alignment.centerLeft,
                  child: InkWell(
                    key: const Key('assistant-toggle-sources'),
                    onTap: () =>
                        setState(() => _sourcesExpanded = !_sourcesExpanded),
                    borderRadius: AppRadius.full,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.xs + 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.info.withValues(alpha: 0.08),
                        borderRadius: AppRadius.full,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _sourcesExpanded
                                ? Icons.expand_less_rounded
                                : Icons.article_outlined,
                            size: 15,
                            color: AppColors.info,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            _sourcesExpanded
                                ? 'Ẩn nguồn tham khảo'
                                : 'Xem nguồn tham khảo (${sourceCards.length})',
                            style: AppTextStyles.labelSmall.copyWith(
                              color: AppColors.info,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (_sourcesExpanded)
                  for (final card in sourceCards) AssistantCardView(card: card),
              ],
              if (widget.onSuggestion != null &&
                  (reply?.suggestions.isNotEmpty ?? false)) ...[
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  key: const Key('assistant-suggestions'),
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final s in reply!.suggestions)
                      ActionChip(
                        onPressed: () => widget.onSuggestion!(s),
                        backgroundColor: style.bgLight,
                        side: BorderSide(color: style.accent),
                        label: Text(
                          s.label,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: style.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
              if (!isLoading) ...[
                const SizedBox(height: AppSpacing.md),
                Divider(height: 1, color: style.border),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (widget.onRetry != null)
                      OutlinedButton.icon(
                        key: const ValueKey('assistant-retry'),
                        onPressed: widget.onRetry,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(48, 40),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                          ),
                          shape: const StadiumBorder(),
                        ),
                        icon: const Icon(Icons.refresh_rounded, size: 16),
                        label: const Text(AssistantStrings.retry),
                      ),
                    if (emphasizeSupport)
                      FilledButton.icon(
                        key: const ValueKey('assistant-handoff-primary'),
                        onPressed: widget.handoffBusy ? null : widget.onHandoff,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(48, 40),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.lg,
                          ),
                          backgroundColor: style.accent,
                          foregroundColor: style.textOnAccent,
                          shape: const StadiumBorder(),
                          textStyle: AppTextStyles.labelMedium,
                        ),
                        icon: const Icon(Icons.support_agent_rounded, size: 17),
                        label: const Text(AssistantStrings.handoffButton),
                      )
                    else
                      OutlinedButton.icon(
                        key: const ValueKey('assistant-handoff-secondary'),
                        onPressed: widget.handoffBusy ? null : widget.onHandoff,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(48, 40),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                          ),
                          foregroundColor: style.textSecondary,
                          side: BorderSide(color: style.border),
                          shape: const StadiumBorder(),
                        ),
                        icon: const Icon(Icons.support_agent_rounded, size: 16),
                        label: Text(
                          AssistantStrings.handoffButton,
                          style: AppTextStyles.labelSmall.copyWith(
                            color: style.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
