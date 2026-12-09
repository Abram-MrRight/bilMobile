import 'package:get/get.dart';
import 'package:bilSend/core/storage/storage_service.dart';
import 'package:bilSend/data/models/country.dart';
import 'package:bilSend/data/models/receiver.dart';
import 'package:bilSend/data/models/upload_proof_model.dart';
import 'package:bilSend/features/client/receivers/receivers_service.dart';
import 'package:bilSend/features/client/upload_proofs/proofs_controller.dart';

class SendMoneyController extends GetxController {
  final UploadProofController uploadProofController;
  final ReceiversService receiversService = ReceiversService();

  SendMoneyController({required this.uploadProofController});

  final RxList<Receiver> savedReceivers = <Receiver>[].obs;
  final Rx<Receiver?> selectedReceiver = Rx<Receiver?>(null);

  final RxString newReceiverName = ''.obs;
  final RxString newReceiverPhone = ''.obs;
  final RxString newReceiverCity = ''.obs;
  final RxBool isAddingNewReceiver = false.obs;

  final RxList<Country> countries = <Country>[].obs;
  final Rx<Country?> selectedCountry = Rx<Country?>(null);
  final RxBool isLoadingCountries = false.obs;
  final RxString countriesError = ''.obs;
  final RxString amount = ''.obs;

  final RxString imagePath = ''.obs;
  final RxBool isSubmitting = false.obs;
  final Rx<Proof?> submittedProof = Rx<Proof?>(null);

  @override
  void onInit() {
    super.onInit();
    _loadReceivers();
    _loadCountries();
  }

  /// Shows the local cache instantly instead of leaving the receiver list
  /// (and the pre-selected "send again" receiver) blank while a network
  /// call resolves — that's what made this screen feel slow to open. The
  /// backend list then refreshes it in the background.
  Future<void> _loadReceivers() async {
    final cached = await receiversService.getCached();
    if (cached.isNotEmpty) {
      savedReceivers.assignAll(cached);
      _applyReceiverSelection(cached);
    }

    try {
      final fresh = await receiversService.getAll();
      savedReceivers.assignAll(fresh);
      _applyReceiverSelection(fresh);
    } catch (_) {
      if (savedReceivers.isEmpty) isAddingNewReceiver.value = true;
    }
  }

  void _applyReceiverSelection(List<Receiver> receivers) {
    if (receivers.isEmpty) {
      isAddingNewReceiver.value = true;
      return;
    }

    // Don't clobber a selection already in progress once the background
    // refresh lands (e.g. the user started adding a brand new receiver).
    if (isAddingNewReceiver.value) return;

    final args = Get.arguments;
    final requestedId = args is Map ? args['receiverId'] as int? : null;
    Receiver? requested;
    if (requestedId != null) {
      for (final r in receivers) {
        if (r.id == requestedId) {
          requested = r;
          break;
        }
      }
    }
    selectedReceiver.value = requested ?? selectedReceiver.value ?? receivers.first;
  }

  Future<void> _loadCountries() async {
    isLoadingCountries.value = true;
    countriesError.value = '';
    final list = await uploadProofController.fetchCountries();
    countries.assignAll(list);
    if (list.isNotEmpty) {
      selectedCountry.value = list.first;
    } else {
      countriesError.value = 'Could not load countries. Check your connection and try again.';
    }
    isLoadingCountries.value = false;
  }

  Future<void> reloadCountries() => _loadCountries();

  void selectReceiver(Receiver receiver) {
    isAddingNewReceiver.value = false;
    selectedReceiver.value = receiver;
  }

  void startAddingNewReceiver() {
    isAddingNewReceiver.value = true;
    selectedReceiver.value = null;
  }

  bool get canContinue {
    final hasReceiver = isAddingNewReceiver.value
        ? newReceiverName.value.trim().isNotEmpty && newReceiverPhone.value.trim().isNotEmpty
        : selectedReceiver.value != null;
    final hasAmount = double.tryParse(amount.value) != null && (double.tryParse(amount.value) ?? 0) > 0;
    return hasReceiver && hasAmount && selectedCountry.value != null;
  }

  String get receiverDisplayName =>
      isAddingNewReceiver.value ? newReceiverName.value : (selectedReceiver.value?.name ?? '');

  String get receiverDisplayPhone =>
      isAddingNewReceiver.value ? newReceiverPhone.value : (selectedReceiver.value?.phone ?? '');

  void setImagePath(String path) => imagePath.value = path;

  Future<Proof?> submit() async {
    isSubmitting.value = true;
    try {
      final userDetails = await StorageService.getUserDetails();
      final senderName = userDetails?['fullname']?.toString() ?? '';
      final senderEmail = userDetails?['email']?.toString() ?? '';

      final proof = await uploadProofController.uploadProof(
        senderName: senderName,
        receiverName: receiverDisplayName,
        receiverContact: receiverDisplayPhone,
        senderEmail: senderEmail,
        amount: amount.value,
        currency: selectedCountry.value?.code ?? '',
        notes: '',
        imagePath: imagePath.value,
        countryId: selectedCountry.value?.id ?? 0,
      );

      if (proof != null) {
        await receiversService.addOrTouch(
          name: receiverDisplayName,
          phone: receiverDisplayPhone,
          city: isAddingNewReceiver.value ? newReceiverCity.value : selectedReceiver.value?.city,
        );
        submittedProof.value = proof;
      }
      return proof;
    } finally {
      isSubmitting.value = false;
    }
  }

  void reset() {
    selectedReceiver.value = null;
    isAddingNewReceiver.value = false;
    newReceiverName.value = '';
    newReceiverPhone.value = '';
    newReceiverCity.value = '';
    amount.value = '';
    imagePath.value = '';
    submittedProof.value = null;
  }
}
