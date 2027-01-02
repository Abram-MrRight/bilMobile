import 'dart:math' as logger;
import 'package:bilSend/data/database/database_helper.dart';
import 'package:dio/dio.dart' as dio;
import 'package:encrypt/encrypt.dart';
import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:flutter/cupertino.dart';
import 'package:get/get_rx/src/rx_types/rx_types.dart';
import 'package:bilSend/data/models/upload_proof_model.dart';
import 'package:bilSend/core/network/api_constants.dart';
import 'package:bilSend/core/network/dio_client.dart';
import 'package:bilSend/core/storage/storage_service.dart';
import 'package:dio/dio.dart';
import 'package:logger/logger.dart';
import 'package:path/path.dart' as path;
import 'package:pointycastle/asymmetric/api.dart';
import '../../data/models/auth_user.dart';
import '../../data/models/contacts.dart';
import '../../data/models/country.dart';
import '../../data/models/proof_step_guide.dart';
import '../../data/models/agent.dart';
import '../../data/models/company_info.dart';
import '../../data/models/transaction_model.dart';
import '../../data/models/support_conversation.dart';

class ApiRepository {
  // Regenerated 2026-12-20 -- the original production private key was
  // never actually deployed to the server (CERTS_DIR was unset and
  // /app/local_certs was empty), so every mobile register/login failed
  // decryption from day one. This key must match whatever private key is
  // placed at CERTS_DIR on the server; see Bil_backend/bil/settings.py.
  static const String _productionPublicKeyPem = """
-----BEGIN PUBLIC KEY-----
MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAzRC73d0rVMmbGLwsZAhm
DDvwfs7SR73+zbUVj4MnoqaRG7NASclCM2hABZcmFHlq//BivNAUELtpFBCJkxWK
VmLrENT/JzPR86ip+HPzg+oEjeUljEHvFs49imajoZ7PnumBuYu6sD5OsrZCnoGJ
uTssA/kJiSyTtHiNZNKuFrUSgTrgAu0JIZUf+Xw7ZyiX348GDueJxX8V5HO4QGYV
7/ZDFURIWvfFQspZvxUtcqC8tu5J3AL0c36Z64+PiZv15D3Hz8KdUd1LHJzjkfsH
k6FWIUW2uGN3ECOGhqXE2bifj0Y4GNgQtGEYP/ZEvSblJ5c/C952nrI8IcxkAt/b
VwIDAQAB
-----END PUBLIC KEY-----
  """;

  // Matches Bil_backend/local_certs/private_key.pem — a dev-only keypair,
  // never the real production key. Regenerate both together if needed.
  static const String _localPublicKeyPem = """
-----BEGIN PUBLIC KEY-----
MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAx47T1l9R1t2Fu+w4lo6m
gc7RTNq7GOvv/XLC1CA8dR94sjDjdJDKLri9EhwwKnTPPIqrcTPJDuL21UVL0N09
lAqXRfMZG5cCHnPQLOlICsiidsJiz0R0LnmlixBMCyu4TLGVmpRvFe6DGntdTHWR
09luFZZJ5fv4BhQapEjScY7Iofh6OF4z1jJLWkZG4DdMkNDlFDZT5oTbMybnFLSv
DPVuJZV5g9g9zRrZv/5DZna4C5Glui4HixNOWy30SDR4/vueH2oRGUDf7MMDh49g
26zjXIqWCj0m4sztqu1opRLH0jftoZxRRPqt+mNclp2DPNOAWokh3JP/7Y5dlmCN
XQIDAQAB
-----END PUBLIC KEY-----
  """;

  static String get _publicKeyPem =>
      ApiConstants.useLocalBackend ? _localPublicKeyPem : _productionPublicKeyPem;

  final Dio _dio = Dio();
  RxList<Proof> proofUpdates = <Proof>[].obs;

  RSAPublicKey _parsePublicKey(){
    final parser = RSAKeyParser();
    final cleanedPem = _publicKeyPem.trim();
    return parser.parse(cleanedPem) as RSAPublicKey;
  }
  // 🔐 ENCRYPT MESSAGE
  String encryptMessage(String message) {
    try {
      final publicKey = _parsePublicKey();

      final encrypter = Encrypter(
        RSA(publicKey: publicKey, encoding: RSAEncoding.OAEP),
      );

      return encrypter.encrypt(message).base64;
    } catch (e, s) {
      rethrow;
    }
  }

