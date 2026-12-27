class TeamAccount {
  const TeamAccount({
    required this.userId,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.accountRole,
    required this.accountStatus,
  });

  final int userId;
  final String fullName;
  final String? email;
  final String? phone;
  final String accountRole;
  final String accountStatus;

  factory TeamAccount.fromJson(Map<String, dynamic> json) {
    return TeamAccount(
      userId: (json['user_id'] as num).toInt(),
      fullName: json['full_name'] as String,
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      accountRole: json['account_role'] as String,
      accountStatus: json['account_status'] as String,
    );
  }
}
