import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../network/api_constants.dart';

/// Inline Cloudflare Turnstile widget -- embedded directly in the
/// login/register form (small, fixed-height WebView) rather than a
/// separate full-screen step, so verification resolves quietly in the
/// background while the user is still filling in the form, same as the
/// widget on the web dashboard login page. Turnstile has no official
/// Flutter SDK; this loads a real backend-hosted page
/// (api.views_turnstile.TurnstileChallengeView) rather than inline HTML,
/// since Cloudflare checks the widget's hostname against what's
/// configured for this site key.
///
/// If TURNSTILE_SITE_KEY isn't configured yet on the backend, the
/// challenge page never calls back with a token -- forms must not block
/// submission on one (the backend itself no-ops the check while
/// unconfigured; see api.turnstile.verify_token).
class TurnstileInlineWidget extends StatefulWidget {
  const TurnstileInlineWidget({super.key, required this.onToken});

  /// Called with the resolved token, or null if verification failed or
  /// expired (Turnstile tokens are only valid for a few minutes).
  final ValueChanged<String?> onToken;

  @override
  State<TurnstileInlineWidget> createState() => _TurnstileInlineWidgetState();
}

class _TurnstileInlineWidgetState extends State<TurnstileInlineWidget> {
  late final WebViewController _controller;
  bool _loading = true;

  /// Set when the challenge page itself fails to load (network error, or
  /// the server/Cloudflare returning a non-2xx status -- e.g. a backend
  /// outage). The WebView renders whatever HTML it receives verbatim, so
  /// without this we'd show Cloudflare's own branded error page (its
  /// "Bad gateway" text and cloudflare.com link) directly inside the
  /// app's login/register form. Once set, the WebView is hidden in favor
  /// of a quiet placeholder, and verification is treated as unavailable
  /// (onToken(null)) -- forms must still be submittable without one; see
  /// this widget's class doc.
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.transparent)
      ..addJavaScriptChannel(
        'TurnstileChannel',
        onMessageReceived: (message) {
          final token = message.message.isEmpty ? null : message.message;
          widget.onToken(token);
          // Expired/error -- fetch a fresh challenge automatically rather
          // than leaving the form permanently unable to submit.
          if (token == null) {
            if (mounted) setState(() => _loading = true);
            _controller.reload();
          }
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (mounted) setState(() => _loading = false);
          },
          onHttpError: (error) => _failSilently(),
          onWebResourceError: (error) => _failSilently(),
        ),
      )
      ..loadRequest(Uri.parse(ApiConstants.turnstileChallengeUrl));
  }

  void _failSilently() {
    if (!mounted || _hasError) return;
    setState(() {
      _loading = false;
      _hasError = true;
    });
    widget.onToken(null);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 65,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (!_hasError) WebViewWidget(controller: _controller),
          if (_loading && !_hasError)
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          if (_hasError)
            Text(
              'Verification unavailable',
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
            ),
        ],
      ),
    );
  }
}