  // LOGIN
  Future<Map<String, dynamic>> loginUser({
    required String email,
    required String password,
    // Only enforced by the backend once TURNSTILE_SECRET_KEY is configured
    // -- see api.turnstile.verify_token.
    String turnstileToken = '',
  }) async {
    try {
      final encryptedPassword = encryptMessage(password);
      final response = await Dio().post(
        ApiConstants.login,
        data: {
          'email': email,
          'password': encryptedPassword,
          'turnstile_token': turnstileToken,
        },
        options: Options(
          headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
        ),
      );

      if (response.statusCode == 200) {
        final data = response.data as Map<String, dynamic>;

        // Staff accounts don't get tokens on this call — the backend sends
        // an OTP instead and waits for confirmLoginOtp() to finish the login.
        if (data['otp_required'] == true) {
          return {
            'success': true,
            'otp_required': true,
            'email': data['email']?.toString() ?? email,
            'message': data['message'] ?? 'A verification code has been sent to your email.',
          };
        }

        final userJson = data['user'] as Map<String, dynamic>;
        final token = data['token'] as Map<String, dynamic>;

        // Create AuthUser
        final authUser = AuthUser.fromJson({
          ...userJson,
          'token': token,
        });

        // Save to Storage
        await StorageService.saveUserDetails(userJson);
        await StorageService.saveToken(token['access']);
        await StorageService.saveRefreshToken(token['refresh']);

        // Save to SQLite database
        try {
          await DatabaseHelper().insertAuthUser(authUser);
        } catch (_) {
          // Silently fail database save - user can still login
        }

        return {
          'success': true,
          'user': authUser,
          'token': token,
          'message': data['message'] ?? 'Login successful',
        };
      } else {
        final errorMsg = response.data?['message']?.toString() ?? 'Login failed';
        return {
          'success': false,
          'message': errorMsg,
        };
      }
    } on DioException catch (dioError) {
      // Handle network errors with user-friendly messages
      String errorMessage;

      switch (dioError.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.receiveTimeout:
        case DioExceptionType.sendTimeout:
          errorMessage = 'Connection timeout. Please check your internet connection.';
          break;

        case DioExceptionType.connectionError:
          errorMessage = 'No internet connection. Please check your network settings.';
          break;

        case DioExceptionType.badCertificate:
          errorMessage = 'Security certificate error. Please try again later.';
          break;

        case DioExceptionType.badResponse:
          final statusCode = dioError.response?.statusCode;
          final serverMessage = dioError.response?.data?['message']?.toString();

          if (statusCode == 401) {
            errorMessage = 'Invalid email or password.';
          } else if (statusCode == 403) {
            // Prefer the backend's reason (e.g. "org admin accounts can't
            // log in from the mobile app") over a generic message.
            errorMessage = (serverMessage != null && serverMessage.isNotEmpty)
                ? serverMessage
                : 'Account is disabled or access denied.';
          } else if (statusCode == 404) {
            errorMessage = 'Account not found.';
          } else if (statusCode == 422) {
            errorMessage = 'Invalid input. Please check your details.';
          } else if (statusCode == 429) {
            errorMessage = 'Too many attempts. Please try again later.';
          } else if (statusCode! >= 500) {
            errorMessage = 'Server error. Please try again later.';
          } else if (serverMessage != null && serverMessage.isNotEmpty) {
            errorMessage = serverMessage;
          } else {
            errorMessage = 'Network error. Please try again.';
          }
          break;

        case DioExceptionType.cancel:
          errorMessage = 'Request cancelled.';
          break;

        default:
          errorMessage = 'Network error. Please check your connection and try again.';
      }

      return {
        'success': false,
        'message': errorMessage,
      };
      } catch (e, stack) {
      return {
        'success': false,
        'message': 'Something went wrong. Please try again.',
      };
    }
  }

  /// Finishes a login that returned `otp_required: true` (currently: staff
  /// accounts). On success this persists the session exactly like loginUser.
  Future<Map<String, dynamic>> confirmLoginOtp({
    required String email,
    required String otpCode,
  }) async {
    try {
      final response = await Dio().post(
        ApiConstants.confirmLoginOtp,
        data: {'email': email, 'otp_code': otpCode},
        options: Options(validateStatus: (status) => true),
      );

      final data = response.data as Map<String, dynamic>;

      if (response.statusCode == 200 && data['success'] == true) {
        final userJson = data['user'] as Map<String, dynamic>;
        final token = data['token'] as Map<String, dynamic>;

        final authUser = AuthUser.fromJson({
          ...userJson,
          'token': token,
        });

        await StorageService.saveUserDetails(userJson);
        await StorageService.saveToken(token['access']);
        await StorageService.saveRefreshToken(token['refresh']);

        try {
          await DatabaseHelper().insertAuthUser(authUser);
        } catch (_) {
          // Silently fail database save - user can still login
        }

        return {
          'success': true,
          'user': authUser,
          'token': token,
          'message': data['message'] ?? 'Login successful',
        };
      }

      return {
        'success': false,
        'message': data['message']?.toString() ?? 'Invalid or expired code.',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Something went wrong. Please try again.',
      };
    }
  }

