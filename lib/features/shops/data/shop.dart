class LookupOption {
  const LookupOption({required this.id, required this.name, required this.active, this.zoneNumber});
  final int id;
  final String name;
  final bool active;
  final int? zoneNumber;

  factory LookupOption.fromJson(Map<String, dynamic> json) => LookupOption(
    id: (json['id'] as num).toInt(), name: json['name'] as String,
    active: json['is_active'] as bool? ?? true, zoneNumber: (json['zone_number'] as num?)?.toInt(),
  );
}

enum ShopAccess { pending, rejected, inactive, active, unknown }

class Shop {
  const Shop({required this.id, required this.ownerId, required this.ownerName, required this.name,
    required this.mobile, required this.email, required this.categoryId, required this.zoneId,
    required this.address, required this.imagePath, required this.latitude, required this.longitude,
    required this.approvalStatus, required this.isActive});
  final String id, ownerId, ownerName, name, mobile, email, address, imagePath, approvalStatus;
  final int categoryId, zoneId;
  final double latitude, longitude;
  final bool isActive;
  ShopAccess get access => switch (approvalStatus) {
    'pending' => ShopAccess.pending,
    'rejected' => ShopAccess.rejected,
    'approved' => isActive ? ShopAccess.active : ShopAccess.inactive,
    _ => ShopAccess.unknown,
  };

  factory Shop.fromJson(Map<String, dynamic> json) => Shop(
    id: json['id'] as String, ownerId: json['owner_id'] as String,
    ownerName: json['owner_name'] as String, name: json['shop_name'] as String,
    mobile: json['mobile_number'] as String, email: json['email'] as String,
    categoryId: (json['category_id'] as num).toInt(), zoneId: (json['zone_id'] as num).toInt(),
    address: json['address'] as String, imagePath: json['image_url'] as String? ?? '',
    latitude: (json['latitude'] as num).toDouble(), longitude: (json['longitude'] as num).toDouble(),
    approvalStatus: json['approval_status'] as String, isActive: json['is_active'] == true,
  );
}

class ShopDraft {
  const ShopDraft({required this.ownerName, required this.name, required this.mobile,
    required this.email, required this.categoryId, required this.zoneId, required this.address,
    required this.latitude, required this.longitude});
  final String ownerName, name, mobile, email, address;
  final int categoryId, zoneId;
  final double latitude, longitude;
  Map<String, dynamic> toInsert({required String id, required String ownerId, required String imagePath}) => {
    'id': id, 'owner_id': ownerId, 'owner_name': ownerName.trim(), 'shop_name': name.trim(),
    'mobile_number': mobile.trim().replaceAll(' ', ''), 'email': email.trim(),
    'category_id': categoryId, 'zone_id': zoneId, 'address': address.trim(),
    'latitude': latitude, 'longitude': longitude, 'image_url': imagePath,
    'approval_status': 'pending', 'is_active': false,
  };
}
