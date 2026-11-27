part of '../tracking_screen.dart';

class _TrackingCard extends StatelessWidget {
  const _TrackingCard({
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.borderRadius = SoftMinimalismRadius.card,
  });

  final Widget child;
  final EdgeInsets padding;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: SoftMinimalismColors.surface,
        borderRadius: borderRadius,
        border: Border.all(color: SoftMinimalismColors.outline),
      ),
      child: child,
    );
  }
}

class _TrackingExpandableCard extends StatefulWidget {
  const _TrackingExpandableCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.child,
    this.iconColor = SoftMinimalismColors.ink,
    this.initiallyExpanded = false,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Widget child;
  final Color iconColor;
  final bool initiallyExpanded;

  @override
  State<_TrackingExpandableCard> createState() =>
      _TrackingExpandableCardState();
}

class _TrackingExpandableCardState extends State<_TrackingExpandableCard> {
  late bool _expanded = widget.initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final content = _expanded
        ? Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: widget.child,
          )
        : const SizedBox(width: double.infinity);
    return _TrackingCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Semantics(
            button: true,
            expanded: _expanded,
            child: Material(
              color: Colors.transparent,
              borderRadius: SoftMinimalismRadius.card,
              child: InkWell(
                onTap: () => setState(() => _expanded = !_expanded),
                borderRadius: SoftMinimalismRadius.card,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 72),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: SoftMinimalismColors.tint,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            widget.icon,
                            color: widget.iconColor,
                            size: 21,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.title,
                                style: AppTextStyles.headingSmall.copyWith(
                                  color: SoftMinimalismColors.ink,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                widget.subtitle,
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: SoftMinimalismColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Icon(
                          _expanded
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          color: SoftMinimalismColors.muted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (reduceMotion)
            content
          else
            AnimatedSize(
              duration: AppDuration.normal,
              curve: AppCurve.standard,
              alignment: Alignment.topCenter,
              child: content,
            ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.isLast = false,
  });

  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: AppTextStyles.bodySmall.copyWith(
                color: SoftMinimalismColors.muted,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? 'Chưa cập nhật' : value,
              style: AppTextStyles.bodySmall.copyWith(
                color: SoftMinimalismColors.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrackingMessageCard extends StatelessWidget {
  const _TrackingMessageCard({
    required this.icon,
    required this.title,
    required this.message,
    this.color = SoftMinimalismColors.ink,
    this.showLoader = false,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final Color color;
  final bool showLoader;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return _TrackingCard(
      padding: const EdgeInsets.all(AppSpacing.xl2),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: color == AppColors.error
                  ? color.withValues(alpha: 0.1)
                  : SoftMinimalismColors.tint,
              shape: BoxShape.circle,
            ),
            child: showLoader
                ? Padding(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: color,
                    ),
                  )
                : Icon(icon, size: 29, color: color),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTextStyles.headingSmall.copyWith(
              color: SoftMinimalismColors.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall.copyWith(
              color: SoftMinimalismColors.muted,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: AppSpacing.lg),
            _StateActionButton(label: actionLabel!, onTap: onAction!),
          ],
        ],
      ),
    );
  }
}

class _InlineLoading extends StatelessWidget {
  const _InlineLoading({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: SoftMinimalismColors.accentInk,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Flexible(
          child: Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              color: SoftMinimalismColors.muted,
            ),
          ),
        ),
      ],
    );
  }
}

class _StateActionButton extends StatelessWidget {
  const _StateActionButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onTap,
      style: FilledButton.styleFrom(
        backgroundColor: SoftMinimalismColors.accent,
        foregroundColor: SoftMinimalismColors.ink,
        minimumSize: const Size(48, 48),
        shape: const StadiumBorder(),
      ),
      child: Text(label),
    );
  }
}
