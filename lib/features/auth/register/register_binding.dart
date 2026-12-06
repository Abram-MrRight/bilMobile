import 'package:bilSend/features/auth/register/register_controller.dart';
import 'package:bilSend/core/network/api_repository.dart';
import 'package:get/get.dart';

class RegisterBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<RegisterController>(
      () => RegisterController(apiRepository: Get.find<ApiRepository>()),
    );
  }
}
