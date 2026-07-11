class PosProfileEntity {
  const PosProfileEntity({
    required this.id,
    required this.company,
    required this.warehouse,
    this.defaultStockUom = '',
    required this.priceList,
    required this.currency,
    required this.customer,
    required this.defaultUsers,
    required this.modeOfPayment,
    required this.writeOffAccount,
    required this.writeOffCostCenter,
    required this.writeOffLimit,
    required this.disabled,
    this.itemGroups = const <String>[],
    this.allowedPaymentMethods = const <String>[],
    this.paymentAccountMap = const <String, String>{},
    this.creation,
    this.modified,
  });

  final String id;
  final String company;
  final String warehouse;
  final String defaultStockUom;
  final String priceList;
  final String currency;
  final String customer;
  final List<String> defaultUsers;
  final String modeOfPayment;
  final String writeOffAccount;
  final String writeOffCostCenter;
  final double writeOffLimit;
  final bool disabled;
  final List<String> itemGroups;
  final List<String> allowedPaymentMethods;
  // mode_of_payment → default_account from POS Profile payments child table
  final Map<String, String> paymentAccountMap;
  final DateTime? creation;
  final DateTime? modified;

  String get displayName {
    final String normalizedId = id.trim();
    if (normalizedId.isNotEmpty) {
      return normalizedId;
    }
    return 'POS Profile';
  }

  String get defaultUser {
    if (defaultUsers.isEmpty) {
      return '';
    }
    return defaultUsers.first;
  }

  bool hasDefaultUser(String username) {
    final String normalizedUsername = username.trim().toLowerCase();
    if (normalizedUsername.isEmpty) {
      return false;
    }
    return defaultUsers.any(
      (String user) => user.trim().toLowerCase() == normalizedUsername,
    );
  }

  String defaultUserFor(String username) {
    final String normalizedUsername = username.trim().toLowerCase();
    for (final String user in defaultUsers) {
      if (user.trim().toLowerCase() == normalizedUsername) {
        return user;
      }
    }
    return defaultUser;
  }

  String get statusLabel => disabled ? 'Disabled' : 'Enabled';
}
