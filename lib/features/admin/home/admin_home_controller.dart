import 'dart:async';
import 'package:get/get.dart';
import 'package:logger/logger.dart';
import '../../../data/database/database_helper.dart';
import '../../../data/models/transaction_model.dart';
import '../../../data/models/upload_proof_model.dart';
import '../../../core/network/api_constants.dart';
import '../../../core/network/api_repository.dart';
import '../../../core/storage/storage_service.dart';
import 'package:bilSend/features/client/upload_proofs/proof_badge_service.dart';
  class AdminHomeController extends GetxController {
    final ApiRepository apiRepository;
    final Logger logger = Logger();

    AdminHomeController({required this.apiRepository});

    final RxBool isLoading = false.obs;
    final RxString errorMessage = ''.obs;
    final RxString currentUserName = ''.obs;
    final RxInt currentUserId = 0.obs;
    final RxBool isSyncing = false.obs;

    // In AdminHomeController
    final RxList<TransactionModel> transactions = <TransactionModel>[].obs;
    final RxList<Proof> proofs = <Proof>[].obs;
    final RxInt activeUsersCount = 0.obs;
    final RxInt proofUpdateCount = 0.obs;


    final RxString searchQuery = ''.obs;

    final RxInt unreadAdminProofs = 0.obs;
    RxString profileImage = ''.obs;
    final ProofBadgeService badgeService = Get.find<ProofBadgeService>();
    Timer? _pollingTimer;


    @override
    void onInit() {
      super.onInit();
      _initializeUserData();

      loadTransactions(forceRefresh: true);

      // Poll proofs every 60s
      _pollingTimer = Timer.periodic(const Duration(seconds: 60), (_) async {
        await refreshUnreadProofsCount();
        await loadTransactions(forceRefresh: true);
      });
    }


    @override
    void onClose() {
      _pollingTimer?.cancel();
      super.onClose();
    }

    Future<void> _initializeUserData() async {
      await loadUserDetails();
    }

    Future<void> loadUserDetails() async {
      try {
        final userDetails = await StorageService.getUserDetails();

        if (userDetails != null) {
          currentUserName.value = userDetails['fullname'] ?? userDetails['name'] ?? '';
          currentUserId.value = userDetails['id'] as int? ?? 0;

          if (currentUserName.isEmpty) {
            logger.w('Fullname exists but is empty in user details', error: {
              'userDetails': userDetails
            });
          } else {
            logger.i('Loaded current user name: ${currentUserName.value}');
          }
          logger.i('Loaded current user ID: ${currentUserId.value}');
        } else {
          logger.w('No user details found in storage');
        }
      } catch (e) {
        // logger.e('Failed to load user full name or ID: $e');
        currentUserName.value = '';
        currentUserId.value = 0;
      }
    }
    Future<void> loadTransactions({bool forceRefresh = false}) async {
      try {
        isLoading.value = true;

        final data = await apiRepository.getTransactions(
          forceRefresh: forceRefresh,
        );

        transactions.assignAll(data);
        transactions.refresh(); // IMPORTANT

      } catch (e) {
        logger.e("Failed to load transactions: $e");
      } finally {
        isLoading.value = false;
      }
    }

    Future<void> refreshUnreadProofsCount() async {
      try {
        final count = await DatabaseHelper().getUnreadProofsCountAdmin();
        if (unreadAdminProofs.value != count) {
          unreadAdminProofs.value = count;
        }
        // ✅ Refresh the badge service too
        await badgeService.refresh();
      } catch (e) {
        // logger.e('Failed to load unread proofs count: $e');
        unreadAdminProofs.value = 0;
      }
    }

    Future<void> markProofAsRead(Proof proof) async {
      proof.isRead.value = true;
      proof.isNewForAdmin.value = false;

      await DatabaseHelper().insertProofList(proof as List<Proof>);

      if (Get.isRegistered<ProofBadgeService>()) {
        Get.find<ProofBadgeService>().refresh();
      }
    }

    Future<void> logout() async {
      errorMessage.value = '';

      try {
        await apiRepository.logoutUser();
      } catch (e) {
        // Best-effort: the server-side call can fail (offline, unreachable
        // backend, expired token). The user must still be able to log out
        // locally regardless of network state.
      }

      await StorageService.clearAll();
      final dbHelper = DatabaseHelper();
      await dbHelper.clearProofs();
      await dbHelper.clearAuthUsers();
      await dbHelper.clearAuthData();
      await dbHelper.clearProofSteps();
      await dbHelper.clearCompanyInfo();
      await dbHelper.clearAgents();

      Get.offAllNamed('/login');
    }

    Future<void> reloadCurrentUser() async {
      try {
        final userDetails = await StorageService.getUserDetails();
        if (userDetails != null) {
          currentUserName.value = userDetails['fullname'] ?? userDetails['name'] ?? '';
          currentUserId.value = userDetails['id'] as int? ?? 0;
          profileImage.value = ApiConstants.getFullMediaUrl(
            userDetails['profile_image'] as String?,
            defaultPath: 'media/profile_images/default_avatar.png',
          );
        } else {
          currentUserName.value = '';
          currentUserId.value = 0;
          profileImage.value = '';
        }
        logger.i('Reloaded current user: ${currentUserName.value}');
      } catch (e) {
        logger.e('Failed to reload user: $e');
      }
    }


  }