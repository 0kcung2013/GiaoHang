import 'package:giaohang_business/giaohang_business.dart';
import 'package:giaohang_mobile/main.dart';
import 'package:giaohang_mobile/core/mobile_app_role.dart';

Future<void> main() => runMobileApp(
  MobileAppRole.customer,
  buildBusinessPortal: (client) => (
    homePath: businessHomePath,
    routes: supabaseBusinessRoutes(
      client,
      customerAccountLocation: '/customer-home?tab=account',
    ),
  ),
);
