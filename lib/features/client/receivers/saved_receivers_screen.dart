import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:bilSend/core/routing/app_pages.dart';
import 'package:bilSend/core/theme/app_colors.dart';
import 'package:bilSend/common/widgets/app_avatar.dart';
import 'package:bilSend/common/widgets/app_toast.dart';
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
    _loadFast();
  }

  /// Paints the local cache instantly (near-zero latency) instead of
  /// blocking the whole screen behind a network round trip, then quietly
  /// refreshes from the server in the background.
  Future<void> _loadFast() async {
    final cached = await _service.getCached();
    if (!mounted) return;
    setState(() {
      _receivers = cached;
      _loading = false;
    });
    _refreshFromServer();
  }

  Future<void> _refreshFromServer() async {
    try {
      final fresh = await _service.getAll();
      if (!mounted) return;
      setState(() => _receivers = fresh);
    } catch (_) {
      // Offline — keep showing the cached list already on screen.
    }
  }

  Future<void> _delete(Receiver receiver) async {
    final confirmed = await showConfirmDialog(
      title: 'Remove receiver',
      message: 'Remove ${receiver.name} from your saved receivers?',
      confirmLabel: 'Remove',
      isDestructive: true,
    );
    if (!confirmed) return;

    try {
      await _service.delete(receiver.id);
      if (!mounted) return;
      setState(() => _receivers.removeWhere((r) => r.id == receiver.id));
      AppToast.success('Receiver removed');
    } catch (e) {
      AppToast.error('Failed to remove receiver. Please try again.');
    }
  }

  Future<void> _openForm({Receiver? existing}) async {
    final saved = await showDialog<Receiver>(
      context: context,
      builder: (_) => _ReceiverFormDialog(service: _service, existing: existing),
    );
    if (saved == null || !mounted) return;

    setState(() {
      final index = _receivers.indexWhere((r) => r.id == saved.id);
      if (index >= 0) {
        _receivers[index] = saved;
      } else {
        _receivers.insert(0, saved);
      }
    });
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
                  const Expanded(
                    child: Text('Saved receivers', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                  ),
                  CircleIconButton(icon: Icons.person_add_alt_1, onPressed: () => _openForm()),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _receivers.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 32),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.people_outline, size: 48, color: AppColors.textSecondaryFor(context)),
                                const SizedBox(height: 12),
                                Text(
                                  "No saved receivers yet.\nAdd one, or they'll appear here after your first transfer.",
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: AppColors.textSecondaryFor(context)),
                                ),
                              ],
                            ),
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _refreshFromServer,
                          child: ListView.separated(
                            padding: const EdgeInsets.all(20),
                            itemCount: _receivers.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final r = _receivers[index];
                              return Material(
                                color: Theme.of(context).cardColor,
                                borderRadius: BorderRadius.circular(16),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(16),
                                  // Tapping the receiver itself is the "send options" action —
                                  // it jumps straight into the send-payment-proof flow with them
                                  // pre-selected, same as tapping their circle in Home's "Send again" row.
                                  onTap: () => Get.toNamed(Routes.SEND_RECEIVER, arguments: {'receiverId': r.id}),
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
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
                                          icon: Icon(Icons.send_outlined, color: AppColors.primary),
                                          tooltip: 'Send payment proof',
                                          onPressed: () =>
                                              Get.toNamed(Routes.SEND_RECEIVER, arguments: {'receiverId': r.id}),
                                        ),
                                        IconButton(
                                          icon: Icon(Icons.edit_outlined, color: AppColors.textSecondaryFor(context)),
                                          onPressed: () => _openForm(existing: r),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.delete_outline, color: Colors.red),
                                          onPressed: () => _delete(r),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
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

/// Add/Edit form for a single saved receiver. Pops `true` if a save
/// succeeded so the caller knows to refresh its list.
class _ReceiverFormDialog extends StatefulWidget {
  final ReceiversService service;
  final Receiver? existing;

  const _ReceiverFormDialog({required this.service, this.existing});

  @override
  State<_ReceiverFormDialog> createState() => _ReceiverFormDialogState();
}

class _ReceiverFormDialogState extends State<_ReceiverFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _cityController;
  bool _saving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existing?.name ?? '');
    _phoneController = TextEditingController(text: widget.existing?.phone ?? '');
    _cityController = TextEditingController(text: widget.existing?.city ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _saving = true);
    try {
      final name = _nameController.text.trim();
      final phone = _phoneController.text.trim();
      final city = _cityController.text.trim();

      final Receiver saved = _isEditing
          ? await widget.service.update(
              id: widget.existing!.id,
              name: name,
              phone: phone,
              city: city.isEmpty ? null : city,
            )
          : await widget.service.addOrTouch(name: name, phone: phone, city: city.isEmpty ? null : city);

      if (!mounted) return;
      AppToast.success(_isEditing ? 'Receiver updated' : 'Receiver added');
      Navigator.of(context).pop(saved);
    } catch (e) {
      AppToast.error(_isEditing ? 'Failed to update receiver.' : 'Failed to add receiver.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isEditing ? 'Edit receiver' : 'Add receiver'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Full name'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Name is required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Phone number'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Phone is required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _cityController,
              decoration: const InputDecoration(labelText: 'City (optional)'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: _saving ? null : _submit,
          child: _saving
              ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : Text(_isEditing ? 'Save' : 'Add', style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}
