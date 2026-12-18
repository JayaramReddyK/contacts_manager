
class Contact {
  final String localId;
  final int? remoteId;
  final String firstName;
  final String lastName;
  final String email;
  final String phone;
  final String? image;
  final String syncStatus;
  final bool isDeleted;
  final String updatedAt;

  const Contact({
    required this.localId,
    this.remoteId,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
    this.image,
    required this.syncStatus,
    required this.isDeleted,
    required this.updatedAt,
  });

  String get fullName => '$firstName $lastName'.trim();
}