  /// REGISTER
  Future<Map<String, dynamic>> registerUser({
    String? fullname,
    String? email,
    String? phoneNumber,
    required String password,
    required String confirmPassword,
    String? role,
    String? location,
    // Only enforced by the backend once TURNSTILE_SECRET_KEY is configured
    // -- see api.turnstile.verify_token.
    String turnstileToken = '',
  }) async {
    try {
      final encryptedPhone = phoneNumber != null ? encryptMessage(phoneNumber) : null;
      final encryptedPassword = encryptMessage(password);
      final encryptedConfirmPassword = encryptMessage(confirmPassword);

      final Map<String, dynamic> data = {
        'password': encryptedPassword,
        'password_confirmation': encryptedConfirmPassword,
        'turnstile_token': turnstileToken,
      };
      if (fullname != null && fullname.isNotEmpty) {
        data['fullname'] = encryptMessage(fullname);
      }
      if (email != null) data['email'] = email;
      if (phoneNumber != null) data['phone_number'] = encryptedPhone;
      if (role != null) data['role'] = role;
      if (location != null) data['location'] = location;

      final response = await DioClient.client.post(
        ApiConstants.register,
        data: data,
        options: Options(extra: {'showLoader': true}),
      );

      // Return a consistent map for both success and error
      if ((response.statusCode == 200 || response.statusCode == 201) &&
          response.data['success'] == true) {
        return {
          'success': true,
          'message': response.data['message'] ?? 'User registered successfully',
          'data': response.data['user'] ?? {},
          'token': response.data['token'] ?? {},
        };
      } else {
        return {
          'success': false,
          'message': response.data['message'] ?? 'Registration failed',
        };
      }
    } on DioException catch (dioError) {
      // Handle network errors with user-friendly messages
      String errorMessage;

      switch (dioError.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.receiveTimeout:
        case DioExceptionType.sendTimeout:
          errorMessage = 'Connection timeout. Please check your internet connection.';
          break;

        case DioExceptionType.connectionError:
          errorMessage = 'No internet connection. Please check your network settings.';
          break;

        case DioExceptionType.badCertificate:
          errorMessage = 'Security certificate error. Please try again later.';
          break;

        case DioExceptionType.badResponse:
          final statusCode = dioError.response?.statusCode;
          final serverMessage = dioError.response?.data?['message']?.toString();

          if (statusCode == 409) {
            errorMessage = (serverMessage != null && serverMessage.isNotEmpty)
                ? serverMessage
                : 'An account with these details already exists.';
          } else if (statusCode == 422 || statusCode == 400) {
            errorMessage = (serverMessage != null && serverMessage.isNotEmpty)
                ? serverMessage
                : 'Invalid input. Please check your details.';
          } else if (statusCode == 429) {
            errorMessage = 'Too many attempts. Please try again later.';
          } else if (statusCode! >= 500) {
            errorMessage = 'Server error. Please try again later.';
          } else if (serverMessage != null && serverMessage.isNotEmpty) {
            errorMessage = serverMessage;
          } else {
            errorMessage = 'Network error. Please try again.';
          }
          break;

        case DioExceptionType.cancel:
          errorMessage = 'Request cancelled.';
          break;

        default:
          errorMessage = 'Network error. Please check your connection and try again.';
      }

      return {
        'success': false,
        'message': errorMessage,
      };
    } catch (e) {
      // Return failure map instead of throwing
      return {
        'success': false,
        'message': 'Something went wrong. Please try again.',
      };
    }
  }


  /// LOGOUT
  Future<void> logoutUser() async {
    try {
      final token = await StorageService.getToken();
      final refreshToken = await StorageService.getRefreshToken();

      if (token == null || refreshToken == null) {
        throw Exception("No auth token found");
      }

      final response = await DioClient.client.post(
        ApiConstants.logout,
        data: {'refresh': refreshToken},
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Accept': 'application/json',
          },
        ),
      );

