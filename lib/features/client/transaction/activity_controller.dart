import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get/get.dart';
import 'package:bilSend/features/client/home/client_home_controller.dart';
import 'package:bilSend/features/client/upload_proofs/proofs_controller.dart';

class ActivityController extends GetxController {
  final UploadProofController uploadProofController;
  final ClientHomeController clientHomeController;

  ActivityController({
    required this.uploadProofController,
    required this.clientHomeController,
  });

  final RxBool isOffline = false.obs;
  final RxInt tabIndex = 0.obs; // 0 = in progress, 1 = completed

  @override
  void onInit() {
    super.onInit();
    _checkConnectivity();
    Connectivity().onConnectivityChanged.listen((result) {
      isOffline.value = result.contains(ConnectivityResult.none);
    });
  }

  Future<void> _checkConnectivity() async {
    final result = await Connectivity().checkConnectivity();
    isOffline.value = result.contains(ConnectivityResult.none);
  }

  int get inProgressCount => uploadProofController.proofs
      .where((p) => p.status.value != 'money_delivered' && p.status.value != 'rejected')
      .length;
}
