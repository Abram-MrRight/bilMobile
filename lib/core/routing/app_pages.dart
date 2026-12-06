import 'package:bilSend/features/admin/inbox/admin_proofs.dart';
import 'package:bilSend/features/auth/login/login_binding.dart';
import 'package:bilSend/features/auth/login/login_screen.dart';
import 'package:bilSend/features/auth/register/register_binding.dart';
import 'package:bilSend/features/auth/register/register_screen.dart';
import 'package:bilSend/features/splash/splash_binding.dart';
import 'package:bilSend/features/splash/splash_screen.dart';
import 'package:get/get.dart';
import 'package:get/get_navigation/src/routes/get_route.dart';
import 'package:bilSend/features/admin/home/admin_home_binding.dart';
import 'package:bilSend/features/admin/news/announcements_screen.dart';
import 'package:bilSend/features/admin/profile/admin_profile_screen.dart';
import 'package:bilSend/features/admin/transactions/admin_transactions_screen.dart';
import 'package:bilSend/features/auth/otp/otp_screen.dart';
import 'package:bilSend/features/auth/login/login_otp_screen.dart';
import 'package:bilSend/features/client/home/client_home_binding.dart';
import 'package:bilSend/features/client/home/client_home_screen.dart';
import 'package:bilSend/features/client/profile/profile_screen.dart';
import 'package:bilSend/features/client/send_money/send_money_binding.dart';
import 'package:bilSend/features/client/send_money/send_receiver_screen.dart';
import 'package:bilSend/features/client/send_money/send_proof_screen.dart';
import 'package:bilSend/features/client/transaction/transaction_detail_controller.dart';
import 'package:bilSend/features/client/transaction/transaction_detail_screen.dart';
import 'package:bilSend/features/client/transaction/activity_screen.dart';
import 'package:bilSend/features/client/transaction/receipt_screen.dart';
import 'package:bilSend/features/client/notifications/notifications_screen.dart';
import 'package:bilSend/features/client/upload_proofs/proofs_controller.dart';
part 'app_routes.dart';

class AppPages {
  static final List<GetPage> routes = [
    GetPage(
      name: Routes.SPLASH,
      page: () => SplashScreen(title: 'Splash'),
      binding: SplashBinding(),
    ),
    GetPage(name: Routes.CLIENTHOMESCEEN, page: () => ClientHomeScreen(), binding: ClientHomeBinding()),

    GetPage(
      name: Routes.LOGIN,
      page: () => LoginScreen(title: 'Login'),
      binding: LoginBinding(),
    ),
    GetPage(
      name: Routes.REGISTER,
      page: () => RegisterScreen(),
      binding: RegisterBinding(),
    ),
    //admin
    GetPage(
      name: Routes.ADMININBOX,
      page: () => const AdminInboxScreen(),
      binding: AdminHomeBinding(),
    ),
    GetPage(
      name: Routes.ADMINPROOFREVIEW,
      page: () => const ProofReviewScreen(),
    ),
    GetPage(
      name: Routes.ADMINNEWS,
      page: () => const AdminNewsScreen(),
    ),
    GetPage(
      name: Routes.ADMINTRANSACTIONS,
      page: () => const AdminTransactionsScreen(),
    ),
    GetPage(
      name: Routes.ADMINPROFILE,
      page: () => const AdminProfileScreen(),
    ),

    GetPage(
      name: Routes.PROFILE,
      page: () => UserProfileScreen(),
    ),
    GetPage(
      name: Routes.SEND_RECEIVER,
      page: () => const SendReceiverScreen(),
      binding: SendMoneyBinding(),
    ),
    GetPage(
      name: Routes.SEND_PROOF,
      page: () => const SendProofScreen(),
    ),
    GetPage(
      name: Routes.TRANSACTION_DETAIL,
      page: () => const TransactionDetailScreen(),
      binding: BindingsBuilder(() {
        final args = Get.arguments as Map? ?? {};
        Get.put(TransactionDetailController(
          proofId: args['proofId'] as int,
          apiRepository: Get.find(),
          uploadProofController: Get.find<UploadProofController>(),
        ));
      }),
    ),
    GetPage(
      name: Routes.ACTIVITY,
      page: () => const ActivityScreen(),
    ),
    GetPage(
      name: Routes.RECEIPT,
      page: () => const ReceiptScreen(),
    ),
    GetPage(
      name: Routes.NOTIFICATIONS,
      page: () => const NotificationsScreen(),
    ),
    GetPage(
      name: Routes.OTP,
      page: () => OtpScreen(),
    ),
    GetPage(
      name: Routes.LOGIN_OTP,
      page: () => const LoginOtpScreen(),
    ),

  ];
}
