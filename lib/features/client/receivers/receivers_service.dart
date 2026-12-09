import 'package:bilSend/core/network/api_repository.dart';
import 'package:bilSend/core/storage/storage_service.dart';
import 'package:bilSend/data/database/database_helper.dart';
import 'package:bilSend/data/models/receiver.dart';

class ReceiversService {
  final ApiRepository _apiRepository;

  ReceiversService({ApiRepository? apiRepository}) : _apiRepository = apiRepository ?? ApiRepository();

  Future<int> _currentUserId() async {
    final user = await StorageService.getUserDetails();
    final idValue = user?['id'];
    if (idValue is int) return idValue;
    if (idValue is String) return int.tryParse(idValue) ?? 0;
    return 0;
  }

  Map<String, Object?> _toLocalRow(Map<String, dynamic> server, int userId) {
    final phone = server['phone'] as String? ?? '';
    return {
      'id': server['id'],
      'user_id': userId,
      'name': server['name'],
      'phone': phone,
      'city': server['city'],
      'color_seed': phone.hashCode,
      'last_used_at': server['last_used_at'],
      'created_at': server['created_at'],
    };
  }

  /// The backend is the source of truth for saved receivers — they used to
  /// live only in local SQLite and were silently wiped on every reinstall
  /// or app-data clear. The local cache now exists only so this list (and
  /// the Home "Send again" row) render instantly and still work offline.
  Future<List<Receiver>> getAll() async {
    final userId = await _currentUserId();
    try {
      final serverRows = await _apiRepository.getSavedReceivers();
      final localRows = serverRows.map((r) => _toLocalRow(r, userId)).toList();
      await DatabaseHelper().replaceReceiversForUser(userId, localRows);
      return localRows.map((row) => Receiver.fromMap(row)).toList();
    } catch (_) {
      final cached = await DatabaseHelper().getReceivers(userId);
      return cached.map((row) => Receiver.fromMap(row)).toList();
    }
  }

  /// Local cache only — no network round trip. Lets a screen paint the list
  /// instantly, with getAll() used separately to refresh it in the
  /// background rather than blocking first paint on the network.
  Future<List<Receiver>> getCached() async {
    final userId = await _currentUserId();
    final cached = await DatabaseHelper().getReceivers(userId);
    return cached.map((row) => Receiver.fromMap(row)).toList();
  }

  Future<List<Receiver>> getRecent({int limit = 5}) async {
    final all = await getAll();
    return all.take(limit).toList();
  }

  Future<int> count() async => (await getAll()).length;

  /// Creates a new receiver, or updates+touches an existing one with the
  /// same phone number. Falls back to a local-only save if offline, so the
  /// send-money flow it's called from never blocks on connectivity — that
  /// local row is superseded by the server list on the next successful
  /// getAll() refresh.
  Future<Receiver> addOrTouch({
    required String name,
    required String phone,
    String? city,
  }) async {
    final userId = await _currentUserId();
    try {
      final server = await _apiRepository.createOrTouchSavedReceiver(name: name, phone: phone, city: city);
      final row = _toLocalRow(server, userId);
      await DatabaseHelper().upsertReceiverFromServer(row);
      return Receiver.fromMap(row);
    } catch (_) {
      final existing = await DatabaseHelper().findReceiverByPhone(userId, phone);
      if (existing != null) {
        await DatabaseHelper().touchReceiver(existing['id'] as int);
        final row = Map<String, Object?>.from(existing)..['last_used_at'] = DateTime.now().toIso8601String();
        return Receiver.fromMap(row);
      }
      final newId = await DatabaseHelper().insertReceiver(
        userId: userId,
        name: name,
        phone: phone,
        city: city,
        colorSeed: phone.hashCode,
      );
      return Receiver(id: newId, userId: userId, name: name, phone: phone, city: city, colorSeed: phone.hashCode);
    }
  }

  /// Updates a saved receiver's details. Unlike addOrTouch this is a
  /// deliberate edit action, so a network failure is surfaced to the
  /// caller rather than silently applied only locally.
  Future<Receiver> update({
    required int id,
    required String name,
    required String phone,
    String? city,
  }) async {
    final userId = await _currentUserId();
    final server = await _apiRepository.updateSavedReceiver(id: id, name: name, phone: phone, city: city);
    final row = _toLocalRow(server, userId);
    await DatabaseHelper().upsertReceiverFromServer(row);
    return Receiver.fromMap(row);
  }

  Future<void> touch(int id) async {
    try {
      await _apiRepository.touchSavedReceiver(id);
    } catch (_) {
      // Best-effort — local last_used_at below still keeps ordering sane.
    }
    await DatabaseHelper().touchReceiver(id);
  }

  /// Deletes a saved receiver. Surfaces failures (e.g. offline) rather than
  /// removing the local row only, so the list never disagrees with the
  /// backend about what's actually been deleted.
  Future<void> delete(int id) async {
    await _apiRepository.deleteSavedReceiver(id);
    await DatabaseHelper().deleteReceiverById(id);
  }
}
