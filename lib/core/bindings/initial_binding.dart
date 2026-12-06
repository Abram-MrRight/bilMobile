import 'package:get/get.dart';

import '../../features/admin/inbox/admin_proofs_controller.dart';
import '../../features/admin/news/announcement_controller.dart';
import '../../features/admin/transactions/admin_transactions_controller.dart';
import '../../features/client/upload_proofs/proof_badge_service.dart';
import '../../features/client/upload_proofs/proofs_controller.dart';
import '../../features/client/notifications/notifications_controller.dart';
import '../../core/network/api_repository.dart';


class InitialBinding extends Bindings {
  @override
  void dependencies() {
    Get.put<ApiRepository>(ApiRepository(), permanent: true);
    Get.put(ProofBadgeService(), permanent: true);
    Get.put(AdminProofsController(apiRepository: Get.find()), permanent: true);
    Get.put(AdminTransactionsController(), permanent: true);
    Get.put(UploadProofController(apiRepository: Get.find()), permanent: true);
    Get.put(AnnouncementController(apiRepository: Get.find()), permanent: true);
    Get.put(NotificationsController(apiRepository: Get.find()), permanent: true);
  }
}
