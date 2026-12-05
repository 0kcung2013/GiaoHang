import '../../../constants/admin_strings.dart';

enum AdminDriverApprovalSection {
  pending('pending'),
  approved('approved'),
  rejected('rejected'),
  profileChanges('profile-changes');

  const AdminDriverApprovalSection(this.id);

  final String id;

  String? get driverStatus => this == profileChanges ? null : id;

  String get label => this == profileChanges
      ? AdminStrings.driverProfileChanges
      : AdminStrings.approvalLabel(id);

  String get detailsTitle => switch (this) {
    pending => AdminStrings.pendingDriverProfiles,
    approved => AdminStrings.approvedDriverProfiles,
    rejected => AdminStrings.rejectedDriverProfiles,
    profileChanges => AdminStrings.driverProfileChangeQueue,
  };

  static AdminDriverApprovalSection fromIndex(int index) =>
      values[index.clamp(0, values.length - 1)];
}
