import 'package:get/get.dart';

import 'package:bilSend/core/network/api_constants.dart';
import 'package:bilSend/core/network/dio_client.dart';
import 'package:bilSend/data/database/database_helper.dart';
import 'package:bilSend/data/models/transaction_model.dart';

class AdminTransactionsController extends GetxController {
  final RxList<TransactionModel> transactions = <TransactionModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;

  @override
  void onInit() {
    super.onInit();
    loadTransactions();
  }

  Future<void> loadTransactions({bool forceRefresh = true}) async {
    isLoading.value = true;
    errorMessage.value = '';
    try {
      if (forceRefresh) {
        final response = await DioClient.client.get(
          ApiConstants.getTransactions,
          queryParameters: {'page': 1, 'page_size': 50},
        );
        final List list = response.data['data'];
        final fetched = list.map((json) => TransactionModel.fromJson(json)).toList();

        await DatabaseHelper().clearTransactions();
        await DatabaseHelper().insertTransactionList(fetched);
        transactions.assignAll(fetched);
      } else {
        transactions.assignAll(await DatabaseHelper().getAllTransactions());
      }
    } catch (e) {
      errorMessage.value = 'Failed to load transactions. Showing cached data.';
      transactions.assignAll(await DatabaseHelper().getAllTransactions());
    } finally {
      isLoading.value = false;
    }
  }
}
