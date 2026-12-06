import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:bilSend/core/routing/app_pages.dart';
import 'package:bilSend/core/theme/app_colors.dart';
import 'package:bilSend/common/widgets/app_avatar.dart';
import 'package:bilSend/common/widgets/bottom_nav_bar.dart';
import 'package:bilSend/common/widgets/circle_icon_button.dart';
import 'package:bilSend/common/widgets/confirm_dialog.dart';
import 'package:bilSend/data/models/receiver.dart';
import 'receivers_service.dart';

class SavedReceiversScreen extends StatefulWidget {
  const SavedReceiversScreen({super.key});

  @override
  State<SavedReceiversScreen> createState() => _SavedReceiversScreenState();
}

class _SavedReceiversScreenState extends State<SavedReceiversScreen> {
  final ReceiversService _service = ReceiversService();
  List<Receiver> _receivers = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final receivers = await _service.getAll();
    setState(() {
      _receivers = receivers;
      _loading = false;
    });
  }

  Future<void> _delete(Receiver receiver) async {
    final confirmed = await showConfirmDialog(
      title: 'Remove receiver',
      message: 'Remove ${receiver.name} from your saved receivers?',
      confirmLabel: 'Remove',
      isDestructive: true,
    );
    if (!confirmed) return;
    await _service.delete(receiver.id);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Row(
                children: [
                  CircleIconButton(icon: Icons.chevron_left, onPressed: () => Get.back()),
                  const SizedBox(width: 12),
                  const Text('Saved receivers', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _receivers.isEmpty
                      ? Center(
                          child: Text(
                            'No saved receivers yet.\nThey\'ll appear here after your first transfer.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.textSecondaryFor(context)),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(20),
                          itemCount: _receivers.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final r = _receivers[index];
                            return Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Theme.of(context).cardColor,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Row(
                                children: [
                                  AppAvatar(name: r.name, colorSeed: r.colorSeed),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(r.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                                        Text(
                                          [if (r.city != null && r.city!.isNotEmpty) r.city!, r.phone].join(' · '),
                                          style: TextStyle(color: AppColors.textSecondaryFor(context), fontSize: 13),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                                    onPressed: () => _delete(r),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: ClientBottomNavBar(
        currentIndex: -1,
        onTap: (index) {
          if (index == 0) {
            Get.offNamed(Routes.CLIENTHOMESCEEN);
          } else if (index == 1) {
            Get.offNamed(Routes.ACTIVITY);
          } else {
            Get.offNamed(Routes.PROFILE);
          }
        },
      ),
    );
  }
}
