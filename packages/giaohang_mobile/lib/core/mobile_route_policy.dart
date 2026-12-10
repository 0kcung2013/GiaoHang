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
  String? businessHomeRoute,
  bool businessOwner = false,
  bool customerHomeSecondaryTab = false,
}) {
  final public = location == '/login' || location == '/register';
  if (!signedIn) return public ? null : '/login';
  if (!app.accepts(accountRole)) {
    return location == '/unsupported-role' ? null : '/unsupported-role';
  }
  if (app == MobileAppRole.customer && employeeWaiting) {
    return location == '/employee-invitations' ||
            location == '/help' ||
            location == '/assistant'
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
      location != '/assistant' &&
      location != '/customer-classification') {
    return '/customer-classification';
  }
  if (app == MobileAppRole.customer &&
      customerClassified &&
      location == '/customer-classification') {
    return app.homeRoute;
  }
  if (app == MobileAppRole.driver && driverApproval != 'approved') {
    return location == '/driver-pending' || location == '/assistant'
        ? null
        : '/driver-pending';
  }
  var home = app.homeRoute;
  if (app == MobileAppRole.customer && businessHomeRoute != null) {
    if (businessOwner) {
      home = businessHomeRoute;
      if (location == app.homeRoute && !customerHomeSecondaryTab) return home;
    } else if (location == businessHomeRoute ||
        location.startsWith('$businessHomeRoute/')) {
      return home;
    }
  }
  if (location == '/' ||
      public ||
      location == '/unsupported-role' ||
      location == '/driver-pending' ||
      location == '/operations-required' ||
      (app == MobileAppRole.customer && location.startsWith('/driver-')) ||
      (app == MobileAppRole.driver && location.startsWith('/customer'))) {
    return home;
  }
  return null;
}
