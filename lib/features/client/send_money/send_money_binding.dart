import 'package:get/get.dart';
import 'package:bilSend/features/client/upload_proofs/proofs_controller.dart';
import 'send_money_controller.dart';

class SendMoneyBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(
      SendMoneyController(uploadProofController: Get.find<UploadProofController>()),
    );
  }
}
