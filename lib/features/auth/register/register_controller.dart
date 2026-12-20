import 'package:bilSend/core/routing/app_pages.dart';
import 'package:bilSend/core/network/api_repository.dart';
import 'package:bilSend/common/widgets/app_toast.dart';
import 'package:get/get.dart';

class RegisterController extends GetxController {
  final ApiRepository apiRepository;

  RegisterController({required this.apiRepository});

  final RxBool isLoading = false.obs;

  Future<bool> registerUser({
    String? fullname,
    String? email,
    String? phoneNumber,
    required String password,
    required String confirmPassword,
    String? location,
    String turnstileToken = '',
  }) async {
    try {
      isLoading.value = true;

      final response = await apiRepository.registerUser(
        fullname: fullname,
        email: email,
        phoneNumber: phoneNumber,
        password: password,
        confirmPassword: confirmPassword,
        location: location,
        turnstileToken: turnstileToken,
      );

      if (response['success'] == true) {
        AppToast.success(response['message'] ?? 'User registered successfully');
        return true;
      } else {
        throw Exception(response['message'] ?? 'Registration failed');
      }
    } catch (e) {
      AppToast.error(e.toString().replaceAll('Exception:', '').trim());
      return false;
    } finally {
      isLoading.value = false;
    }
  }
}
