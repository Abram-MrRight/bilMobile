import 'package:get/get.dart';
import 'package:bilSend/core/network/api_repository.dart';
import 'package:bilSend/data/database/database_helper.dart';
import 'package:bilSend/data/models/status_update.dart';
import 'package:bilSend/data/models/upload_proof_model.dart';
import 'package:bilSend/features/client/upload_proofs/proofs_controller.dart';

class TransactionDetailController extends GetxController {
  final int proofId;
  final ApiRepository apiRepository;
  final UploadProofController uploadProofController;

  TransactionDetailController({
    required this.proofId,
    required this.apiRepository,
    required this.uploadProofController,
  });

  final Rx<Proof?> proof = Rx<Proof?>(null);
  final RxList<StatusUpdate> updates = <StatusUpdate>[].obs;
  final RxBool isLoading = true.obs;
  final RxBool isLoadingUpdates = false.obs;
  final RxBool wasDelivered = false.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    isLoading.value = true;

    // The proof itself is already cached locally, so resolve it — and show
    // the screen — immediately rather than blocking on the network call
    // below, which is what was making this screen feel slow to open.
    final found = uploadProofController.proofs.firstWhereOrNull((p) => p.id == proofId);
    proof.value = found;

    if (found == null) {
      // The backend deletes a proof once it reaches money_delivered —
      // treat a missing proof as "delivered" and let the screen redirect
      // to the Receipt view instead.
      wasDelivered.value = true;
    }

    isLoading.value = false;

    isLoadingUpdates.value = true;
    try {
      final raw = await apiRepository.fetchProofUpdates();
      updates.assignAll(
        raw
            .map((json) => StatusUpdate.fromJson(json))
            .where((u) => u.proofId == proofId)
            .toList()
          ..sort((a, b) => (b.createdAt ?? DateTime.now()).compareTo(a.createdAt ?? DateTime.now())),
      );
    } catch (_) {
      // Offline — show whatever we have locally.
    } finally {
      isLoadingUpdates.value = false;
    }
  }

  /// Best-effort match for the transaction that replaced this proof once
  /// delivered (there is no direct proof->transaction id link in the
  /// current backend contract).
  Future<int?> findDeliveredTransactionId() async {
    final transactions = await DatabaseHelper().getAllTransactions();
    if (transactions.isEmpty) return null;
    return transactions.first.id;
  }
}
