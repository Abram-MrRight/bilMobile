import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// Circular colored-initials avatar used across Home, Send Money,
/// Activity, and the admin Inbox list.
class AppAvatar extends StatelessWidget {
  final String name;
  final String? imageUrl;
  final double radius;
  final int? colorSeed;

  const AppAvatar({
    super.key,
    required this.name,
    this.imageUrl,
    this.radius = 24,
    this.colorSeed,
  });

  static const _palette = [
    Color(0xFFBFEDE2), // mint
    Color(0xFFFBE3A8), // amber
    Color(0xFFBFDBFE), // blue
    Color(0xFFE2D4F0), // lavender
    Color(0xFFFFD6CC), // peach
  ];

  static const _textPalette = [
    Color(0xFF0B4F4A),
    Color(0xFF92400E),
    Color(0xFF1E3A8A),
    Color(0xFF5B21B6),
    Color(0xFF9A3412),
  ];

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1)).toUpperCase();
  }

  int get _index {
    final seed = colorSeed ?? name.hashCode;
    return seed.abs() % _palette.length;
  }

  @override
  Widget build(BuildContext context) {
    if (imageUrl != null && imageUrl!.isNotEmpty) {
      // Cached (disk + memory) and decoded at avatar size instead of full
      // resolution -- this widget is reused across long lists (drawer
      // header, admin inbox, saved receivers), where a plain NetworkImage
      // was re-fetching/re-decoding the same photo on every rebuild.
      final cacheSize = (radius * 2 * WidgetsBinding.instance.platformDispatcher.views.first.devicePixelRatio).round();
      return CircleAvatar(
        radius: radius,
        backgroundImage: CachedNetworkImageProvider(
          imageUrl!,
          maxWidth: cacheSize,
          maxHeight: cacheSize,
        ),
      );
    }

    return CircleAvatar(
      radius: radius,
      backgroundColor: _palette[_index],
      child: Text(
        _initials,
        style: TextStyle(
          color: _textPalette[_index],
          fontWeight: FontWeight.bold,
          fontSize: radius * 0.65,
        ),
      ),
    );
  }
}
