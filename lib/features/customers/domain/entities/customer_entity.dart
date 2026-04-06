class CustomerEntity {
  const CustomerEntity({
    required this.id,
    required this.customerName,
    required this.customerType,
    required this.customerGroup,
    required this.territory,
    required this.defaultPriceList,
    required this.email,
    required this.phoneNumber,
    this.creation,
    this.modified,
  });

  final String id;
  final String customerName;
  final String customerType;
  final String customerGroup;
  final String territory;
  final String defaultPriceList;
  final String email;
  final String phoneNumber;
  final DateTime? creation;
  final DateTime? modified;

  String get displayName {
    final String normalizedName = customerName.trim();
    if (normalizedName.isNotEmpty) {
      return normalizedName;
    }
    return id;
  }
}
