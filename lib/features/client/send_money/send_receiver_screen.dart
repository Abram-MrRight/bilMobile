import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:bilSend/core/routing/app_pages.dart';
import 'package:bilSend/core/theme/app_colors.dart';
import 'package:bilSend/common/widgets/app_avatar.dart';
import 'package:bilSend/common/widgets/bottom_nav_bar.dart';
import 'package:bilSend/common/widgets/circle_icon_button.dart';
import 'package:bilSend/common/widgets/primary_button.dart';
import 'send_money_controller.dart';

class SendReceiverScreen extends StatelessWidget {
  const SendReceiverScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<SendMoneyController>();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Row(
                children: [
                  CircleIconButton(icon: Icons.close, onPressed: () => Get.back()),
                  const Spacer(),
                  Text('1 of 2', style: TextStyle(color: AppColors.textSecondaryFor(context))),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: LinearProgressIndicator(
                value: 0.5,
                minHeight: 4,
                backgroundColor: const Color(0xFFE2E8F0),
                valueColor: const AlwaysStoppedAnimation(AppColors.primary),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                child: Obx(() => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Who are you sending to?',
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 16),
                        ...controller.savedReceivers.map((receiver) {
                          final selected = !controller.isAddingNewReceiver.value &&
                              controller.selectedReceiver.value?.id == receiver.id;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _SelectableCard(
                              selected: selected,
                              onTap: () => controller.selectReceiver(receiver),
                              child: Row(
                                children: [
                                  AppAvatar(name: receiver.name, colorSeed: receiver.colorSeed),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(receiver.name,
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                                        Text(
                                          [if (receiver.city != null) receiver.city!, receiver.phone].join(' · '),
                                          style: TextStyle(color: AppColors.textSecondaryFor(context), fontSize: 13),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Radio<int>(
                                    value: receiver.id,
                                    groupValue: selected ? receiver.id : null,
                                    activeColor: AppColors.primary,
                                    onChanged: (_) => controller.selectReceiver(receiver),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                        if (controller.isAddingNewReceiver.value)
                          _buildNewReceiverForm(context, controller)
                        else
                          InkWell(
                            onTap: controller.startAddingNewReceiver,
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: const Color(0xFFCBD5E1)),
                              ),
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.add, color: AppColors.primary),
                                  SizedBox(width: 8),
                                  Text('Add a new receiver',
                                      style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ),
                          ),
                        const SizedBox(height: 28),
                        const Text(
                          'How much are you sending?',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 12),
                        _buildAmountCard(context, controller),
                        const SizedBox(height: 10),
                        Text(
                          'A transfer fee applies and will be shown before you confirm.',
                          style: TextStyle(color: AppColors.textSecondaryFor(context), fontSize: 12),
                        ),
                        const SizedBox(height: 28),
                        PrimaryButton(
                          label: 'Continue',
                          onPressed: controller.canContinue
                              ? () => Get.toNamed(Routes.SEND_PROOF)
                              : null,
                        ),
                      ],
                    )),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: ClientBottomNavBar(
        currentIndex: 0,
        onTap: (index) {
          if (index == 0) {
            Get.offNamed(Routes.CLIENTHOMESCEEN);
          } else if (index == 1) {
            Get.offNamed(Routes.ACTIVITY);
          } else {
            Get.offNamed(Routes.PROFILE);
          }
        },
      ),
    );
  }

  Widget _buildNewReceiverForm(BuildContext context, SendMoneyController controller) {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary, width: 1.4),
      ),
      child: Column(
        children: [
          TextField(
            decoration: const InputDecoration(labelText: 'Receiver name', border: InputBorder.none),
            onChanged: (v) => controller.newReceiverName.value = v,
          ),
          const Divider(height: 1),
          TextField(
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Phone number', border: InputBorder.none),
            onChanged: (v) => controller.newReceiverPhone.value = v,
          ),
          const Divider(height: 1),
          TextField(
            decoration: const InputDecoration(labelText: 'City (optional)', border: InputBorder.none),
            onChanged: (v) => controller.newReceiverCity.value = v,
          ),
        ],
      ),
    );
  }

  Widget _buildAmountCard(BuildContext context, SendMoneyController controller) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary, width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => _showCountryPicker(context, controller),
            child: Row(
              children: [
                Text('CURRENCY YOU ARE PAYING IN',
                    style: TextStyle(fontSize: 11, color: AppColors.textSecondaryFor(context), letterSpacing: 0.4)),
                const Spacer(),
                Icon(Icons.keyboard_arrow_down, color: AppColors.textSecondaryFor(context)),
              ],
            ),
          ),
          Text(
            controller.selectedCountry.value?.name ?? 'Select a country',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const Divider(height: 24),
          Row(
            children: [
              Expanded(
                child: TextField(
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                  decoration: const InputDecoration(border: InputBorder.none, hintText: '0.00'),
                  onChanged: (v) => controller.amount.value = v,
                ),
              ),
              if (controller.selectedCountry.value != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.backgroundFor(context),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(controller.selectedCountry.value!.code,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
            ],
          ),
        ],
      ),
    );
  }

  void _showCountryPicker(BuildContext context, SendMoneyController controller) {
    Get.bottomSheet(
      Container(
        constraints: const BoxConstraints(maxHeight: 400),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Obx(() {
          if (controller.isLoadingCountries.value) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: CircularProgressIndicator()),
            );
          }

          if (controller.countries.isEmpty) {
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    controller.countriesError.value.isNotEmpty
                        ? controller.countriesError.value
                        : 'No countries available.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textSecondaryFor(context)),
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: controller.reloadCountries,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 12),
            itemCount: controller.countries.length,
            itemBuilder: (context, index) {
              final country = controller.countries[index];
              return ListTile(
                title: Text(country.name),
                trailing: Text(country.code),
                onTap: () {
                  controller.selectedCountry.value = country;
                  Get.back();
                },
              );
            },
          );
        }),
      ),
    );
  }
}

class _SelectableCard extends StatelessWidget {
  final bool selected;
  final Widget child;
  final VoidCallback onTap;

  const _SelectableCard({required this.selected, required this.child, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: selected ? AppColors.primary : const Color(0xFFE2E8F0), width: 1.4),
        ),
        child: child,
      ),
    );
  }
}
