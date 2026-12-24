import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:bilSend/core/theme/app_colors.dart';
import 'package:bilSend/features/admin/news/announcement_controller.dart';

const _defaultSlides = [
  (
    icon: Icons.verified_outlined,
    title: "BilSend's got you covered",
    description: 'Secure transfers, every time — your money and data are protected end-to-end.',
  ),
  (
    icon: Icons.bolt_outlined,
    title: 'Fast, reliable transfers',
    description: 'Send money across borders in minutes, with real-time status updates.',
  ),
  (
    icon: Icons.support_agent,
    title: "We're here when you need us",
    description: 'Reach our support team anytime via WhatsApp for help with your transfer.',
  ),
];

/// Shared "News" hero carousel used on both the client and staff home
/// screens. Shows real announcements when the admin has posted any, and
/// falls back to a small set of built-in brand slides when there are none.
class AnnouncementBanner extends StatefulWidget {
  const AnnouncementBanner({super.key});

  @override
  State<AnnouncementBanner> createState() => _AnnouncementBannerState();
}

class _AnnouncementBannerState extends State<AnnouncementBanner> {
  final AnnouncementController announcementController = Get.find<AnnouncementController>();
  int _bannerIndex = 0;

  String _timeAgo(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final announcements = announcementController.announcements;
      final usingDefaults = announcements.isEmpty;

      final itemCount = usingDefaults ? _defaultSlides.length : announcements.length;
      final slides = List<Widget>.generate(itemCount, (index) {
        if (usingDefaults) {
          final slide = _defaultSlides[index];
          return _buildBannerCard(
            icon: slide.icon,
            title: slide.title,
            description: slide.description,
            footer: 'BilSend · Trusted by thousands',
          );
        }
        final a = announcements[index];
        return _buildBannerCard(
          icon: Icons.campaign,
          title: a.title,
          description: a.description,
          footer: 'Posted by BilSend · ${_timeAgo(a.createdAt)}',
        );
      });

      return Column(
        children: [
          CarouselSlider(
            options: CarouselOptions(
              height: 190,
              viewportFraction: 1,
              autoPlay: itemCount > 1,
              autoPlayAnimationDuration: const Duration(milliseconds: 700),
              autoPlayCurve: Curves.easeOutCubic,
              onPageChanged: (index, _) => setState(() => _bannerIndex = index),
            ),
            items: slides,
          ),
          if (itemCount > 1) ...[
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(itemCount, (index) {
                final active = index == _bannerIndex;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOut,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: active ? 22 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: active
                        ? AppColors.primary
                        : AppColors.textSecondaryFor(context).withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(3),
                  ),
                );
              }),
            ),
          ],
        ],
      );
    });
  }

  Widget _buildBannerCard({
    required IconData icon,
    required String title,
    required String description,
    required String footer,
  }) {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primaryDark, AppColors.primary],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: 0.35),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Soft glow accents for depth -- plain flat fills read as dated,
          // these two overlapping blurred circles give the card the subtle
          // "glass" depth modern fintech UIs use without adding imagery.
          Positioned(
            top: -30,
            right: -20,
            child: _glow(size: 140, opacity: 0.12),
          ),
          Positioned(
            bottom: -45,
            left: -25,
            child: _glow(size: 120, opacity: 0.08),
          ),
          // Oversized ghost icon echoing the card's own icon, bleeding off
          // the edge -- brand texture in place of a real illustration.
          Positioned(
            right: -10,
            bottom: -10,
            child: Icon(icon, size: 110, color: Colors.white.withValues(alpha: 0.08)),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                      ),
                      child: Icon(icon, color: Colors.white, size: 18),
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      'NEWS FROM BILSEND',
                      style: TextStyle(
                        color: Colors.white70,
                        fontWeight: FontWeight.bold,
                        fontSize: 11.5,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 13.5, height: 1.3),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    footer,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 11.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _glow({required double size, required double opacity}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: opacity),
      ),
    );
  }
}
