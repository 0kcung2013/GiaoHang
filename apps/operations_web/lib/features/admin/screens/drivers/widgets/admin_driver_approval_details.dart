import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../../support_reviews/twin/review_hud_theme.dart';
import '../../../constants/admin_strings.dart';
import '../../../widgets/admin_isometric_reveal.dart';
import '../models/admin_driver_approval_section.dart';

class AdminDriverApprovalDetails extends StatelessWidget {
  const AdminDriverApprovalDetails({
    super.key,
    required this.section,
    required this.search,
    required this.onSearchChanged,
    required this.child,
  });

  final AdminDriverApprovalSection section;
  final TextEditingController search;
  final ValueChanged<String> onSearchChanged;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFF081428),
        border: Border.all(color: const Color(0xFF273F5F)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final title = Semantics(
                    header: true,
                    liveRegion: true,
                    child: Text(
                      section.detailsTitle,
                      style: AppTextStyles.headingSmall.copyWith(
                        color: ReviewHudColors.text,
                      ),
                    ),
                  );
                  if (section.driverStatus == null) return title;
                  final searchField = TextField(
                    controller: search,
                    onChanged: onSearchChanged,
                    decoration: const InputDecoration(
                      labelText: AdminStrings.driverSearch,
                      prefixIcon: Icon(Icons.search_rounded, size: 19),
                      isDense: true,
                    ),
                  );
                  if (constraints.maxWidth < 550 ||
                      MediaQuery.textScalerOf(context).scale(1) > 1.3) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        title,
                        const SizedBox(height: 10),
                        searchField,
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: title),
                      const SizedBox(width: AppSpacing.md),
                      SizedBox(width: 284, child: searchField),
                    ],
                  );
                },
              ),
            ),
            const Divider(height: 1, color: Color(0xFF273F5F)),
            Expanded(
              child: AdminIsometricReveal(selection: section, child: child),
            ),
          ],
        ),
      ),
    );
  }
}