      if (response.statusCode == 200 || response.statusCode == 205) {
        // Clear storage
        await StorageService.clearToken();
        await StorageService.clearRefreshToken();
        await StorageService.clearUserDetails();

        // Clear local database tables
        final dbHelper = DatabaseHelper();
        await dbHelper.clearProofs();
        await dbHelper.clearAuthUsers(); // clear users
        await dbHelper.clearAuthData();
        await dbHelper.clearProofSteps();
        await dbHelper.clearCompanyInfo();
        await dbHelper.clearAgents();
      } else {
        throw Exception('Logout failed with status ${response.statusCode}');
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<Map<String, dynamic>> updateUser({
    required int userId,
    required Map<String, dynamic> userData,
  }) async {
    try {
      //  Prepare data ---
      // A plain Map.forEach with an async callback does NOT wait for each
      // iteration's Future before moving on — so the image file (the only
      // branch that actually awaits anything) was still being read when
      // FormData.fromMap() ran right after, and almost always got built
      // without it. A profile photo update therefore silently never
      // reached the backend. Use a for-loop so each await is honored.
      final Map<String, dynamic> formMap = {};

      for (final entry in userData.entries) {
        final key = entry.key;
        final value = entry.value;
        if (value == null || value.toString().isEmpty) continue;

        if (key == 'image') {
          // Handle image file
          formMap[key] = await MultipartFile.fromFile(
            value.toString(),
            filename: value.toString().split('/').last,
          );
        } else if (['fullname', 'email', 'phone_number', 'password', 'location'].contains(key)) {
          // Encrypt sensitive fields
          formMap[key] = encryptMessage(value.toString().trim());
        } else {
          formMap[key] = value.toString();
        }
      }

      // Create FormData ---
      final FormData payload = FormData.fromMap(formMap);

      //  Get auth token ---
      final token = await StorageService.getToken();
      if (token == null) throw Exception("No auth token found");

      // Prepare headers (Dio sets multipart headers automatically) ---
      final headers = {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      };


      // Send PUT request with timeout ---
      final response = await DioClient.client.put(
        ApiConstants.updateUserById(userId),
        data: payload,
        options: Options(
          headers: headers,
          sendTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(seconds: 30),
        ),
      );

      if (response.statusCode == 200) {
        return response.data as Map<String, dynamic>;
      } else {
        throw Exception('Failed to update user: ${response.statusMessage}');
      }
    } catch (e) {

      if (e is DioException) {
        String errorMessage = 'Failed to update user';
        if (e.response?.statusCode == 400) {
          errorMessage = 'Invalid data provided. Please check your information.';
        } else if (e.type == DioExceptionType.connectionTimeout) {
          errorMessage = 'Connection timeout. Please try again.';
        } else if (e.response?.data != null && e.response!.data is Map) {
          final data = e.response!.data as Map<String, dynamic>;
          errorMessage = data['message'] ?? data.toString();
        }

        throw Exception(errorMessage);
      }
      throw Exception('Something went wrong. Please try again.');
    }
  }
  // PASSWORD RESET USING EMAIL

  Future<dynamic> passwordResetRequest({
    required String email,
  }) async {
    try {

      final response = await DioClient.client.post(
        ApiConstants.password_reset_request,
        data: {
          'email': email,
        },
        options: Options(
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
        ),
      );

      return response.data;
    } catch (e) {
      rethrow;
    }
  }

  Future<dynamic> passwordResetConfirm({
    required String token,
    required String newPassword,
  }) async {
    try {
      final response = await DioClient.client.post(
        ApiConstants.password_reset_confirm,
        data: {
          'token': token,
          'new_password': newPassword,
        },
        options: Options(
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
        ),
      );

      return response.data;
    } catch (e, stacktrace) {
      rethrow;
    }
  }

  // PASSWORD RESET USING OTP (in-app flow)

  Future<Map<String, dynamic>> requestPasswordResetOtp({required String email}) async {
    try {
      final response = await Dio().post(
        ApiConstants.password_reset_otp_request,
        data: {'email': email},
        options: Options(
          headers: {'Accept': 'application/json', 'Content-Type': 'application/json'},
          validateStatus: (status) => true,
        ),
      );
      return Map<String, dynamic>.from(response.data);
    } catch (e) {
      return {'success': false, 'message': 'Failed to send reset code. Please try again.'};
    }
  }

  Future<Map<String, dynamic>> confirmPasswordResetOtp({
    required String email,
    required String otpCode,
    required String newPassword,
  }) async {
    try {
      final response = await Dio().post(
        ApiConstants.password_reset_otp_confirm,
        data: {
          'email': email,
          'otp_code': otpCode,
          'new_password': newPassword,
        },
        options: Options(
          headers: {'Accept': 'application/json', 'Content-Type': 'application/json'},
          validateStatus: (status) => true,
        ),
      );
      return Map<String, dynamic>.from(response.data);
    } catch (e) {
      return {'success': false, 'message': 'Failed to reset password. Please try again.'};
    }
  }

  Future<void> deleteAccount() async {
    try {
      final token = await StorageService.getToken(); // Ensure you retrieve the token first

      final response = await DioClient.client.delete(
        ApiConstants.deleteOwnAccount,
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.statusCode == 200 || response.statusCode == 204) {
        await StorageService.clearAll(); // Clear tokens & local data
      } else {
        throw Exception('Failed to delete account');
      }
    } catch (e) {
      rethrow;
    }
  }

  /// Fetches the current user's saved receivers from the backend — this is
  /// the source of truth; a local cache exists only for instant/offline
  /// display, not as the primary store (saved receivers used to live in
  /// local SQLite only and were silently wiped on every reinstall).
  Future<List<Map<String, dynamic>>> getSavedReceivers() async {
    final response = await DioClient.client.get(ApiConstants.savedReceivers);
    final data = response.data['data'];
    return List<Map<String, dynamic>>.from(data ?? []);
  }

  Future<Map<String, dynamic>> createOrTouchSavedReceiver({
    required String name,
    required String phone,
    String? city,
  }) async {
    final response = await DioClient.client.post(
      ApiConstants.savedReceivers,
      data: {
        'name': name,
        'phone': phone,
        if (city != null && city.isNotEmpty) 'city': city,
      },
    );
    return Map<String, dynamic>.from(response.data['data']);
  }

  Future<Map<String, dynamic>> updateSavedReceiver({
    required int id,
    required String name,
    required String phone,
    String? city,
  }) async {
    final response = await DioClient.client.patch(
      ApiConstants.savedReceiverById(id),
      data: {
        'name': name,
        'phone': phone,
        'city': city,
      },
    );
    return Map<String, dynamic>.from(response.data['data']);
  }

  Future<void> deleteSavedReceiver(int id) async {
    await DioClient.client.delete(ApiConstants.savedReceiverById(id));
  }

  Future<void> touchSavedReceiver(int id) async {
    await DioClient.client.post(ApiConstants.touchSavedReceiver(id));
  }

  Future<Proof?> uploadProof(FormData formData) async {
    try {
      final token = await StorageService.getToken();
      if (token == null) throw Exception("No auth token found. Please login again.");

      print('=== API REPOSITORY UPLOAD PROOF ===');
      print('Sending to: ${ApiConstants.uploadProof}');
      print('FormData fields: ${formData.fields.length}');
      print('FormData files: ${formData.files.length}');

      final response = await _dio.post(
        ApiConstants.uploadProof,
        data: formData,
        options: Options(
          headers: {
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
            // DO NOT set Content-Type - Dio will set it for multipart
          },
        ),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        print('Upload successful: ${response.data}');
        final proof = Proof.fromJson(response.data['data']);

        // Save locally for offline use
        await DatabaseHelper().insertProof(proof);

        return proof;
      } else {
        throw Exception('Failed to upload proof. Status: ${response.statusCode}');
      }
    } on DioException catch (e) {

      String errorMessage = 'Failed to upload proof';
      if (e.response?.data != null && e.response!.data is Map) {
        final data = e.response!.data as Map<String, dynamic>;
        errorMessage = data['message'] ?? 'Validation error: ${data['errors'] ?? data}';
      }

      throw Exception(errorMessage);
    } catch (e) {
      print('Unexpected error in uploadProof: $e');
      rethrow;
    }
  }
  /// Edits a proof's own content (amount/receiver/image) while it is still
  /// pending. Mirrors uploadProof's plain (unencrypted) multipart
  /// convention rather than updateProofStatus's encrypted JSON one, since
  /// this is the same create-like content, just as a PATCH.
  Future<Proof?> updateProof({
    required int proofId,
    required Map<String, String> fields,
    String? imagePath,
  }) async {
    try {
      final token = await StorageService.getToken();
      if (token == null) throw Exception("No auth token found. Please login again.");

      final formMap = <String, dynamic>{...fields};
      if (imagePath != null && imagePath.isNotEmpty) {
        formMap['image'] = await MultipartFile.fromFile(
          imagePath,
          filename: imagePath.split('/').last,
        );
      }

      final response = await _dio.patch(
        ApiConstants.updateProof(proofId),
        data: FormData.fromMap(formMap),
        options: Options(
          headers: {
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        final proof = Proof.fromJson(response.data['data']);
        await DatabaseHelper().insertProof(proof);
        return proof;
      }

      throw Exception(response.data?['message'] ?? 'Failed to update proof.');
    } on DioException catch (e) {
      if (e.response?.statusCode == 409) {
        throw Exception(e.response?.data?['message'] ??
            'This payment proof can no longer be edited because staff have started processing it.');
      }

      String errorMessage = 'Failed to update proof';
      if (e.response?.data != null && e.response!.data is Map) {
        final data = e.response!.data as Map<String, dynamic>;
        errorMessage = data['message'] ?? 'Validation error: ${data['errors'] ?? data}';
      }

      throw Exception(errorMessage);
    }
  }

  Future<List<Proof>> fetchAllProofs({bool forceRefresh = false}) async {
    final localProofs = await DatabaseHelper().getAllProofs();

    // Return local immediately if available
    if (localProofs.isNotEmpty && !forceRefresh) {
      // Fire and forget API sync
      _syncWithApi();
      return localProofs;
    }

    return _syncWithApi();
  }

  Future<List<Proof>> _syncWithApi() async {
    try {
      final token = await StorageService.getToken();
      if (token == null) throw Exception("No auth token found.");

      final response = await Dio().get(
        ApiConstants.proofs,
        options: Options(headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        }),
      );

      if (response.statusCode == 200) {
        final List<dynamic> jsonList = response.data['data'];
        final proofs = jsonList.map((json) => Proof.fromJson(json)).toList();

        await DatabaseHelper().insertProofList(proofs);
        return proofs;
      } else {
        throw Exception("Failed to fetch proofs.");
      }
    } catch (e) {
      print("⚠️ Error fetching proofs: $e");
      return await DatabaseHelper().getAllProofs();
    }
  }



  Future<Map<String, dynamic>> searchUserByPhone(String phoneNumber) async {
    try {
      final token = await StorageService.getToken();

      final response = await DioClient.client.get(
        ApiConstants.searchUserByPhone,
        queryParameters: {'phone_number': phoneNumber},
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
        ),
      );

      // Return whatever the API sends
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      // If API returns 404 or other errors, just return success: false
      return {
        'success': false,
        'message': e.response?.data['message'] ?? 'User not found',
      };
    } catch (e) {
      // Unexpected errors
      return {
        'success': false,
        'message': 'Something went wrong while searching. Please try again.',
      };
    }
  }

  Future<Proof?> updateProofStatus({
    required int proofId,
    required String status,
    String? statusNote,
  }) async {
    try {
      final token = await StorageService.getToken();
      if (token == null) {
        throw Exception("No auth token found. Please login again.");
      }

      // Encrypt text fields only
      final encryptedStatus = encryptMessage(status);
      final encryptedStatusNote = statusNote != null ? encryptMessage(statusNote) : null;

      final Map<String, dynamic> data = {
        'status': encryptedStatus,
        if (encryptedStatusNote != null) 'status_note': encryptedStatusNote,
      };

      print('Updating proof status with data:');
      print('Status: [ENCRYPTED]');
      print('Status Note: ${statusNote != null ? '[ENCRYPTED]' : 'null'}');

      final url = ApiConstants.updateProofStatus(proofId);

      final response = await DioClient.client.post(
        url,
        data: data,
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
          extra: {'showLoader': true},
        ),
      );

      if (response.statusCode == 200) {
        if (response.data['success'] == true) {
          // Delivery confirmation deletes the proof server-side (converted
          // into a Transaction) — an explicit flag, not fragile message-text
          // matching, since the actual message never contained "deleted".
          if (response.data['proof_deleted'] == true) {
            return null;
          }
          return Proof.fromJson(response.data['data']);
        } else {
          throw Exception(response.data['message'] ?? 'Update failed');
        }
      } else {
        throw Exception('Failed to update proof status. Status: ${response.statusCode}');
      }
    } on DioException catch (e) {
      print('Dio Error: ${e.type}');
      print('Message: ${e.message}');
      print('Response: ${e.response?.data}');

      String errorMessage = 'Failed to update proof status';
      if (e.response?.data != null && e.response!.data is Map) {
        final data = e.response!.data as Map<String, dynamic>;
        errorMessage = data['message'] ?? e.message ?? 'API Error';
      }

      throw Exception(errorMessage);
    } catch (e) {
      print('Unexpected error: $e');
      throw Exception('Something went wrong. Please try again.');
    }
  }

