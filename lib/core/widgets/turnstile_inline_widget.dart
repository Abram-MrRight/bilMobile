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

  /// Our own challenge page's URI, so onHttpError can tell "our page failed
  /// to load" apart from Cloudflare's sub-resource requests -- and apart
  /// from the browser's own incidental same-host requests (e.g. Chromium
  /// auto-requesting /favicon.ico, which 404s since Django has no route
  /// for it but isn't a real failure). Matched on host + path, not host
  /// alone.
  static final Uri _challengeUri = Uri.parse(ApiConstants.turnstileChallengeUrl);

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
          // Turnstile's widget footer has "Privacy"/"Help" links pointing
          // at www.cloudflare.com / support pages. They open target="_blank",
          // but this WebView has no new-window handler, so the platform
          // falls back to navigating this same tiny widget to a full
          // Cloudflare marketing page. Only our own challenge page and
          // Cloudflare's actual verification iframe (challenges.cloudflare.com)
          // need to load here -- everything else is a footer link, blocked.
          onNavigationRequest: (request) {
            final uri = Uri.tryParse(request.url);
            if (uri == null) return NavigationDecision.prevent;

            // Turnstile's interactive/managed challenge renders inside an
            // about:srcdoc (sometimes about:blank) iframe on iOS rather than
            // a real HTTPS navigation -- WKWebView enforces this delegate
            // per-frame (unlike Android, which only intercepts the main
            // frame), so without this the widget blocks its own challenge
            // iframe and hangs on "Verifying..." forever, Apple-only.
            final isAboutFrame = uri.scheme == 'about';
            final isOwnChallengePage =
                uri.host == _challengeUri.host && uri.path == _challengeUri.path;
            final isCloudflareChallengePlatform =
                uri.host == 'challenges.cloudflare.com' ||
                    uri.host.endsWith('.challenges.cloudflare.com');

            return (isAboutFrame || isOwnChallengePage || isCloudflareChallengePlatform)
                ? NavigationDecision.navigate
                : NavigationDecision.prevent;
          },
          // Turnstile's own widget makes background sub-requests to
          // challenges.cloudflare.com (telemetry/analytics beacons) that
          // routinely 401 or fail DNS lookup on some networks -- harmless
          // noise the widget tolerates internally (a real browser never
          // surfaces these as page errors). Only the challenge page's own
          // origin failing to load is fatal; anything else is ignored so a
          // flaky Cloudflare sub-resource doesn't kill a working widget.
          onHttpError: (error) {
            final uri = error.request?.uri;
            final isChallengePage = uri != null &&
                uri.host == _challengeUri.host &&
                uri.path == _challengeUri.path;
            if (!isChallengePage) {
              debugPrint(
                'TurnstileInlineWidget: ignoring sub-resource HTTP error '
                '(status ${error.response?.statusCode}, uri $uri)',
              );
              return;
            }
            debugPrint(
              'TurnstileInlineWidget: FATAL HTTP error loading challenge '
              'page -- status ${error.response?.statusCode}, uri $uri',
            );
            _failSilently();
          },
          onWebResourceError: (error) {
            if (error.isForMainFrame == false) {
              debugPrint(
                'TurnstileInlineWidget: ignoring sub-resource error -- '
                'code ${error.errorCode}, description "${error.description}", '
                'url ${error.url}',
              );
              return;
            }
            debugPrint(
              'TurnstileInlineWidget: FATAL resource error loading challenge '
              'page -- code ${error.errorCode}, type ${error.errorType}, '
              'description "${error.description}", url ${error.url}',
            );
            _failSilently();
          },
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
