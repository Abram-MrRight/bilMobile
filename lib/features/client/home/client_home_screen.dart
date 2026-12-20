import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:get/get.dart';

import 'package:bilSend/core/network/api_repository.dart';
import 'package:bilSend/core/routing/app_pages.dart';
import 'package:bilSend/core/theme/app_colors.dart';
import 'package:bilSend/common/widgets/announcement_banner.dart';
import 'package:bilSend/common/widgets/app_avatar.dart';
import 'package:bilSend/common/widgets/app_drawer.dart';
import 'package:bilSend/common/widgets/bottom_nav_bar.dart';
import 'package:bilSend/common/widgets/circle_icon_button.dart';
import 'package:bilSend/common/widgets/status_chip.dart';
import 'package:bilSend/core/utils/currency_formatter.dart';
import 'package:bilSend/features/admin/news/announcement_controller.dart';
import 'package:bilSend/features/client/notifications/notifications_controller.dart';
import 'package:bilSend/features/client/receivers/receivers_service.dart';
import 'package:bilSend/features/client/upload_proofs/proofs_controller.dart';
import 'package:bilSend/data/models/receiver.dart';
import 'client_home_controller.dart';

class ClientHomeScreen extends StatefulWidget {
  const ClientHomeScreen({super.key});

  @override
  State<ClientHomeScreen> createState() => _ClientHomeScreenState();
}

class _ClientHomeScreenState extends State<ClientHomeScreen> {
  final ClientHomeController controller =
      Get.put(ClientHomeController(apiRepository: Get.find<ApiRepository>()));
  final AnnouncementController announcementController = Get.find<AnnouncementController>();
  final NotificationsController notificationsController =
      Get.find<NotificationsController>();
  final ReceiversService receiversService = ReceiversService();
  final ScrollController _scrollController = ScrollController();

