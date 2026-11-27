part of '../tracking_screen.dart';

class _TrackingHeader extends StatelessWidget {
  const _TrackingHeader();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        'Theo dõi đơn',
        style: AppTextStyles.headingLarge.copyWith(
          color: SoftMinimalismColors.ink,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _SearchCard extends StatelessWidget {
  const _SearchCard({
    required this.controller,
    required this.onSearch,
    required this.hasLookup,
  });

  final TextEditingController controller;
  final VoidCallback onSearch;
  final bool hasLookup;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(1);
        final inline = hasLookup && constraints.maxWidth / scale >= 285;
        final input = TextField(
          controller: controller,
          onSubmitted: (_) => onSearch(),
          textInputAction: TextInputAction.search,
          style: AppTextStyles.labelLarge.copyWith(
            color: SoftMinimalismColors.ink,
          ),
          decoration: InputDecoration(
            hintText: 'Nhập mã vận đơn',
            labelText: inline ? 'Mã vận đơn' : null,
            floatingLabelBehavior: FloatingLabelBehavior.never,
            prefixIcon: const Icon(Icons.search_rounded, size: 20),
            prefixIconColor: SoftMinimalismColors.muted,
            hintStyle: AppTextStyles.bodyMedium.copyWith(
              color: SoftMinimalismColors.muted,
            ),
            labelStyle: AppTextStyles.bodySmall.copyWith(
              color: SoftMinimalismColors.muted,
            ),
            filled: true,
            fillColor: inline
                ? SoftMinimalismColors.surface
                : SoftMinimalismColors.tint,
            border: const OutlineInputBorder(
              borderRadius: AppRadius.lg,
              borderSide: BorderSide.none,
            ),
            focusedBorder: const OutlineInputBorder(
              borderRadius: AppRadius.lg,
              borderSide: BorderSide(color: SoftMinimalismColors.accentInk),
            ),
          ),
        );
        final button = FilledButton(
          onPressed: onSearch,
          style: FilledButton.styleFrom(
            backgroundColor: SoftMinimalismColors.accent,
            foregroundColor: SoftMinimalismColors.ink,
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            shape: const StadiumBorder(),
            textStyle: AppTextStyles.labelLarge,
          ),
          child: const Text('Tra cứu'),
        );

        if (inline) {
          return _TrackingCard(
            padding: const EdgeInsets.all(AppSpacing.xs),
            borderRadius: AppRadius.full,
            child: Row(
              children: [
                Expanded(child: input),
                const SizedBox(width: AppSpacing.xs),
                button,
              ],
            ),
          );
        }

        return _TrackingCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Mã vận đơn',
                style: AppTextStyles.headingSmall.copyWith(
                  color: SoftMinimalismColors.ink,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Semantics(label: 'Mã vận đơn', child: input),
              const SizedBox(height: AppSpacing.md),
              button,
            ],
          ),
        );
      },
    );
  }
}