  // Fetch proof updates for a given user ID
  Future<List<dynamic>> fetchProofUpdates() async {
    try {
      // Get the saved token from storage
      final token = await StorageService.getToken(); // make sure you store it at login

      if (token == null || token.isEmpty) {
        throw Exception('No auth token found. User might not be logged in.');
      }

      final response = await DioClient.client.get(
        ApiConstants.proofs,
        options: Options(
          headers: {
            'Authorization': 'Bearer $token', // add your token here
            'Accept': 'application/json',
          },
        ),
      );

      if (response.statusCode == 200) {
        final data = response.data['data'] as List<dynamic>;
        return data;
      } else {
        throw Exception('Failed to fetch proof updates. Status: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Could not load the latest updates. Please try again.');
    }
  }



  Future<List<Agent>> getAgents({bool forceRefresh = false}) async {
    // Try loading from local DB first
    final localData = await DatabaseHelper().getAllAgents();
    if (localData.isNotEmpty && !forceRefresh) {
      return localData; // return cached data
    }

    try {
      // Fetch from API
      final response = await DioClient.client.get(
        ApiConstants.agents,
        options: Options(extra: {'showLoader': false}),
      );

      if (response.statusCode == 200) {
        final data = response.data['data'] as List;
        final agentsList = data.map((j) => Agent.fromJson(j)).toList();

        // Save to local DB
        await DatabaseHelper().clearAgents();
        await DatabaseHelper().insertAgentList(agentsList);

        return agentsList;
      } else {
        throw Exception('Failed to fetch agents from server');
      }
    } on DioException catch (e) {
      // On API error, fallback to local DB
      if (localData.isNotEmpty) {
        return localData;
      }
      final serverMessage = e.response?.data is Map ? e.response?.data['message']?.toString() : null;
      throw Exception(serverMessage ?? 'Could not load agents. Please try again.');
    } catch (e) {
      //Any other unexpected errors
      if (localData.isNotEmpty) {
        return localData;
      }
      throw Exception('Could not load agents. Please try again.');
    }
  }


  // Fetch countries directly from API
  Future<List<Country>> fetchCountriesFromApi() async {
    try {
      final response = await DioClient.client.get(
        ApiConstants.countries,
        options: Options(extra: {'showLoader': false}),
      );

      if (response.statusCode == 200) {
        final data = response.data as List; // assuming API returns a list
        return data.map((json) => Country.fromJson(json)).toList();
      } else {
        throw Exception('Failed to fetch countries from server');
      }
    } on DioException catch (e) {
      final serverMessage = e.response?.data is Map ? e.response?.data['message']?.toString() : null;
      throw Exception(serverMessage ?? 'Could not load countries. Please try again.');
    } catch (e) {
      throw Exception('Could not load countries. Please try again.');
    }
  }

  // Fetch charge rules from backend
  Future<List<Map<String, dynamic>>> fetchChargeRules() async {
    try {
      final response = await DioClient.client.get(
        ApiConstants.chargeRules,
        options: Options(
          extra: {'showLoader': true}, // show loader while fetching
          headers: {
            'Accept': 'application/json',
          },
        ),
      );

      if (response.statusCode == 200) {
        final data = response.data as List; // directly cast the response as List
        return data.map((json) => json as Map<String, dynamic>).toList();
      } else {
        throw Exception('Failed to fetch charge rules from server');
      }
    } on DioException catch (e) {
      final serverMessage = e.response?.data is Map ? e.response?.data['message']?.toString() : null;
      throw Exception(serverMessage ?? 'Could not load charge rules. Please try again.');
    } catch (e) {
      throw Exception('Could not load charge rules. Please try again.');
    }
  }


  /// Fetch all company info sections
  Future<List<CompanyInfo>> getCompanyInfo({bool forceRefresh = false}) async {
    final localData = await DatabaseHelper().getAllCompanyInfo();
    if (localData.isNotEmpty && !forceRefresh) {
      return localData; // return offline data
    }

    try {
      final response = await DioClient.client.get(
        ApiConstants.company_info,
        options: Options(extra: {'showLoader': false}),
      );

      if (response.statusCode == 200) {
        final data = response.data['data'] as List;
        final infoList = data.map((json) => CompanyInfo.fromJson(json)).toList();

        // save to local DB
        await DatabaseHelper().clearCompanyInfo();
        await DatabaseHelper().insertCompanyInfoList(infoList);

        return infoList;
      } else {
        throw Exception('Failed to fetch company info');
      }
    } catch (e) {
      return localData; // fallback offline
    }
  }

  /// GET all announcements
  Future<Map<String, dynamic>> getAnnouncements() async {
    try {
      final response = await DioClient.client.get(
        ApiConstants.get_announcements,
        options: Options(extra: {'showLoader': true}),
      );

      if (response.statusCode == 200) {
        return {
          'success': true,
          'data': response.data, // list of announcements
          'message': 'Fetched successfully',
        };
      } else {
        return {
          'success': false,
          'message': 'Failed to fetch announcements',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Could not load announcements. Please try again.',
      };
    }
  }

  Future<List<TransactionModel>> getTransactions({
    int page = 1,
    int pageSize = 10,
    bool forceRefresh = false,
  }) async {
    final localData = await DatabaseHelper().getAllTransactions();

    // If we have local data and not forcing refresh, return cached data
    if (localData.isNotEmpty && !forceRefresh) {
      return localData;
    }

    try {
      final response = await DioClient.client.get(
        ApiConstants.getTransactions,
        queryParameters: {
          'page': page,
          'page_size': pageSize,
        },
        options: Options(extra: {'showLoader': true}),
      );

      if (response.statusCode == 200) {
        final List list = response.data['data'];

        final transactions = list
            .map((json) => TransactionModel.fromJson(json))
            .toList();

        // Save into local DB
        await DatabaseHelper().clearTransactions();
        await DatabaseHelper().insertTransactionList(transactions);

        return transactions;
      } else {
        throw Exception('Failed to fetch transactions');
      }
    } catch (e) {
      // fallback offline
      return localData;
    }
  }
  /// POST: Create announcement
  Future<Map<String, dynamic>> createAnnouncement({
    required String title,
    String? description,
    String? imagePath,
  }) async {
    try {
      FormData formData = FormData.fromMap({
        'title': title,
        if (description != null) 'description': description,
        if (imagePath != null)
          'image': await MultipartFile.fromFile(imagePath, filename: path.basename(imagePath)),
      });

      final response = await DioClient.client.post(
        ApiConstants.create_announcement,
        data: formData,
        options: Options(
          extra: {'showLoader': true},
          validateStatus: (_) => true,
        ),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return {
          'success': true,
          'data': response.data,
          'message': 'Announcement created successfully',
        };
      } else {
        if (response.data is Map<String, dynamic>) {
          return {
            'success': false,
            'message': response.data['message'] ?? 'Creation failed',
            'statusCode': response.statusCode,
          };
        } else {
          return {
            'success': false,
            'message': response.data.toString(),
            'statusCode': response.statusCode,
          };
        }
      }
    } on DioException catch (dioError) {
      final data = dioError.response?.data;
      final serverMessage = data is Map ? data['message']?.toString() : null;
      return {
        'success': false,
        'message': serverMessage ?? 'Could not create the announcement. Please try again.',
        'statusCode': dioError.response?.statusCode,
      };
    } catch (e, stack) {
      print("[ERROR] $e");
      print(stack);
      return {
        'success': false,
        'message': 'Could not create the announcement. Please try again.',
      };
    }
  }



  Future<Map<String, dynamic>> editAnnouncement({
    required int id,
    String? title,
    String? description,
    String? imagePath,
  }) async {
    try {
      print("[DEBUG] Editing announcement with id: $id");
      print("[DEBUG] Title: $title, Description: $description, ImagePath: $imagePath");

      FormData formData = FormData.fromMap({
        if (title != null) 'title': title,
        if (description != null) 'description': description,
        if (imagePath != null)
          'image': await MultipartFile.fromFile(imagePath, filename: 'announcement.jpg'),
      });

      final response = await DioClient.client.patch(
        ApiConstants.edit_announcement(id),
        data: formData,
        options: Options(
          extra: {'showLoader': true},
          validateStatus: (status) => true, // handle status manually
        ),
      );
      if (response.statusCode == 200) {
        return {
          'success': true,
          'data': response.data,
          'message': 'Announcement updated successfully',
        };
      } else {
        return {
          'success': false,
          'message': response.data != null && response.data['message'] != null
              ? response.data['message']
              : 'Update failed',
        };
      }
    } catch (e, st) {
      print("[ERROR] Failed to edit announcement: $e");
      print(st);
      return {
        'success': false,
        'message': 'Could not update the announcement. Please try again.',
      };
    }
  }


  /// DELETE: Announcement
  Future<Map<String, dynamic>> deleteAnnouncement(int id) async {
    try {

      final response = await DioClient.client.delete(
        ApiConstants.delete_announcement(id),
        options: Options(
          extra: {'showLoader': true},
          validateStatus: (status) => true,
        ),
      );
      if (response.statusCode == 204 || response.statusCode == 200) {
        return {
          'success': true,
          'message': 'Announcement deleted successfully',
        };
      } else {
        return {
          'success': false,
          'message': response.data != null && response.data['message'] != null
              ? response.data['message']
              : 'Deletion failed',
        };
      }
    } catch (e, st) {
      return {
        'success': false,
        'message': 'Could not delete the announcement. Please try again.',
      };
    }
  }

  /// Fetch proof steps (with offline cache)
  Future<List<ProofStep>> getUploadProofSteps({bool forceRefresh = false}) async {
    // Read from local DB
    final localData = await DatabaseHelper().getAllProofSteps();

    if (localData.isNotEmpty && !forceRefresh) {
      return localData;
    }

    try {
      final response = await DioClient.client.get(
        ApiConstants.upload_proof_steps,
        options: Options(extra: {'showLoader': false}),
      );

      if (response.statusCode == 200) {
        // API RETURNS A RAW LIST
        final list = response.data as List;

        final steps = list.map((json) => ProofStep.fromJson(json)).toList();

        // Save into local DB
        await DatabaseHelper().clearProofSteps();
        await DatabaseHelper().insertProofStepsList(steps);

        return steps;
      } else {
        throw Exception("Failed to fetch proof steps");
      }
    } catch (e) {
      // fallback offline
      return localData;
    }
  }

  Future<Map<String, dynamic>> getWhatsAppContact({bool forceRefresh = false}) async {
    try {
      // 1. FIRST: try local DB
      final local = await DatabaseHelper().getWhatsAppContactsLocal();

      if (local.isNotEmpty && !forceRefresh) {
        return {
          'success': true,
          'data': local.map((e) => {
            'id': e.id,
            'name': e.name,
            'phone_number': e.phoneNumber,
          }).toList(),
        };
      }

      // 2. fallback: API call
      final response = await DioClient.client.get(
        ApiConstants.getWhatsAppContact,
        options: Options(
          extra: {'showLoader': false},
          validateStatus: (status) => true,
        ),
      );

      if (response.statusCode == 200 && response.data != null) {
        final responseData = response.data;

        if (responseData['success'] == true) {
          final data = responseData['data'] ?? [];

          // save offline
          final contacts = (data as List)
              .map((e) => WhatsAppContact.fromJson(e))
              .toList();

          await DatabaseHelper().clearWhatsAppContacts();
          await DatabaseHelper().insertWhatsAppContacts(contacts);

          return {
            'success': true,
            'data': data,
          };
        }
      }

      return {
        'success': false,
        'message': 'Server error: ${response.statusCode}',
      };
    } catch (e) {
      // 3. FINAL fallback: offline DB
      final local = await DatabaseHelper().getWhatsAppContactsLocal();

      return {
        'success': local.isNotEmpty,
        'data': local.map((e) => {
          'id': e.id,
          'name': e.name,
          'phone_number': e.phoneNumber,
        }).toList(),
        'message': 'Offline mode',
      };
    }
  }

  /// GENERATE OTP
  Future<Map<String, dynamic>> generateOtp({
    required String email,
  }) async {
    try {
      final response = await DioClient.client.post(
        ApiConstants.otp_generate,
        data: {
          "email": email,
        },
        options: Options(
          extra: {'showLoader': true},
          validateStatus: (status) => true,
        ),
      );
      debugPrint("📩 STATUS CODE: ${response.statusCode}");
      debugPrint("📩 RESPONSE DATA: ${response.data}");

      if (response.statusCode == 201) {
        return {
          'success': true,
          'message': response.data['message'],
        };
      } else {
        return {
          'success': false,
          'message': response.data?['message'] ?? 'Failed to generate OTP',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Could not send the verification code. Please try again.',
      };
    }
  }

  /// VERIFY OTP
  Future<Map<String, dynamic>> verifyOtp({
    required String email,
    required String otpCode,
  }) async {
    try {
      final response = await DioClient.client.post(
        ApiConstants.otp_validate,
        data: {
          "email": email,
          "otp_code": otpCode,
        },
        options: Options(
          extra: {'showLoader': true},
          validateStatus: (status) => true,
        ),
      );

      if (response.statusCode == 200) {
        return {
          'success': true,
          'message': response.data['message'],
        };
      } else {
        return {
          'success': false,
          'message': response.data?['message'] ?? 'OTP verification failed',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Could not verify the code. Please try again.',
      };
    }
  }

  // SUPPORT CHATBOT (Bil Assistant)

  /// Opens a new conversation with its first message and returns it with
  /// the bot's reply already appended.
  Future<SupportConversation> startSupportConversation(String body) async {
    try {
      final response = await DioClient.client.post(
        ApiConstants.supportConversations,
        data: {'body': body},
      );
      return SupportConversation.fromJson(
        Map<String, dynamic>.from(response.data['data']),
      );
    } on DioException catch (e) {
      throw Exception(_supportErrorMessage(e));
    }
  }

  /// Sends a follow-up message in an existing conversation and returns the
  /// conversation with the bot's reply already appended.
  Future<SupportConversation> addSupportMessage({
    required int conversationId,
    required String body,
  }) async {
    try {
      final response = await DioClient.client.post(
        ApiConstants.supportConversationMessages(conversationId),
        data: {'body': body},
      );
      return SupportConversation.fromJson(
        Map<String, dynamic>.from(response.data['data']),
      );
    } on DioException catch (e) {
      throw Exception(_supportErrorMessage(e));
    }
  }

  String _supportErrorMessage(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['message'] != null) {
      return data['message'].toString();
    }
    return "Could not reach the assistant. Please try again.";
  }
}
