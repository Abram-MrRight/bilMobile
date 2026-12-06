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
              onPageChanged: (index, _) => setState(() => _bannerIndex = index),
            ),
            items: slides,
          ),
          if (itemCount > 1) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(itemCount, (index) {
                final active = index == _bannerIndex;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: active ? 20 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: active ? AppColors.primaryDark : const Color(0xFFD1D5DB),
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
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primaryDark,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: Colors.white, size: 18),
              ),
              const SizedBox(width: 10),
              const Text(
                'NEWS FROM BILSEND',
                style: TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const Spacer(),
          Text(
            footer,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
