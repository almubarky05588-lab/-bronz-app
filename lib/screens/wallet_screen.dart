import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../core/store_api.dart';
import '../core/store_bridge.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import 'checkout_screen.dart';
import 'login_screen.dart';

/// «محفظتي»: رصيد العميل وحركاته من صفحة المحفظة في المتجر نفسه
/// (العميل داخل بحسابه، فما يشوف إلا محفظته).
class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  static final _host = Uri.parse(storeUrl).host;
  static const _walletUrl = '$storeUrl/wallet';

  late final WebViewController _c;
  bool _covered = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _c = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(BronzColors.bg)
      ..enableZoom(false)
      ..setNavigationDelegate(NavigationDelegate(
        onNavigationRequest: _onNavigation,
        onPageFinished: _onFinished,
        onWebResourceError: (e) {
          if (e.isForMainFrame == true && mounted) {
            setState(() => _error = 'تعذّر فتح المحفظة، تأكد من الاتصال وحاول مرة ثانية');
          }
        },
      ));
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    setState(() {
      _error = null;
      _covered = true;
    });
    try {
      if (!await StoreApi.isLoggedIn()) {
        if (!mounted) return;
        final ok = await LoginScreen.open(context);
        if (!ok) {
          if (mounted) Navigator.of(context).pop();
          return;
        }
      }
      await _c.loadRequest(Uri.parse(_walletUrl));
    } catch (_) {
      if (mounted) setState(() => _error = 'تعذّر فتح المحفظة، حاول مرة ثانية');
    }
  }

  NavigationDecision _onNavigation(NavigationRequest req) {
    final u = Uri.tryParse(req.url);
    if (u == null) return NavigationDecision.prevent;
    if (!req.url.startsWith('http')) {
      launchUrl(u, mode: LaunchMode.externalApplication);
      return NavigationDecision.prevent;
    }
    // نبقى داخل صفحات المحفظة فقط — أي صفحة ثانية من الموقع نرجع منها للتطبيق
    final inStore = u.host.endsWith(_host);
    if (inStore && !u.path.contains('wallet') && !u.path.contains('login')) {
      if (mounted) Navigator.of(context).pop();
      return NavigationDecision.prevent;
    }
    return NavigationDecision.navigate;
  }

  Future<void> _onFinished(String url) async {
    try {
      await _c.runJavaScript(storePageCleanJs);
    } catch (_) {}
    await Future.delayed(const Duration(milliseconds: 200));
    if (mounted && _covered) setState(() => _covered = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('محفظتي', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          IconButton(
            tooltip: 'تحديث',
            icon: const Icon(Ph.arrowClockwise),
            onPressed: () {
              setState(() => _covered = true);
              _c.reload();
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _c),
          if (_covered && _error == null)
            Container(
              color: BronzColors.bg,
              alignment: Alignment.center,
              child: const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 34,
                    height: 34,
                    child: CircularProgressIndicator(strokeWidth: 2.6, color: BronzColors.ink),
                  ),
                  SizedBox(height: 18),
                  Text('نفتح محفظتك…', style: TextStyle(fontSize: 15)),
                ],
              ),
            ),
          if (_error != null)
            Container(color: BronzColors.bg, child: ErrorView(message: _error!, onRetry: _start)),
        ],
      ),
    );
  }
}
