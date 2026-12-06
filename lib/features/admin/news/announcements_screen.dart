import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import 'package:bilSend/core/routing/app_pages.dart';
import 'package:bilSend/core/theme/app_colors.dart';
import 'package:bilSend/common/widgets/admin_bottom_nav_bar.dart';
import 'package:bilSend/data/models/announcement.dart';
import 'announcement_controller.dart';

class AdminNewsScreen extends StatelessWidget {
  const AdminNewsScreen({super.key});

  void _showEditor(BuildContext context, AnnouncementController controller, {Announcement? existing}) {
    final titleController = TextEditingController(text: existing?.title ?? '');
    final descController = TextEditingController(text: existing?.description ?? '');
    String? newImagePath;
    final existingImageUrl = existing?.imageUrl;

    Get.dialog(
      StatefulBuilder(
        builder: (context, setState) {
          Future<void> pickImage() async {
            final file = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85);
            if (file != null) setState(() => newImagePath = file.path);
          }

          return AlertDialog(
            title: Text(existing == null ? 'New announcement' : 'Edit announcement'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: titleController, decoration: const InputDecoration(labelText: 'Title')),
                  const SizedBox(height: 12),
                  TextField(controller: descController, maxLines: 3, decoration: const InputDecoration(labelText: 'Description')),
                  const SizedBox(height: 12),
                  if (newImagePath != null)
                    Stack(
                      alignment: Alignment.topRight,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.file(File(newImagePath!), height: 120, width: double.infinity, fit: BoxFit.cover),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.white),
                          style: IconButton.styleFrom(backgroundColor: Colors.black45),
                          onPressed: () => setState(() => newImagePath = null),
                        ),
                      ],
                    )
                  else if (existingImageUrl != null && existingImageUrl.isNotEmpty)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.network(existingImageUrl, height: 120, width: double.infinity, fit: BoxFit.cover),
                    )
                  else
                    OutlinedButton.icon(
                      onPressed: pickImage,
                      icon: const Icon(Icons.image_outlined),
                      label: const Text('Attach image'),
                    ),
                  if ((newImagePath != null) || (existingImageUrl != null && existingImageUrl.isNotEmpty)) ...[
                    const SizedBox(height: 6),
                    TextButton.icon(
                      onPressed: pickImage,
                      icon: const Icon(Icons.image_outlined, size: 18),
                      label: const Text('Replace image'),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
              ElevatedButton(
                onPressed: () async {
                  bool success;
                  if (existing == null) {
                    success = await controller.createAnnouncement(
                      title: titleController.text.trim(),
                      description: descController.text.trim(),
                      imagePath: newImagePath,
                    );
                  } else {
                    success = await controller.editAnnouncement(
                      id: existing.id,
                      title: titleController.text.trim(),
                      description: descController.text.trim(),
                      imagePath: newImagePath,
                    );
                  }
                  Get.back();
                  if (success) controller.fetchAnnouncements();
                },
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: AppColors.primaryDark,
        borderRadius: BorderRadius.all(Radius.circular(24)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), shape: BoxShape.circle),
            child: const Icon(Icons.campaign, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('BILSEND STAFF',
                    style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold, fontSize: 11, letterSpacing: 0.6)),
                SizedBox(height: 4),
                Text('News', style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnnouncementCard(BuildContext context, AnnouncementController controller, Announcement a) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(16)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(a.description, style: TextStyle(color: AppColors.textSecondaryFor(context))),
              ],
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'edit') {
                _showEditor(context, controller, existing: a);
              } else if (value == 'delete') {
                controller.deleteAnnouncement(a.id);
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Edit')),
              PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AnnouncementController>();

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        onPressed: () => _showEditor(context, controller),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: SafeArea(
        child: Obx(() {
          if (controller.announcements.isEmpty) {
            return Column(
              children: [
                Padding(padding: const EdgeInsets.fromLTRB(20, 16, 20, 0), child: _buildHeader()),
                Expanded(
                  child: Center(
                    child: Text('No announcements yet', style: TextStyle(color: AppColors.textSecondaryFor(context))),
                  ),
                ),
              ],
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
            itemCount: controller.announcements.length + 1,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              if (index == 0) return _buildHeader();
              final a = controller.announcements[index - 1];
              return _buildAnnouncementCard(context, controller, a);
            },
          );
        }),
      ),
      bottomNavigationBar: AdminBottomNavBar(
        currentIndex: -1,
        onTap: (index) {
          if (index == 0) {
            Get.offNamed(Routes.ADMININBOX);
          } else if (index == 1) {
            Get.offNamed(Routes.ADMINTRANSACTIONS);
          } else {
            Get.offNamed(Routes.ADMINPROFILE);
          }
        },
      ),
    );
  }
}
