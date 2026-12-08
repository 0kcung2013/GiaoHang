class BusinessMembership {
  const BusinessMembership({
    required this.id,
    required this.email,
    required this.status,
    this.memberId,
    this.businessName,
    this.memberName,
  });
  final String id;
  final String email;
  final String status;
  final String? memberId;
  final String? businessName;
  final String? memberName;
  factory BusinessMembership.fromJson(Map<String, dynamic> json) =>
      BusinessMembership(
        id: json['id'] as String,
        email: json['invited_email'] as String,
        status: json['status'] as String,
        memberId: json['member_id'] as String?,
        businessName: json['business_name'] as String?,
        memberName: json['member_name'] as String?,
      );
  Map<String, dynamic> toJson() => {
    'id': id,
    'invited_email': email,
    'status': status,
    'member_id': memberId,
    'business_name': businessName,
    if (memberName != null) 'member_name': memberName,
  };
}

class BusinessWorkspace {
  const BusinessWorkspace({
    this.ownerId,
    this.businessName,
    this.isOwner = false,
    this.members = const [],
    this.invitations = const [],
  });
  final String? ownerId;
  final String? businessName;
  final bool isOwner;
  final List<BusinessMembership> members;
  final List<BusinessMembership> invitations;
  bool get isBusiness => ownerId != null;
  factory BusinessWorkspace.fromJson(Map<String, dynamic> json) =>
      BusinessWorkspace(
        ownerId: json['owner_id'] as String?,
        businessName: json['business_name'] as String?,
        isOwner: json['is_owner'] == true,
        members: _members(json['members']),
        invitations: _members(json['invitations']),
      );
  static List<BusinessMembership> _members(dynamic rows) =>
      (rows as List? ?? [])
          .map(
            (row) => BusinessMembership.fromJson(
              Map<String, dynamic>.from(row as Map),
            ),
          )
          .toList();
  Map<String, dynamic> toJson() => {
    'owner_id': ownerId,
    'business_name': businessName,
    'is_owner': isOwner,
    'members': members.map((e) => e.toJson()).toList(),
    'invitations': invitations.map((e) => e.toJson()).toList(),
  };
}
