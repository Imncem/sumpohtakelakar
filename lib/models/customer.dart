import 'package:uuid/uuid.dart';

class Customer {
  Customer({
    String? id,
    required this.name,
    this.email,
    this.phone,
    this.address,
  }) : id = id ?? const Uuid().v4();

  final String id;
  final String name;
  final String? email;
  final String? phone;
  final String? address;

  Customer copyWith({
    String? name,
    String? email,
    String? phone,
    String? address,
  }) {
    return Customer(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      address: address ?? this.address,
    );
  }

  factory Customer.fromJson(Map<String, dynamic> json) {
    return Customer(
      id: json['id'] as String,
      name: json['name'] as String,
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      address: json['address'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'address': address,
    };
  }
}
