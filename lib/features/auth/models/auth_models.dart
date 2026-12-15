class UserModel {
  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.subscriptionTier,
    this.token = '',
    this.phone = '',
    this.avatar = '',
    this.twoFactorEnabled = false,
    this.language = 'English',
    this.themeMode = 'light',
    this.compactMode = false,
    this.role = 'user',
    this.isAdmin = false,
  });

  final String id;
  final String name;
  final String email;
  final String subscriptionTier;
  final String token;
  final String phone;
  final String avatar;
  final bool twoFactorEnabled;
  final String language;
  final String themeMode;
  final bool compactMode;
  final String role;
  final bool isAdmin;

  bool get isFreeTier => subscriptionTier.toLowerCase() == 'free';
  bool get hasAdminAccess => isAdmin || role.toLowerCase() == 'admin';

  factory UserModel.fromJson(Map<String, dynamic> json, {String? fallbackToken}) {
    final appearance = json['appearance'] is Map
        ? json['appearance'] as Map<String, dynamic>
        : const <String, dynamic>{};
    return UserModel(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      subscriptionTier: (json['subscriptionTier'] ?? 'Free').toString(),
      token: (json['token'] ?? fallbackToken ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      avatar: (json['avatar'] ?? '').toString(),
      twoFactorEnabled: json['twoFactorEnabled'] == true,
      language: (json['language'] ?? 'English').toString(),
      themeMode: (appearance['theme'] ?? 'light').toString(),
      compactMode: appearance['compactMode'] == true,
      role: (json['role'] ?? 'user').toString(),
      isAdmin: json['isAdmin'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        '_id': id,
        'name': name,
        'email': email,
        'subscriptionTier': subscriptionTier,
        'token': token,
        'phone': phone,
        'avatar': avatar,
        'twoFactorEnabled': twoFactorEnabled,
        'language': language,
        'role': role,
        'isAdmin': isAdmin,
        'appearance': {
          'theme': themeMode,
          'compactMode': compactMode,
        },
      };

  UserModel copyWith({
    String? name,
    String? email,
    String? subscriptionTier,
    String? token,
    String? phone,
    String? avatar,
    bool? twoFactorEnabled,
    String? language,
    String? themeMode,
    bool? compactMode,
    String? role,
    bool? isAdmin,
  }) {
    return UserModel(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      subscriptionTier: subscriptionTier ?? this.subscriptionTier,
      token: token ?? this.token,
      phone: phone ?? this.phone,
      avatar: avatar ?? this.avatar,
      twoFactorEnabled: twoFactorEnabled ?? this.twoFactorEnabled,
      language: language ?? this.language,
      themeMode: themeMode ?? this.themeMode,
      compactMode: compactMode ?? this.compactMode,
      role: role ?? this.role,
      isAdmin: isAdmin ?? this.isAdmin,
    );
  }
}

class BusinessProfile {
  const BusinessProfile({
    this.id = '',
    this.businessName = '',
    this.businessType = 'Retail Clothing',
    this.outfitGender = 'UNISEX',
    this.city = '',
    this.currency = 'PKR',
    this.address = '',
    this.phone = '',
    this.taxNumber = '',
  });

  final String id;
  final String businessName;
  final String businessType;
  final String outfitGender;
  final String city;
  final String currency;
  final String address;
  final String phone;
  final String taxNumber;

  bool get isConfigured => businessName.trim().isNotEmpty;

  factory BusinessProfile.fromJson(Map<String, dynamic> json) {
    return BusinessProfile(
      id: (json['_id'] ?? '').toString(),
      businessName: (json['businessName'] ?? '').toString(),
      businessType: (json['businessType'] ?? 'Retail Clothing').toString(),
      outfitGender: (json['outfitGender'] ?? 'UNISEX').toString().toUpperCase(),
      city: (json['city'] ?? '').toString(),
      currency: (json['currency'] ?? 'PKR').toString(),
      address: (json['address'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      taxNumber: (json['taxNumber'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        '_id': id,
        'businessName': businessName,
        'businessType': businessType,
        'outfitGender': outfitGender,
        'city': city,
        'currency': currency,
        'address': address,
        'phone': phone,
        'taxNumber': taxNumber,
      };
}

class LoginOutcome {
  const LoginOutcome({
    required this.success,
    this.requires2FA = false,
    this.tempToken,
    this.devCode,
    this.message,
  });

  final bool success;
  final bool requires2FA;
  final String? tempToken;
  final String? devCode;
  final String? message;
}
