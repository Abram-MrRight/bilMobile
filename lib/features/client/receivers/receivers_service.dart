import 'package:bilSend/core/storage/storage_service.dart';
import 'package:bilSend/data/database/database_helper.dart';
import 'package:bilSend/data/models/receiver.dart';

class ReceiversService {
  Future<int> _currentUserId() async {
    final user = await StorageService.getUserDetails();
    final idValue = user?['id'];
    if (idValue is int) return idValue;
    if (idValue is String) return int.tryParse(idValue) ?? 0;
    return 0;
  }

  Future<List<Receiver>> getAll() async {
    final userId = await _currentUserId();
    final rows = await DatabaseHelper().getReceivers(userId);
    return rows.map((row) => Receiver.fromMap(row)).toList();
  }

  Future<List<Receiver>> getRecent({int limit = 5}) async {
    final userId = await _currentUserId();
    final rows = await DatabaseHelper().getRecentReceivers(userId, limit: limit);
    return rows.map((row) => Receiver.fromMap(row)).toList();
  }

  Future<int> count() async {
    final userId = await _currentUserId();
    return DatabaseHelper().countReceivers(userId);
  }

  /// Inserts a new receiver, or touches (bumps last-used) an existing one
  /// with the same phone number.
  Future<void> addOrTouch({
    required String name,
    required String phone,
    String? city,
  }) async {
    final userId = await _currentUserId();
    final existing = await DatabaseHelper().findReceiverByPhone(userId, phone);
    if (existing != null) {
      await DatabaseHelper().touchReceiver(existing['id'] as int);
      return;
    }
    await DatabaseHelper().insertReceiver(
      userId: userId,
      name: name,
      phone: phone,
      city: city,
      colorSeed: phone.hashCode,
    );
  }

  Future<void> touch(int id) => DatabaseHelper().touchReceiver(id);

  Future<void> delete(int id) => DatabaseHelper().deleteReceiverById(id);
}