  bool _fabVisible = true;
  List<Receiver> _sendAgainReceivers = [];

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadSendAgainReceivers();
  }

  /// Loaded once into state instead of being fetched inline inside build()
  /// — a FutureBuilder created fresh on every rebuild (e.g. every time
  /// scrolling toggles the FAB's visibility and calls setState) would
  /// restart this fetch and flash back to empty each time, making saved
  /// receivers appear to "disappear" while scrolling.
  Future<void> _loadSendAgainReceivers() async {
    final cached = await receiversService.getCached();
    if (!mounted) return;
    if (cached.isNotEmpty) setState(() => _sendAgainReceivers = cached.take(4).toList());

    try {
      final fresh = await receiversService.getRecent(limit: 4);
      if (!mounted) return;
      setState(() => _sendAgainReceivers = fresh);
    } catch (_) {
      // Keep showing whatever cache we already have.
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    final direction = _scrollController.position.userScrollDirection;
    if (direction == ScrollDirection.reverse && _fabVisible) {
      setState(() => _fabVisible = false);
    } else if (direction == ScrollDirection.forward && !_fabVisible) {
      setState(() => _fabVisible = true);
    }
  }

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            await controller.loadTransactions(forceRefresh: true);
            await announcementController.fetchAnnouncements();
            await notificationsController.load();
            await _loadSendAgainReceivers();
          },
          child: ListView(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
            children: [
              _buildHeader(),
              const SizedBox(height: 20),
              const AnnouncementBanner(),
              const SizedBox(height: 20),
              _buildSendMoneyButton(),
              const SizedBox(height: 24),
              _buildSendAgainRow(),
              const SizedBox(height: 24),
              _buildRecentSection(),
            ],
          ),
        ),
      ),
      floatingActionButton: AnimatedSlide(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
        offset: _fabVisible ? Offset.zero : const Offset(0, 2),
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 200),
          opacity: _fabVisible ? 1 : 0,
          child: Obx(() => FloatingActionButton(
                heroTag: 'home_whatsapp_fab',
                backgroundColor: const Color(0xFF25D366),
                onPressed: controller.isLoading.value ? null : () => controller.launchWhatsAppDynamic(),
                child: controller.isLoading.value
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                      )
                    : const Icon(Icons.chat, color: Colors.white),
              )),
        ),
      ),
      bottomNavigationBar: ClientBottomNavBar(
        currentIndex: 0,
        onTap: (index) {
          if (index == 0) return;
          if (index == 1) {
            Get.offNamed(Routes.ACTIVITY);
          } else {
            Get.offNamed(Routes.PROFILE);
          }
        },
      ),
      drawer: const AppDrawer(),
    );
  }

  Widget _buildHeader() {
    return Obx(() {
      final name = controller.currentUserName.value;
      return Row(
        children: [
          Builder(
            builder: (context) => CircleIconButton(
              icon: Icons.menu,
              onPressed: () => Scaffold.of(context).openDrawer(),
            ),
          ),
          const SizedBox(width: 10),
          AppAvatar(name: name.isNotEmpty ? name : 'A', imageUrl: controller.profileImage.value, radius: 26),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _greeting,
                  style: TextStyle(fontSize: 14, color: AppColors.textSecondaryFor(context)),
                ),
                Text(
                  name.isNotEmpty ? name.split(' ').first : 'there',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimaryFor(context),
                  ),
                ),
              ],
            ),
          ),
          Obx(() {
            final unread = notificationsController.unreadCount;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                CircleIconButton(
                  icon: Icons.notifications_none,
                  onPressed: () => Get.toNamed(Routes.NOTIFICATIONS),
                ),
                if (unread > 0)
                  Positioned(
                    right: 2,
                    top: 2,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                      constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                      child: Text(
                        '$unread',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
              ],
            );
          }),
        ],
      );
    });
  }

  Widget _buildSendMoneyButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () => Get.toNamed(Routes.SEND_RECEIVER),
        icon: const Icon(Icons.send),
        label: const Text('Send payment proof', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 18),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
          elevation: 0,
        ),
      ),
    );
  }

  Widget _buildSendAgainRow() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Send again',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimaryFor(context)),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 86,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              ..._sendAgainReceivers.map((r) => Padding(
                    padding: const EdgeInsets.only(right: 16),
                    child: _ReceiverCircle(
                      label: r.name.split(' ').first,
                      child: AppAvatar(name: r.name, colorSeed: r.colorSeed, radius: 28),
                      onTap: () => Get.toNamed(Routes.SEND_RECEIVER, arguments: {'receiverId': r.id}),
                    ),
                  )),
              _ReceiverCircle(
                label: 'New',
                onTap: () => Get.toNamed(Routes.SEND_RECEIVER),
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFCBD5E1), style: BorderStyle.solid, width: 1.4),
                  ),
                  child: Icon(Icons.add, color: AppColors.textSecondaryFor(context)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRecentSection() {
    final uploadProofController = Get.find<UploadProofController>();
    return Obx(() {
      final transactions = controller.transactions;
      final proofs = uploadProofController.proofs;

      final latestTransaction = transactions.isNotEmpty ? transactions.first : null;
      final latestProof = proofs.isNotEmpty ? proofs.first : null;

      // transactions only exist once staff confirm a proof, so without this
      // comparison a just-submitted (still-pending) proof would never show
      // here — this screen would keep showing the last completed transfer
      // until the new one was confirmed too.
      final showProof = latestProof != null &&
          (latestTransaction == null ||
              (latestProof.createdAt?.isAfter(latestTransaction.confirmedAt) ?? false));

      final hasAny = latestTransaction != null || latestProof != null;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Recent',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimaryFor(context)),
          ),
          const SizedBox(height: 12),
          if (!hasAny)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text('No transactions yet', style: TextStyle(color: AppColors.textSecondaryFor(context))),
            )
          else
            InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => showProof
                  ? Get.toNamed(Routes.TRANSACTION_DETAIL, arguments: {'proofId': latestProof!.id})
                  : Get.toNamed(Routes.RECEIPT, arguments: {'transactionId': latestTransaction!.id}),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    AppAvatar(
                      name: showProof ? (latestProof!.receiverName ?? '') : latestTransaction!.receiverName,
                      radius: 22,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            showProof ? (latestProof!.receiverName ?? '') : latestTransaction!.receiverName,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                          if (showProof)
                            StatusChip(status: latestProof!.status.value.isEmpty ? 'pending' : latestProof.status.value)
                          else
                            Text(
                              'Delivered · ${_formatDate(latestTransaction!.confirmedAt)}',
                              style: const TextStyle(color: AppColors.statusMoneyReceived, fontSize: 13),
                            ),
                        ],
                      ),
                    ),
                    Text(
                      showProof
                          ? '${latestProof!.currency} ${formatAmount(latestProof.amount)}'
                          : '${latestTransaction!.currency} ${formatAmount(latestTransaction.amount)}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.chevron_right, color: AppColors.textSecondaryFor(context)),
                  ],
                ),
              ),
            ),
        ],
      );
    });
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${date.day} ${months[date.month - 1]}';
  }

}

class _ReceiverCircle extends StatelessWidget {
  final Widget child;
  final String label;
  final VoidCallback onTap;

  const _ReceiverCircle({required this.child, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        children: [
          child,
          const SizedBox(height: 6),
          Text(label, style: TextStyle(fontSize: 12, color: AppColors.textSecondaryFor(context))),
        ],
      ),
    );
  }
}
