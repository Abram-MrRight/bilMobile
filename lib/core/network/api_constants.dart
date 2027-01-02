class ApiConstants {
  // 🌐 Base URL

  // Flip to false when pointing baseUrl back at production. The RSA keys
  // used for encryption must match whichever backend is active — see
  // ApiRepository.encryptMessage, which picks the matching public key.
  static const bool useLocalBackend = false;

  // Local backend on the same WiFi — your machine's current LAN IP.
  // Run the Django server reachable on the LAN with:
  //   python manage.py runserver 0.0.0.0:8000
  // static const String baseUrl = 'http://192.168.43.58:8000/api';
  // static const String publicBaseUrl = 'http://192.168.43.58:8000';

  // Production
  static const String baseUrl ='https://bil.atong-abraham.site/api';
  static const String publicBaseUrl ='https://bil.atong-abraham.site';

  // Android emulator (backend on the same dev machine)
  // static const String baseUrl ='http://10.0.2.2:8000/api';
  // static const String publicBaseUrl ='http://10.0.2.2:8000';

  // 🔐 AUTHENTICATION

  /// POST: Login with phone_number & password
  static const String login = '$baseUrl/auth/login/';

  /// POST: Register with phone/email + password
  static const String register = '$baseUrl/auth/register/';
  static const String otp_generate = '$baseUrl/otp_generate/';
  static const String otp_validate = '$baseUrl/otp_verify/';

  /// POST: Login using a token (Sanctum-protected)
  static const String loginWithToken = '$baseUrl/auth/login_with_token';

  /// GET: Logout (Sanctum-protected)
  static const String logout = '$baseUrl/auth/logout/';

  /// POST: Exchange a refresh token for a new access token
  static const String refreshToken = '$baseUrl/auth/token/refresh/';

  /// POST: Finish a login that required an OTP (currently: staff accounts)
  static const String confirmLoginOtp = '$baseUrl/auth/login/otp/confirm/';

  // USERS

// GET: List all users
  static const String users = '$baseUrl/users/';

// GET: Get single user by ID
  static String getUserById(int id) => '$baseUrl/users/$id/';

// PUT: Update user by ID
  static String updateUserById(int id) => '$baseUrl/users/$id/update/';

// DELETE: Delete own account
  static const String deleteOwnAccount = '$baseUrl/users/delete/';

  // SAVED RECEIVERS

  /// GET: list the current user's saved receivers / POST: create one
  static const String savedReceivers = '$baseUrl/receivers/';

  /// PUT/PATCH: update a saved receiver / DELETE: remove it
  static String savedReceiverById(int id) => '$baseUrl/receivers/$id/';

  /// POST: bump a saved receiver's last-used timestamp
  static String touchSavedReceiver(int id) => '$baseUrl/receivers/$id/touch/';

//  POST: Upload profile image (if implemented)
  static const String uploadProfileImage = '$baseUrl/users/upload-profile-image/';

  /// POST: Update user device token
  static const String updateDeviceToken = '$baseUrl/users/device-token';

  // GET: Get single contact by ID
  static String getWhatsAppContact = '$baseUrl/get_whatsapp_contact/';

  // UPLOAD PROOFS
  static const String proofs = '$baseUrl/proof_list/'; // For fetching proofs
  static const String uploadProof = '$baseUrl/proofs/'; // For uploading proof

  // transactions
  static const String getTransactions = '$baseUrl/transactions/'; // For fetching transactions

//  STATUS UPDATES
  static String updateProofStatus(int id) => '$baseUrl/proofs/$id/status/';
  static String markProofAsRead(int id) => '$baseUrl/proofs/$id/read/';

  /// PATCH: edit a proof's own content (amount/receiver/image) -- only
  /// accepted by the backend while the proof is still 'pending'.
  static String updateProof(int id) => '$baseUrl/proofs/$id/edit/';


  // TRANSACTIONS

  /// GET: All transactions
  static const String transactions = '$baseUrl/transactions';

  /// GET: Transaction by ID / DELETE: Remove transaction
  static String transactionById(int id) => '$baseUrl/transactions/$id';

    /// POST: Mark all messages in a chat as read
  static String markMessagesAsRead(int chatId) => '$baseUrl/chat_message/$chatId/mark-as-read';

  ///search user by contact 
  static const String searchUserByPhone = '$baseUrl/search_contact';


  static String company_info = '$baseUrl/company_info';
  static String agents = '$baseUrl/agents';


  //country
  static String countries = '$baseUrl/countries';

  static String chargeRules = '$baseUrl/charge_rules';


  /// GET: All announcements
  static const String get_announcements = '$baseUrl/announcements';
  /// GET: Create announcements
  static const String create_announcement = '$baseUrl/announcements/';

  /// Edit announcement
  static String edit_announcement(int id) => '$baseUrl/announcements/$id/';
  /// Delete announcement
  static String delete_announcement(int id) => '$baseUrl/announcements/$id/';

  // SUPPORT CHATBOT (Bil Assistant)

  /// POST: start a new chatbot conversation with its first message
  static const String supportConversations = '$baseUrl/support/conversations/';

  /// POST: send a follow-up message in an existing conversation
  static String supportConversationMessages(int id) =>
      '$baseUrl/support/conversations/$id/messages/';

  /// Backend-hosted page carrying the Cloudflare Turnstile widget, loaded
  /// inside a WebView on the login/register forms -- see
  /// core/widgets/turnstile_inline_widget.dart. Must be a real origin, not
  /// an inline loadHtmlString() page, since Cloudflare checks the widget's
  /// hostname against what's configured for the site key.
  static const String turnstileChallengeUrl = '$publicBaseUrl/turnstile/challenge/';

  static const String upload_proof_steps = '$baseUrl/upload_proof_steps/';
  static const String password_reset_request = '$baseUrl/password-reset/request/';
  static const String password_reset_confirm = '$baseUrl/password-reset/confirm/';

  /// POST: Send an OTP code to reset a password (in-app flow, replaces the
  /// email-link based password_reset_request/confirm pair above for mobile)
  static const String password_reset_otp_request = '$baseUrl/password-reset/otp/request/';
  static const String password_reset_otp_confirm = '$baseUrl/password-reset/otp/confirm/';



  /// Handles different path formats from backend
  static String getFullMediaUrl(String? path, {String defaultPath = 'media/default.png'}) {
    if (path == null || path.isEmpty) {
      return '${ApiConstants.publicBaseUrl}/$defaultPath';
    }

    // Case 1: Already a full URL
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return path;
    }

    // Case 2: Starts with /media/ (common Django format)
    if (path.startsWith('/media/')) {
      return '${ApiConstants.publicBaseUrl}$path';
    }

    // Case 3: Starts with media/ (without leading slash)
    if (path.startsWith('media/')) {
      return '${ApiConstants.publicBaseUrl}/$path';
    }

    // Case 4: Just a filename - assume it's in default media folder
    if (!path.contains('/')) {
      return '${ApiConstants.publicBaseUrl}/media/$path';
    }

    // Case 5: Any other format - just prepend base URL
    return '${ApiConstants.publicBaseUrl}/$path';
  }
  static String getCompanyLogoUrl(
      String? path, {
        String placeholderAsset = 'assets/images/logo_placeholder.png',
      }) {
    if (path == null || path.isEmpty) {
      return placeholderAsset;
    }

    String url = path;

    // Already full URL
    if (url.startsWith('http://') || url.startsWith('https://')) {
      return url;
    }

    // Normalize leading slash
    if (url.startsWith('/')) {
      url = url.substring(1);
    }

    return '$publicBaseUrl/$url';
  }

  /// Handles proof image URLs and placeholders
  static String getProofImageUrl(
      String? path, {
        String placeholder = 'media/proofs/placeholder.png',
      }) {
    if (path == null || path.isEmpty) {
      return '$publicBaseUrl/$placeholder';
    }

    String url = path;

    // Already full URL
    if (url.startsWith('http://') || url.startsWith('https://')) {
      return url;
    }

    // Normalize leading slash
    if (url.startsWith('/')) {
      url = url.substring(1);
    }

    return '$publicBaseUrl/$url';
  }
}
