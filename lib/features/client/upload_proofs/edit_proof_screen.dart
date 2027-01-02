import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import 'package:bilSend/common/widgets/app_toast.dart';
import 'package:bilSend/common/widgets/circle_icon_button.dart';
import 'package:bilSend/common/widgets/primary_button.dart';
import 'package:bilSend/core/theme/app_colors.dart';
import 'package:bilSend/data/models/upload_proof_model.dart';
import 'proofs_controller.dart';

/// Lets a customer revise the amount, receiver details, and screenshot of
/// a proof they submitted -- only reachable (and only accepted by the
/// backend) while the proof is still 'pending'. Deliberately a standalone
/// form rather than a reuse of the 2-step SendMoneyController wizard,
/// which is built around picking/creating a saved receiver for a brand
/// new submission -- concerns that don't apply here.
class EditProofScreen extends StatefulWidget {
  final Proof proof;

  const EditProofScreen({super.key, required this.proof});

  @override
  State<EditProofScreen> createState() => _EditProofScreenState();
}

class _EditProofScreenState extends State<EditProofScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _receiverNameController;
  late final TextEditingController _receiverContactController;

  File? _pickedImage;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(text: widget.proof.amount);
    _receiverNameController = TextEditingController(text: widget.proof.receiverName ?? '');
    _receiverContactController = TextEditingController(text: widget.proof.receiverContact ?? '');
  }

  @override
  void dispose() {
    _amountController.dispose();
    _receiverNameController.dispose();
    _receiverContactController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final file = await ImagePicker().pickImage(source: source, imageQuality: 85);
      if (file != null) setState(() => _pickedImage = File(file.path));
    } catch (_) {
      AppToast.error('Could not open ${source == ImageSource.camera ? 'camera' : 'gallery'}.');
    }
  }

  Future<void> _submit() async {
    if (_isSaving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSaving = true);
    try {
      final controller = Get.find<UploadProofController>();
      final updated = await controller.updateProof(
        proofId: widget.proof.id!,
        fields: {
          'amount': _amountController.text.trim(),
          'receiver_name': _receiverNameController.text.trim(),
          'receiver_contact': _receiverContactController.text.trim(),
        },
        imagePath: _pickedImage?.path,
      );

      if (updated != null) {
        AppToast.success('Payment proof updated successfully');
        Get.back();
      } else {
        AppToast.error('Failed to update proof. Please try again.');
      }
    } catch (e) {
      // A 409 here means staff started processing while this form was
      // open -- nothing left to save, so just surface why and back out.
      AppToast.error(e.toString().replaceFirst('Exception: ', ''));
      Get.back();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleIconButton(icon: Icons.chevron_left, onPressed: () => Get.back()),
                    const SizedBox(width: 12),
                    const Text('Edit payment proof', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 20),
                _buildImagePicker(context),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Amount', border: OutlineInputBorder()),
                  validator: (value) {
                    final amount = double.tryParse(value?.trim() ?? '');
                    if (amount == null || amount <= 0) return 'Enter a valid amount';
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _receiverNameController,
                  decoration: const InputDecoration(labelText: 'Receiver name', border: OutlineInputBorder()),
                  validator: (value) => (value == null || value.trim().isEmpty) ? 'Receiver name is required' : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _receiverContactController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Receiver contact', border: OutlineInputBorder()),
                  validator: (value) => (value == null || value.trim().isEmpty) ? 'Receiver contact is required' : null,
                ),
                const SizedBox(height: 28),
                PrimaryButton(
                  label: 'Save changes',
                  isLoading: _isSaving,
                  onPressed: _isSaving ? null : _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildImagePicker(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Payment screenshot', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: _pickedImage != null
              ? Image.file(_pickedImage!, height: 180, width: double.infinity, fit: BoxFit.cover)
              : Image.network(
                  widget.proof.fullImageUrl,
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    height: 180,
                    color: AppColors.backgroundFor(context),
                    alignment: Alignment.center,
                    child: Icon(Icons.broken_image_outlined, color: AppColors.textSecondaryFor(context), size: 36),
                  ),
                ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _pickImage(ImageSource.camera),
                icon: const Icon(Icons.camera_alt_outlined),
                label: const Text('Camera'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _pickImage(ImageSource.gallery),
                icon: const Icon(Icons.image_outlined),
                label: const Text('Gallery'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
