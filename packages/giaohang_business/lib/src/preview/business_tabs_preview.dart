// Standalone review target, with the campus and four new department dashboards.
// flutter run -d web-server --web-port 8817 --target lib/features/business/preview/business_tabs_preview.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../business_sections.dart';
import 'preview_campus_home.dart';
import '../widgets/business_charts.dart';
import 'preview_dashboard.dart';
import 'preview_data.dart';
import '../widgets/business_tab_menu.dart';

void main() {
  final data = PreviewData();
  final router = GoRouter(
    initialLocation: businessHomePath,
    routes: [
      GoRoute(path: '/', redirect: (_, _) => businessHomePath),
      GoRoute(
        path: businessHomePath,
        builder: (_, _) => _PreviewFrame(child: PreviewCampusHome(data: data)),
      ),
      for (final section in BusinessSection.values)
        GoRoute(
          path: section.path,
          pageBuilder: (context, state) {
            final params = state.uri.queryParameters;
            final period = BusinessPeriod.parse(
              params['period'],
              fallback: section == BusinessSection.reports
                  ? BusinessPeriod.month
                  : BusinessPeriod.week,
            );
            return NoTransitionPage(
              key: state.pageKey,
              child: _PreviewFrame(
                section: section,
                period: period,
                child: PreviewDashboard(
                  key: ValueKey(state.uri),
                  section: section,
                  period: period,
                  data: data,
                  initialPhase: BusinessOrderPhase.values
                      .asNameMap()[params['status']],
                  initialCode: params['order'],
                  initialPerson: params['person'],
                  initialView: params['view'],
                  pending: params['tab'] == 'pending',
                  changePeriod: (value) =>
                      context.go(section.location({'period': value.name})),
                ),
              ),
            );
          },
          routes: [
            if (section == BusinessSection.orders)
              GoRoute(
                path: ':id',
                redirect: (_, state) => section.location({
                  'period': BusinessPeriod.today.name,
                  'order': state.pathParameters['id']!,
                }),
              ),
          ],
        ),
    ],
  );
  runApp(
    MaterialApp.router(
      title: 'GiaoHang · Xem thử khu doanh nghiệp',
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: BusinessVisual.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: BusinessVisual.accent,
          primary: BusinessVisual.accent,
          surface: Colors.white,
          onSurface: BusinessVisual.ink,
          outline: BusinessVisual.muted,
        ),
        splashFactory: InkRipple.splashFactory,
      ),
    ),
  );
}

class _PreviewFrame extends StatelessWidget {
  const _PreviewFrame({required this.child, this.section, this.period});
  final Widget child;
  final BusinessSection? section;
  final BusinessPeriod? period;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: BusinessVisual.background,
    body: SafeArea(
      child: Column(
        children: [
          Material(
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1560),
                  child: SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      spacing: 16,
                      runSpacing: 6,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        TextButton.icon(
                          onPressed: () => context.go(businessHomePath),
                          style: TextButton.styleFrom(
                            foregroundColor: BusinessVisual.ink,
                          ),
                          icon: const Icon(
                            Icons.view_in_ar_outlined,
                            color: BusinessVisual.accent,
                            size: 25,
                          ),
                          label: const Text(
                            'GiaoHang',
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (section case final BusinessSection active)
                          BusinessTabMenu(
                            active: active,
                            open: (tab) {
                              if (tab != active) {
                                context.go(
                                  tab.location({'period': period!.name}),
                                );
                              }
                            },
                          ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 8),
                          child: Text(
                            'Dữ liệu mẫu',
                            style: TextStyle(
                              color: BusinessVisual.muted,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(child: child),
        ],
      ),
    ),
  );
}
