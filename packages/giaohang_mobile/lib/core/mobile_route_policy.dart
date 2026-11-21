import 'mobile_app_role.dart';

/// UI routing only. Backend policies remain the authorization boundary.
String? mobileRouteRedirect({
  required MobileAppRole app,
  required String location,
  required bool signedIn,
  String? accountRole,
  String? driverApproval,
  bool customerClassified = true,
  bool employeeWaiting = false,
}) {
  final public = location == '/login' || location == '/register';
  if (!signedIn) return public ? null : '/login';
  if (!app.accepts(accountRole)) {
    return location == '/unsupported-role' ? null : '/unsupported-role';
  }
  if (app == MobileAppRole.customer && employeeWaiting) {
    return location == '/employee-invitations' || location == '/help'
        ? null
        : '/employee-invitations';
  }
  if (app == MobileAppRole.customer && location == '/employee-invitations') {
    return customerClassified ? app.homeRoute : '/customer-classification';
  }
  // Signing up creates the session before the KYC upload completes.
  if (location == '/register') return null;
  if (app == MobileAppRole.customer &&
      !customerClassified &&
      location != '/help' &&
      location != '/customer-classification') {
    return '/customer-classification';
  }
  if (app == MobileAppRole.customer &&
      customerClassified &&
      location == '/customer-classification') {
    return app.homeRoute;
  }
  if (app == MobileAppRole.driver && driverApproval != 'approved') {
    return location == '/driver-pending' ? null : '/driver-pending';
  }
  if (location == '/' ||
      public ||
      location == '/unsupported-role' ||
      location == '/driver-pending' ||
      location == '/operations-required' ||
      (app == MobileAppRole.customer && location.startsWith('/driver-')) ||
      (app == MobileAppRole.driver && location.startsWith('/customer'))) {
    return app.homeRoute;
  }
  return null;
}
