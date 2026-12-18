
import 'dart:convert';
const Object _unset = Object();
class ContactModel {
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

  const ContactModel({
    required this.localId,
    this.remoteId,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
    this.image,
    this.syncStatus = 'synced',
    this.isDeleted = false,
    required this.updatedAt,
  });

  // Convert API JSON into a ContactModel.
  factory ContactModel.fromApiJson(
      Map<String, dynamic> json,
      ) {
    return ContactModel(
      localId: 'remote_${json['id']}',
      remoteId: json['id'] as int,
      firstName: json['firstName'] ?? '',
      lastName: json['lastName'] ?? '',
      email: json['email'] ?? '',
      phone: json['phone'] ?? '',
      image: json['image'],
      syncStatus: 'synced',
      isDeleted: false,
      updatedAt: DateTime.now().toIso8601String(),
    );
  }

  // Convert ContactModel into JSON.
  Map<String, dynamic> toJson() {
    return {
      'localId': localId,
      'remoteId': remoteId,
      'firstName': firstName,
      'lastName': lastName,
      'email': email,
      'phone': phone,
      'image': image,
      'syncStatus': syncStatus,
      'isDeleted': isDeleted,
      'updatedAt': updatedAt,
    };
  }

  // Convert JSON string into ContactModel.
  factory ContactModel.fromJsonString(String jsonString) {
    final Map<String, dynamic> json =
    jsonDecode(jsonString);

    return ContactModel(
      localId: json['localId'],
      remoteId: json['remoteId'],
      firstName: json['firstName'] ?? '',
      lastName: json['lastName'] ?? '',
      email: json['email'] ?? '',
      phone: json['phone'] ?? '',
      image: json['image'],
      syncStatus: json['syncStatus'] ?? 'synced',
      isDeleted: json['isDeleted'] ?? false,
      updatedAt: json['updatedAt'],
    );
  }

  // Convert model into a JSON string for Hive.
  String toJsonString() {
    return jsonEncode(toJson());
  }

  // Create a modified copy without changing original object.
  ContactModel copyWith({
    Object? remoteId = _unset,
    String? firstName,
    String? lastName,
    String? email,
    String? phone,
    Object? image = _unset,
    String? syncStatus,
    bool? isDeleted,
    String? updatedAt,
  }) {
    return ContactModel(
      localId: localId,
      remoteId: identical(remoteId, _unset)
          ? this.remoteId
          : remoteId as int?,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      image: identical(image, _unset)
          ? this.image
          : image as String?,
      syncStatus: syncStatus ?? this.syncStatus,
      isDeleted: isDeleted ?? this.isDeleted,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  String get fullName => '$firstName $lastName'.trim();
}
