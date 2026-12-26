/// Customer saved delivery address.
class DeliveryAddress {
  const DeliveryAddress({
    required this.id,
    required this.label,
    required this.street,
    required this.city,
    required this.pincode,
    required this.phone,
    this.isDefault = false,
  });

  final String id;
  final String label;
  final String street;
  final String city;
  final String pincode;
  final String phone;
  final bool isDefault;

  String get shortLine => street;
  String get fullLine => '$street, $city - $pincode';

  DeliveryAddress copyWith({
    String? label,
    String? street,
    String? city,
    String? pincode,
    String? phone,
    bool? isDefault,
  }) {
    return DeliveryAddress(
      id: id,
      label: label ?? this.label,
      street: street ?? this.street,
      city: city ?? this.city,
      pincode: pincode ?? this.pincode,
      phone: phone ?? this.phone,
      isDefault: isDefault ?? this.isDefault,
    );
  }
}

/// Customer account profile.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.memberSince,
  });

  final String id;
  final String fullName;
  final String email;
  final String phone;
  final String memberSince;

  String get firstName {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    return parts.isNotEmpty && parts.first.isNotEmpty ? parts.first : 'Maya';
  }

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return fullName.isNotEmpty ? fullName[0].toUpperCase() : 'M';
  }

  UserProfile copyWith({
    String? fullName,
    String? email,
    String? phone,
  }) {
    return UserProfile(
      id: id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      memberSince: memberSince,
    );
  }
}

/// Customer alert/notification entry.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.timeAgo,
    required this.isRead,
    required this.category,
    this.relatedOrderId,
  });

  final String id;
  final String title;
  final String body;
  final String timeAgo;
  final bool isRead;
  final String category; // 'order', 'rx', 'offer'
  final String? relatedOrderId;

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      title: title,
      body: body,
      timeAgo: timeAgo,
      isRead: isRead ?? this.isRead,
      category: category,
      relatedOrderId: relatedOrderId,
    );
  }
}
