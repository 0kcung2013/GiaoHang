import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../core/theme/mobile_ui_style.dart';
import '../data/support_rag_client.dart';
import '../help_center_strings.dart';

class SupportRagExchange extends StatelessWidget {
  const SupportRagExchange({
    super.key,
    required this.question,
    required this.reply,
    required this.failed,
    required this.onSupport,
    this.onRetry,
  });

  final String question;
  final SupportRagReply? reply;
  final bool failed;
  final VoidCallback onSupport;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final style = MobileUiStyle.of(context);
    final answer = reply;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: style.bgWarm,
              borderRadius: style.radius.lg,
            ),
            child: Text(
              question,
              style: AppTextStyles.bodyMedium.copyWith(color: style.primary),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: style.bgCard,
            borderRadius: style.radius.lg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                HelpCenterStrings.assistant,
                style: AppTextStyles.labelLarge.copyWith(color: style.primary),
              ),
              const SizedBox(height: AppSpacing.sm),
              Semantics(
                liveRegion: true,
                child: SelectableText(
                  answer?.answer ??
                      (failed
                          ? HelpCenterStrings.assistantUnavailable
                          : HelpCenterStrings.assistantLoading),
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: style.textPrimary,
                  ),
                ),
              ),
              if (answer == null && !failed) ...[
                const SizedBox(height: AppSpacing.md),
                const LinearProgressIndicator(minHeight: 2),
              ],
              if (answer != null && answer.sources.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  HelpCenterStrings.assistantSources,
                  style: AppTextStyles.labelMedium.copyWith(
                    color: style.textSecondary,
                  ),
                ),
                for (final source in answer.sources)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => _showSource(context, source),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                      icon: const Icon(Icons.article_outlined, size: 18),
                      label: Text(source.title),
                    ),
                  ),
              ],
              if (failed || (answer?.needsSupport ?? false))
                Wrap(
                  spacing: AppSpacing.sm,
                  children: [
                    if (onRetry != null)
                      TextButton(
                        onPressed: onRetry,
                        child: const Text(HelpCenterStrings.retry),
                      ),
                    TextButton.icon(
                      onPressed: onSupport,
                      icon: const Icon(Icons.support_agent_rounded),
                      label: const Text(HelpCenterStrings.chat),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _showSource(BuildContext context, SupportRagSource source) =>
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(source.title),
          content: SingleChildScrollView(child: SelectableText(source.excerpt)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(HelpCenterStrings.close),
            ),
          ],
        ),
      );
}
