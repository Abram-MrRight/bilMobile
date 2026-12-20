import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:get/get_rx/src/rx_types/rx_types.dart';
import 'package:get/get_state_manager/src/simple/get_controllers.dart';
import 'package:logger/logger.dart';

import '../../../data/models/auth_user.dart';
import '../../../core/routing/app_pages.dart';
import '../../../core/network/api_repository.dart';
import 'package:bilSend/features/admin/home/admin_home_controller.dart';

class LoginController extends GetxController {
  final ApiRepository apiRepository;
  final logger = Logger();

  LoginController({required this.apiRepository});

  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;

  /// Login with email & password
  Future<void> loginUser(String email, String password, {String turnstileToken = ''}) async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      final response = await apiRepository.loginUser(
        email: email,
        password: password,
        turnstileToken: turnstileToken,
      );

      if (response['success'] == true) {
        if (response['otp_required'] == true) {
          Get.toNamed(Routes.LOGIN_OTP, arguments: {
            'email': response['email']?.toString() ?? email,
            'password': password,
          });
          return;
        }

        final user = response['user'] as AuthUser?;

        if (user != null) {
          // ApiRepository.loginUser already persisted the user/tokens to
          // StorageService and the local SQLite cache.

          if (Get.isRegistered<AdminHomeController>()) {
            await Get.find<AdminHomeController>().reloadCurrentUser();
          }

          final role = user.role ?? 'client';
          if (role == 'staff') {
            Get.offAllNamed(Routes.ADMININBOX);
          } else {
            Get.offAllNamed(Routes.CLIENTHOMESCEEN);
          }
        } else {
          errorMessage.value = 'Invalid response from server';
          _showSnackBar('Login Failed', errorMessage.value);
        }
      } else {
        final message = response['message']?.toString() ?? 'Login failed';
        errorMessage.value = message;
        _showSnackBar('Login Failed', message);
      }
    } catch (e) {

      errorMessage.value = 'An unexpected error occurred. Please try again.';
      _showSnackBar('Error', errorMessage.value);
    } finally {
      isLoading.value = false;
    }
  }

  void _showSnackBar(String title, String message) {
    Get.snackbar(
      title,
      message,
      backgroundColor: Colors.red,
      colorText: Colors.white,
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(seconds: 4),
    );
  }
}