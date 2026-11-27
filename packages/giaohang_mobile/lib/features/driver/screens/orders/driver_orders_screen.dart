import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:giaohang_design/giaohang_design.dart';
import '../home/widgets/driver_state_widgets.dart';
import '../widgets/driver_stitch_style.dart';
import 'widgets/driver_orders_body.dart';

class DriverOrdersScreen extends StatelessWidget {
  const DriverOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final currentUser = Supabase.instance.client.auth.currentUser;

    return ColoredBox(
      color: DriverStitchStyle.background,
      child: LayoutBuilder(
        builder: (context, constraints) {
          const contentPadding = EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.xl3,
          );

          if (currentUser == null) {
            return SingleChildScrollView(
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              padding: contentPadding,
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 512),
                  child: const DriverMessageState(
                    icon: Icons.lock_outline_rounded,
                    title: 'Cần đăng nhập',
                    message:
                        'Vui lòng đăng nhập bằng tài khoản tài xế để xem đơn hàng.',
                  ),
                ),
              ),
            );
          }

          return DriverOrdersBody(
            userId: currentUser.id,
            contentPadding: contentPadding,
            maxContentWidth: 512,
          );
        },
      ),
    );
  }
}
