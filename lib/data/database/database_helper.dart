import 'package:bilSend/data/models/transaction_model.dart';
import 'package:bilSend/data/models/upload_proof_model.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:bilSend/data/models/auth_user.dart';
import 'package:bilSend/data/models/contacts.dart';
import 'package:bilSend/data/models/proof_step_guide.dart';
import 'package:bilSend/data/models/agent.dart';
import 'package:bilSend/data/models/announcement.dart';
import 'package:bilSend/data/models/company_info.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._();
  static Database? _db;

  DatabaseHelper._();

  factory DatabaseHelper() => _instance;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDB();
    return _db!;
  }

  Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'bilSend.db');

    return await openDatabase(
      path,
      version: 3,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createReceiversAndNotifications(db);
    }
    if (oldVersion < 3) {
      await db.execute('ALTER TABLE proofs ADD COLUMN sender_phone TEXT');
      await db.execute('ALTER TABLE proofs ADD COLUMN sender_email TEXT');
      await db.execute('ALTER TABLE proofs ADD COLUMN net_amount TEXT');
    }
  }

  Future<void> _createReceiversAndNotifications(Database db) async {
    await db.execute('''
    CREATE TABLE IF NOT EXISTS receivers(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id INTEGER,
      name TEXT,
      phone TEXT,
      city TEXT,
      color_seed INTEGER,
      last_used_at TEXT,
      created_at TEXT
    )
  ''');
    await db.execute('''
    CREATE TABLE IF NOT EXISTS notification_reads(
      source_type TEXT,
      source_id TEXT,
      is_read INTEGER DEFAULT 0,
      PRIMARY KEY (source_type, source_id)
    )
  ''');
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
    CREATE TABLE proofs(
      id INTEGER PRIMARY KEY,
      image_url TEXT,
      user_id INTEGER,
      receiver_name TEXT,
      receiver_contact TEXT,
      sender_name TEXT,
      sender_phone TEXT,
      sender_email TEXT,
      receiver_email TEXT,
      amount TEXT,
      currency TEXT,
      notes TEXT,
      status TEXT,
      status_note TEXT,
      charge_rule INTEGER,
      charge_amount TEXT,
      net_amount TEXT,
      created_at TEXT,
      updated_at TEXT,
      is_read INTEGER DEFAULT 0,
      is_new_for_admin INTEGER DEFAULT 1
    )
  ''');
    await db.execute('''
  CREATE TABLE company_info(
    id INTEGER PRIMARY KEY,
    type TEXT,
    title TEXT,
    content TEXT,
    icon TEXT,
    color TEXT,
    logo_image TEXT,
    created_at TEXT,
    updated_at TEXT
  )
''');
    await db.execute('''
   CREATE TABLE agents (
   id INTEGER PRIMARY KEY,
   name TEXT,
   account_name TEXT,
   phone TEXT,
   email TEXT,
   logo_image TEXT,
   notes TEXT
          )
        ''');
    await db.execute('''
  CREATE TABLE proof_steps(
    step_number INTEGER PRIMARY KEY,
    title TEXT,
    description TEXT,
    icon TEXT,
    color TEXT
  )
''');

    await db.execute('''
  CREATE TABLE auth_users(
    id INTEGER PRIMARY KEY,
    fullname TEXT,
    email TEXT,
    phone_number TEXT,
    role TEXT,
    location TEXT,
    profile_image TEXT,
    access_token TEXT,
    refresh_token TEXT,
    created_at TEXT,
    updated_at TEXT
  )
''');
    await db.execute('''
  CREATE TABLE announcements (
    id INTEGER PRIMARY KEY,
    title TEXT,
    description TEXT,
    image TEXT,
    image_url TEXT,
    created_by INTEGER,
    is_active INTEGER,
    start_at TEXT,
    end_at TEXT,
    created_at TEXT,
    updated_at TEXT
  )
''');
    await db.execute('''
CREATE TABLE transactions(
  id INTEGER PRIMARY KEY,
  sender_name TEXT,
  receiver_name TEXT,
  receiver_contact TEXT,
  amount TEXT,
  currency TEXT,
  transaction_reference TEXT,
  charge_amount TEXT,
  net_amount TEXT,
  confirmed_at TEXT
)
''');
    await db.execute('''
  CREATE TABLE whatsapp_contacts(
    id INTEGER PRIMARY KEY,
    name TEXT,
    phone_number TEXT
  )
''');
    await _createReceiversAndNotifications(db);
  }

  Future<void> insertAnnouncementList(List<Announcement> list) async {
    final db = await database;
    final batch = db.batch();

    for (var a in list) {
      batch.insert(
        'announcements',
        {
          'id': a.id,
          'title': a.title,
          'description': a.description,
          'image': a.image,
          'image_url': a.imageUrl,
          'created_by': a.createdBy,
          'is_active': a.isActive ? 1 : 0,
          'start_at': a.startAt?.toIso8601String(),
          'end_at': a.endAt?.toIso8601String(),
          'created_at': a.createdAt.toIso8601String(),
          'updated_at': a.updatedAt.toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    await batch.commit(noResult: true);
  }

  /// Insert or update a single user
  Future<int> insertAuthUser(AuthUser user) async {
    final db = await database;
    return await db.insert(
      'auth_users',
      user.toJson(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Announcement>> getLocalAnnouncements() async {
    final db = await database;
    final result = await db.query('announcements', orderBy: "created_at DESC");

    return result.map((json) {
      return Announcement(
        id: json['id'] as int,
        title: json['title'] as String? ?? '',
        description: json['description'] as String? ?? '',
        image: json['image'] as String?,
        imageUrl: json['image_url'] as String?,
        createdBy: json['created_by'] as int?,
        isActive: (json['is_active'] as int) == 1,
        startAt: json['start_at'] != null ? DateTime.parse(json['start_at'] as String) : null,
        endAt: json['end_at'] != null ? DateTime.parse(json['end_at'] as String) : null,
        createdAt: DateTime.parse(json['created_at'] as String),
        updatedAt: DateTime.parse(json['updated_at'] as String),
      );
    }).toList();
  }

  /// Insert or update a list of users
  Future<void> insertAuthUserList(List<AuthUser> users) async {
    final db = await database;
    final batch = db.batch();

    for (var user in users) {
      batch.insert(
        'auth_users',
        user.toJson(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    await batch.commit(noResult: true);
  }

  /// Fetch all users
  Future<List<AuthUser>> getAllAuthUsers() async {
    final db = await database;
    final result = await db.query('auth_users', orderBy: 'id ASC');
    return result.map((json) => AuthUser.fromMap(json)).toList();
  }

  /// Fetch user by ID
  Future<AuthUser?> getAuthUserById(int id) async {
    final db = await database;
    final result = await db.query('auth_users', where: 'id = ?', whereArgs: [id]);
    if (result.isNotEmpty) {
      return AuthUser.fromMap(result.first);
    }
    return null;
  }

  /// Delete a user by ID
  Future<int> deleteAuthUserById(int id) async {
    final db = await database;
    return await db.delete('auth_users', where: 'id = ?', whereArgs: [id]);
  }

  /// Clear all users
  Future<void> clearAuthUsers() async {
    final db = await database;
    await db.delete('auth_users');
  }

  /// Get user by phone number (for login)
  Future<AuthUser?> getAuthUserByPhone(String phoneNumber) async {
    final db = await database;
    final result = await db.query(
        'auth_users',
        where: 'phone_number = ?',
        whereArgs: [phoneNumber]
    );
    if (result.isNotEmpty) {
      return AuthUser.fromMap(result.first);
    }
    return null;
  }

  /// Insert or update user with conflict handling
  Future<int> insertOrUpdateAuthUser(AuthUser user) async {
    final db = await database;
    return await db.insert(
      'auth_users',
      user.toJson(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Get current logged-in user (assuming single user app)
  Future<AuthUser?> getCurrentUser() async {
    final db = await database;
    final result = await db.query('auth_users', limit: 1);
    if (result.isNotEmpty) {
      return AuthUser.fromMap(result.first);
    }
    return null;
  }

  /// Clear all auth data (logout)
  Future<void> clearAuthData() async {
    final db = await database;
    await db.delete('auth_users');
  }
  Future<int> markProofAsRead(int proofId) async {
    final db = await database;
    return await db.update(
      'proofs',
      {'is_read': 1},
      where: 'id = ? AND is_read = 0',
      whereArgs: [proofId],
    );
  }


  Future<int> insertProof(Proof proof) async {
    final db = await database;

    final existing = await db.query(
      'proofs',
      where: 'id = ?',
      whereArgs: [proof.id],
    );

    final data = proof.toJson();

    if (existing.isNotEmpty) {
      final existingData = existing.first;

      // Preserve only fields that should remain local
      data['is_new_for_admin'] = existingData['is_new_for_admin'] ?? 0;
      data['is_read'] = existingData['is_read'] ?? 0;
    } else {
      data['is_new_for_admin'] = 1;
      data['is_read'] = 0;
    }

    return await db.insert(
      'proofs',
      data,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }


  Future<void> insertProofList(List<Proof> proofs) async {
    final db = await database;
    final batch = db.batch();

    for (var proof in proofs) {
      final existing = await db.query(
        'proofs',
        where: 'id = ?',
        whereArgs: [proof.id],
      );

      final data = proof.toJson();

      if (existing.isEmpty) {
        data['is_new_for_admin'] = 1; // mark new for admin
      } else {
        data['is_new_for_admin'] = existing.first['is_new_for_admin'] ?? 0;
      }

      batch.insert(
        'proofs',
        data,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    await batch.commit(noResult: true);
  }

  Future<List<Proof>> getAllProofs() async {
    final db = await database;
    final result = await db.query('proofs');
    return result.map((json) => Proof.fromJson(json)).toList();
  }

  Future<int> deleteProofById(int id) async {
    final db = await database;
    return await db.delete('proofs', where: 'id = ?', whereArgs: [id]);
  }
  Future<void> clearProofs() async {
    final db = await database;
    await db.delete('proofs');
  }

  Future<int> updateProof(Proof proof) async {
    final db = await database;
    return await db.update(
      'proofs',
      proof.toJson(), // converts the Proof object to a Map
      where: 'id = ?',
      whereArgs: [proof.id],
    );
  }

  Future<int> getUnreadProofsCount() async {
    final db = await database;
    final result = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM proofs WHERE is_read = 0'),
    );
    return result ?? 0;
  }
  Future<int> getUnreadProofsCountAdmin() async {
    final db = await database;
    final result = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM proofs WHERE is_new_for_admin = 1'),
    );
    return result ?? 0;
  }

  Future<void> markAllProofsAsRead() async {
    final db = await database;
    await db.update('proofs', {'is_read': 1}, where: 'is_read = 0');
  }
  Future<void> markAllProofsAsReadAdmin() async {
    final db = await database;
    await db.update('proofs', {'is_new_for_admin': 0}, where: 'is_new_for_admin = 1');
  }
  Future<int> markProofAsSeenByAdmin(int proofId) async {
    final db = await database;
    return await db.update(
      'proofs',
      {'is_new_for_admin': 0},
      where: 'id = ?',
      whereArgs: [proofId],
    );
  }

  // Save single company info
  Future<void> insertCompanyInfo(CompanyInfo info) async {
    final db = await database;
    await db.insert(
      'company_info',
      info.toJson(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

// Save a list of company info (batch)
  Future<void> insertCompanyInfoList(List<CompanyInfo> infoList) async {
    final db = await database;
    final batch = db.batch();
    for (var info in infoList) {
      batch.insert(
        'company_info',
        info.toJson(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  // Fetch all company info
  Future<List<CompanyInfo>> getAllCompanyInfo() async {
    final db = await database;
    final maps = await db.query('company_info', orderBy: 'id ASC');
    return maps.map((json) => CompanyInfo.fromJson(json)).toList();
  }

  Future<void> clearCompanyInfo() async {
    final db = await database;
    await db.delete('company_info');
  }

  /// ================== AGENT TABLE ==================

  Future<void> insertAgentList(List<Agent> agents) async {
    final db = await database;
    final batch = db.batch();

    for (var agent in agents) {
      batch.insert(
        'agents',
        {
          'id': agent.id,
          'name': agent.name,
          'account_name': agent.accountName,
          'phone': agent.phone,
          'email': agent.email,
          'logo_image': agent.logoImage,
          'notes': agent.notes,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    await batch.commit(noResult: true);
  }

  Future<List<Agent>> getAllAgents() async {
    final db = await database;
    final result = await db.query('agents');
    return result.map((json) => Agent.fromJson(json)).toList();
  }

  Future<void> clearAgents() async {
    final db = await database;
    await db.delete('agents');
  }

  Future<void> insertProofStep(ProofStep step) async {
    final db = await database;
    await db.insert(
      'proof_steps',
      step.toJson(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> insertProofStepsList(List<ProofStep> steps) async {
    final db = await database;
    final batch = db.batch();

    for (var step in steps) {
      batch.insert(
        'proof_steps',
        step.toJson(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    await batch.commit(noResult: true);
  }

  Future<List<ProofStep>> getAllProofSteps() async {
    final db = await database;
    final maps = await db.query(
      'proof_steps',
      orderBy: 'step_number ASC',
    );
    return maps.map((json) => ProofStep.fromJson(json)).toList();
  }

  Future<void> clearProofSteps() async {
    final db = await database;
    await db.delete('proof_steps');
  }

  Future<int> insertTransaction(TransactionModel transaction) async {
    final db = await database;
    return await db.insert(
      'transactions',
      {
        'id': transaction.id,
        'sender_name': transaction.senderName,
        'receiver_name': transaction.receiverName,
        'receiver_contact': transaction.receiverContact,
        'amount': transaction.amount,
        'currency': transaction.currency,
        'transaction_reference': transaction.transactionReference,
        'charge_amount': transaction.chargeAmount,
        'net_amount': transaction.netAmount,
        'confirmed_at': transaction.confirmedAt.toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> insertTransactionList(List<TransactionModel> transactions) async {
    final db = await database;
    final batch = db.batch();
    for (var t in transactions) {
      batch.insert(
        'transactions',
        {
          'id': t.id,
          'sender_name': t.senderName,
          'receiver_name': t.receiverName,
          'receiver_contact': t.receiverContact,
          'amount': t.amount,
          'currency': t.currency,
          'transaction_reference': t.transactionReference,
          'charge_amount': t.chargeAmount,
          'net_amount': t.netAmount,
          'confirmed_at': t.confirmedAt.toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<List<TransactionModel>> getAllTransactions() async {
    final db = await database;
    final result = await db.query('transactions', orderBy: 'confirmed_at DESC');
    return result.map((json) => TransactionModel.fromJson(json)).toList();
  }

  Future<TransactionModel?> getTransactionById(int id) async {
    final db = await database;
    final result = await db.query('transactions', where: 'id = ?', whereArgs: [id]);
    return result.isNotEmpty ? TransactionModel.fromJson(result.first) : null;
  }

  Future<int> deleteTransactionById(int id) async {
    final db = await database;
    return await db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> clearTransactions() async {
    final db = await database;
    await db.delete('transactions');
  }

  Future<void> insertWhatsAppContacts(List<WhatsAppContact> contacts) async {
    final db = await database;
    final batch = db.batch();

    for (var c in contacts) {
      batch.insert(
        'whatsapp_contacts',
        {
          'id': c.id,
          'name': c.name,
          'phone_number': c.phoneNumber,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    await batch.commit(noResult: true);
  }

  Future<List<WhatsAppContact>> getWhatsAppContactsLocal() async {
    final db = await database;
    final result = await db.query('whatsapp_contacts');

    return result.map((json) => WhatsAppContact(
      id: json['id'] as int,
      name: json['name'] as String,
      phoneNumber: json['phone_number'] as String,
    )).toList();
  }

  Future<void> clearWhatsAppContacts() async {
    final db = await database;
    await db.delete('whatsapp_contacts');
  }

  /// ================== RECEIVERS TABLE ==================

  Future<int> insertReceiver({
    required int userId,
    required String name,
    required String phone,
    String? city,
    required int colorSeed,
  }) async {
    final db = await database;
    final now = DateTime.now().toIso8601String();
    return await db.insert('receivers', {
      'user_id': userId,
      'name': name,
      'phone': phone,
      'city': city,
      'color_seed': colorSeed,
      'last_used_at': now,
      'created_at': now,
    });
  }

  Future<List<Map<String, Object?>>> getReceivers(int userId) async {
    final db = await database;
    return db.query(
      'receivers',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'last_used_at DESC',
    );
  }

  Future<List<Map<String, Object?>>> getRecentReceivers(int userId, {int limit = 5}) async {
    final db = await database;
    return db.query(
      'receivers',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'last_used_at DESC',
      limit: limit,
    );
  }

  Future<int> countReceivers(int userId) async {
    final db = await database;
    final result = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM receivers WHERE user_id = ?', [userId]),
    );
    return result ?? 0;
  }

  Future<Map<String, Object?>?> findReceiverByPhone(int userId, String phone) async {
    final db = await database;
    final result = await db.query(
      'receivers',
      where: 'user_id = ? AND phone = ?',
      whereArgs: [userId, phone],
      limit: 1,
    );
    return result.isNotEmpty ? result.first : null;
  }

  Future<void> touchReceiver(int id) async {
    final db = await database;
    await db.update(
      'receivers',
      {'last_used_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteReceiverById(int id) async {
    final db = await database;
    return await db.delete('receivers', where: 'id = ?', whereArgs: [id]);
  }

  /// Inserts/updates a single receiver row, keyed by the backend's id.
  Future<void> upsertReceiverFromServer(Map<String, Object?> row) async {
    final db = await database;
    await db.insert('receivers', row, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Replaces the full local cache for a user with the latest server list —
  /// used after a successful fetch so stale/deleted receivers don't linger.
  Future<void> replaceReceiversForUser(int userId, List<Map<String, Object?>> rows) async {
    final db = await database;
    final batch = db.batch();
    batch.delete('receivers', where: 'user_id = ?', whereArgs: [userId]);
    for (final row in rows) {
      batch.insert('receivers', row, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  /// ================== NOTIFICATION READS TABLE ==================

  Future<bool> isNotificationRead(String sourceType, String sourceId) async {
    final db = await database;
    final result = await db.query(
      'notification_reads',
      where: 'source_type = ? AND source_id = ?',
      whereArgs: [sourceType, sourceId],
      limit: 1,
    );
    return result.isNotEmpty && (result.first['is_read'] as int) == 1;
  }

  Future<Set<String>> getReadNotificationKeys() async {
    final db = await database;
    final result = await db.query('notification_reads', where: 'is_read = 1');
    return result.map((row) => '${row['source_type']}:${row['source_id']}').toSet();
  }

  Future<void> markNotificationRead(String sourceType, String sourceId) async {
    final db = await database;
    await db.insert(
      'notification_reads',
      {'source_type': sourceType, 'source_id': sourceId, 'is_read': 1},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> markAllNotificationsRead(List<Map<String, String>> items) async {
    final db = await database;
    final batch = db.batch();
    for (final item in items) {
      batch.insert(
        'notification_reads',
        {'source_type': item['type'], 'source_id': item['id'], 'is_read': 1},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

}
