import 'package:flutter/material.dart';
import 'package:get/get.dart';

class ZoomableImageViewer extends StatelessWidget {
  final String imageUrl;
  final String? heroTag;

  const ZoomableImageViewer({super.key, required this.imageUrl, this.heroTag});

  /// Opens the viewer through GetX's own navigator, matching how every other
  /// screen in this app navigates. Pushing it via the raw Flutter Navigator
  /// instead (as a non-opaque PageRouteBuilder) was fighting with GetX's
  /// route stack and causing the viewer to flash open and immediately pop.
  static void open(BuildContext context, String imageUrl, {String? heroTag}) {
    Get.to(
      () => ZoomableImageViewer(imageUrl: imageUrl, heroTag: heroTag),
      transition: Transition.fadeIn,
    );
  }

  @override
  Widget build(BuildContext context) {
    final image = Image.network(
      imageUrl,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) => const Center(
        child: Icon(Icons.broken_image_outlined, color: Colors.white54, size: 48),
      ),
    );

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: InteractiveViewer(
              minScale: 1,
              maxScale: 5,
              child: Center(
                child: heroTag != null ? Hero(tag: heroTag!, child: image) : image,
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Align(
                alignment: Alignment.topLeft,
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Get.back(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
