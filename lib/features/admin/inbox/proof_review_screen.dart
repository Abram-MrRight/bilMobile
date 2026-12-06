import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:bilSend/core/theme/app_colors.dart';
import 'package:bilSend/common/widgets/circle_icon_button.dart';
import 'package:bilSend/common/widgets/confirm_dialog.dart';
import 'package:bilSend/common/widgets/primary_button.dart';
import 'package:bilSend/common/widgets/zoomable_image_viewer.dart';
import 'package:bilSend/data/models/upload_proof_model.dart';
import 'package:bilSend/core/utils/currency_formatter.dart';
import 'admin_proofs_controller.dart';

/// The next status this proof can move to, and the label for the button
/// that triggers it. Returns null once the proof is fully delivered.
({String status, String label})? _nextAction(String currentStatus) {
  switch (currentStatus) {
    case '':
    case 'pending':
      return (status: 'money_received', label: 'Mark money received');
    case 'money_received':
      return (status: 'receiver_contacted', label: 'Mark receiver contacted');
    case 'receiver_contacted':
      return (status: 'money_delivered', label: 'Mark delivered');
    case 'money_delivered':
    case 'rejected':
      return null;
    default:
      return null;
  }
}

class ProofReviewScreen extends StatefulWidget {
  const ProofReviewScreen({super.key});

  @override
  State<ProofReviewScreen> createState() => _ProofReviewScreenState();
}

class _ProofReviewScreenState extends State<ProofReviewScreen> {
  final TextEditingController _noteController = TextEditingController();
  bool _submitting = false;

  // Proof images are served via presigned R2 URLs that get freshly re-signed
  // on every API fetch. The background auto-refresh (every 8s) was making
  // this reactive screen rebuild with a *different* URL for the same file,
  // so Image.network treated it as a new image and reloaded/flickered.
  // Freezing the first URL we see avoids that without needing a backend change.
  String? _imageUrl;

  String _timeAgo(DateTime? date) {
    if (date == null) return '';
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours} hr ago';
    return '${diff.inDays} d ago';
  }

  Future<void> _submit(AdminProofsController controller, Proof proof, String status) async {
    setState(() => _submitting = true);
    final error = await controller.updateProofStatus(
      proofId: proof.id!,
      status: status,
      statusNote: _noteController.text.trim().isEmpty ? null : _noteController.text.trim(),
    );
    setState(() => _submitting = false);

    if (error == null) {
      Get.back();
    } else {
      Get.rawSnackbar(
        message: error,
        backgroundColor: Colors.red,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AdminProofsController>();
    final args = Get.arguments as Map? ?? {};
    final proofId = args['proofId'] as int?;

    return Obx(() {
      final proof = controller.allProofs.firstWhereOrNull((p) => p.id == proofId);

      if (proof == null) {
        return const Scaffold(body: Center(child: Text('Proof not found')));
      }

      if (proof.imageUrl != null && proof.imageUrl!.isNotEmpty) {
        _imageUrl ??= proof.fullImageUrl;
      }

      final next = _nextAction(proof.status.value);

      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Row(
                  children: [
                    CircleIconButton(icon: Icons.chevron_left, onPressed: () => Get.back()),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(proof.senderName ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          Text('BS-${proof.id} · uploaded ${_timeAgo(proof.createdAt)}',
                              style: TextStyle(color: AppColors.textSecondaryFor(context), fontSize: 12)),
                        ],
                      ),
                    ),
                    Icon(Icons.chat_bubble_outline, color: AppColors.textSecondaryFor(context)),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GestureDetector(
                        onTap: _imageUrl != null
                            ? () => ZoomableImageViewer.open(context, _imageUrl!,
                                heroTag: 'admin-proof-image-${proof.id}')
                            : null,
                        child: Hero(
                          tag: 'admin-proof-image-${proof.id}',
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: AspectRatio(
                              aspectRatio: 1.4,
                              child: _imageUrl != null
                                  ? Image.network(_imageUrl!, fit: BoxFit.cover)
                                  : Container(
                                      color: AppColors.primaryDark,
                                      child: const Center(
                                          child: Icon(Icons.image_outlined, color: Colors.white54, size: 48)),
                                    ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(16)),
                        child: Column(
                          children: [
                            _detailRow(context, 'Amount claimed', '${proof.currency} ${formatAmount(proof.amount)}'),
                            if (proof.chargeAmount != null)
                              _detailRow(context, 'Charge', '${proof.currency} ${formatAmount(proof.chargeAmount)}'),
                            if (proof.netAmount != null)
                              _detailRow(context, 'Receiver gets', '${proof.currency} ${formatAmount(proof.netAmount)}'),
                            const Divider(height: 24),
                            _detailRow(context, 'Sender phone', proof.senderPhone ?? '-', isLink: true),
                            _detailRow(context, 'Sender email', proof.senderEmail ?? '-'),
                            const Divider(height: 24),
                            _detailRow(context, 'Receiver', proof.receiverName ?? '-'),
                            _detailRow(context, 'Receiver phone', proof.receiverContact ?? '-', isLink: true),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Text('Now: ', style: TextStyle(color: AppColors.textSecondaryFor(context))),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.statusColorFor(proof.status.value).withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              proof.status.value.isEmpty ? 'Pending' : proof.status.value,
                              style: TextStyle(color: AppColors.statusColorFor(proof.status.value), fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text('Note to ${proof.senderName ?? 'sender'} (optional)',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _noteController,
                        maxLines: 2,
                        decoration: InputDecoration(
                          hintText: 'e.g. Payment confirmed, calling receiver now',
                          filled: true,
                          fillColor: Theme.of(context).cardColor,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: next == null
                    ? Center(
                        child: Text(
                          proof.status.value == 'rejected'
                              ? 'Rejected — no further action needed'
                              : 'Delivered — no further action needed',
                          style: TextStyle(color: AppColors.textSecondaryFor(context)),
                        ),
                      )
                    : Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _submitting
                                  ? null
                                  : () async {
                                      final confirmed = await showConfirmDialog(
                                        title: 'Reject this proof?',
                                        message: 'The sender will be able to see this proof was rejected'
                                            '${_noteController.text.trim().isEmpty ? '.' : ', along with your note.'}',
                                        confirmLabel: 'Reject',
                                        isDestructive: true,
                                      );
                                      if (confirmed) {
                                        await _submit(controller, proof, 'rejected');
                                      }
                                    },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.red,
                                side: const BorderSide(color: Colors.red),
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
                              ),
                              child: const Text('Reject', style: TextStyle(fontWeight: FontWeight.bold)),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: PrimaryButton(
                              label: next.label,
                              isLoading: _submitting,
                              onPressed: () => _submit(controller, proof, next.status),
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _detailRow(BuildContext context, String label, String value, {bool isLink = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: AppColors.textSecondaryFor(context))),
          Text(value, style: TextStyle(fontWeight: FontWeight.w600, color: isLink ? AppColors.primary : AppColors.textPrimaryFor(context))),
        ],
      ),
    );
  }
}
