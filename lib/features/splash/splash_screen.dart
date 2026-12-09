import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lottie/lottie.dart';

import 'package:bilSend/core/routing/app_pages.dart';
import 'package:bilSend/core/network/dio_client.dart';
import 'package:bilSend/core/storage/storage_service.dart';
import 'package:bilSend/data/database/database_helper.dart';

class SplashScreen extends StatefulWidget {
  final String title;

  const SplashScreen({required this.title, Key? key}) : super(key: key);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late Animation<double> fadeAnimation;
  late AnimationController animationController;

  @override
  void initState() {
    super.initState();

    animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: animationController, curve: Curves.easeIn),
    );

    animationController.forward();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    // Keep the brand moment on screen for a short, consistent beat while we
    // check whether the user already has a session.
    final results = await Future.wait([
      StorageService.isUserAuthenticated(),
      Future.delayed(const Duration(seconds: 2)),
    ]);
    final isAuthenticated = results[0] as bool;

    if (!mounted) return;

    if (!isAuthenticated) {
      Get.offNamed(Routes.LOGIN);
      return;
    }

    // A cached session only proves a token was saved at some point — it may
    // belong to a different backend (e.g. local-dev testing) or have been
    // revoked server-side. Confirm it still holds before trusting it, but
    // cap the wait: the client's default timeouts run up to 2 minutes, and
    // this check shouldn't make app startup hang that long on a slow or
    // flaky connection. A timeout is inconclusive (not "invalid"), so give
    // the cached session the benefit of the doubt rather than logging out.
    String? refreshedToken;
    bool timedOut = false;
    try {
      refreshedToken = await DioClient.refreshAccessToken().timeout(const Duration(seconds: 6));
    } on TimeoutException {
      timedOut = true;
    }
    if (!mounted) return;

    if (!timedOut && refreshedToken == null) {
      await StorageService.clearAll();
      final dbHelper = DatabaseHelper();
      await dbHelper.clearProofs();
      await dbHelper.clearAuthUsers();
      await dbHelper.clearAuthData();
      await dbHelper.clearProofSteps();
      await dbHelper.clearCompanyInfo();
      await dbHelper.clearAgents();
      if (!mounted) return;
      Get.offNamed(Routes.LOGIN);
      return;
    }

    final user = await StorageService.getUserDetails();
    final role = user?['role']?.toString();
    Get.offNamed(role == 'staff' ? Routes.ADMININBOX : Routes.CLIENTHOMESCEEN);
  }

  @override
  void dispose() {
    animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: AnimatedBuilder(
          animation: animationController,
          builder: (context, child) {
            return Column(
              children: [
                const Spacer(flex: 2),

                ///  BRAND NAME
                FadeTransition(
                  opacity: fadeAnimation,
                  child: Text(
                    'BilSend',
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                      color: Colors.teal.shade700,
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                ///  LOTTIE ANIMATION
                SizedBox(
                  height: 180,
                  width: 180,
                  child: Lottie.asset(
                    'assets/animations/businessRocket.json',
                    repeat: true,
                    fit: BoxFit.contain,
                  ),
                ),

                const SizedBox(height: 24),

                ///  TAGLINE
                FadeTransition(
                  opacity: fadeAnimation,
                  child: Text(
                    'Fast, secure money transfers',
                    style: TextStyle(
                      fontSize: 15,
                      color: Colors.grey.shade600,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),

                const Spacer(flex: 3),

                ///  COMPANY NAME
                FadeTransition(
                  opacity: fadeAnimation,
                  child: Text(
                    'Bior Investments LTD',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.green.shade600,
                    ),
                  ),
                ),

                const SizedBox(height: 20),
              ],
            );
          },
        ),
      ),
    );
  }
}
