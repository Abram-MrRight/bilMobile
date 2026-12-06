class Receiver {
  final int id;
  final int userId;
  final String name;
  final String phone;
  final String? city;
  final int colorSeed;
  final DateTime? lastUsedAt;
  final DateTime? createdAt;

  Receiver({
    required this.id,
    required this.userId,
    required this.name,
    required this.phone,
    this.city,
    required this.colorSeed,
    this.lastUsedAt,
    this.createdAt,
  });

  factory Receiver.fromMap(Map<String, Object?> map) {
    return Receiver(
      id: map['id'] as int,
      userId: map['user_id'] as int,
      name: map['name'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      city: map['city'] as String?,
      colorSeed: map['color_seed'] as int? ?? 0,
      lastUsedAt: map['last_used_at'] != null
          ? DateTime.tryParse(map['last_used_at'] as String)
          : null,
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'] as String)
          : null,
    );
  }

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1)).toUpperCase();
  }
}
