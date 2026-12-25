import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../core/push.dart';
import '../core/store_bridge.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

/// تسجيل الدخول عبر نافذة سلة الرسمية (نفس اللي في الموقع):
/// سلة غيّرت نظام التحقق لنظام جديد، فالرمز يوصل فقط من نافذتها.
/// الصفحة تُفتح داخل التطبيق، وبعد الدخول تتشارك الجلسة مع المتجر المخفي تلقائيًا.
/// يُرجع true عند نجاح الدخول.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  static Future<bool> open(BuildContext context) async {
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(fullscreenDialog: true, builder: (_) => const LoginScreen()),
    );
    return ok ?? false;
  }

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late final WebViewController _web;
  Timer? _poll;
  bool _loading = true;
  bool _finishing = false;
  bool _started = false; // الواجهة أول، وبعدها نافذة سلة

  @override
  void initState() {
    super.initState();
    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: (_) {
          _web.runJavaScript(_openLoginJs);
          if (mounted) setState(() => _loading = false);
        },
        // الصفحة الرئيسية تبقى داخل المتجر وسلة فقط — أما الإطارات الداخلية (التحقق الأمني/الكابتشا)
        // فلازم تتحمّل بحرية، وإلا تفشل سلة في إرسال الرمز
        onNavigationRequest: (req) {
          if (!req.isMainFrame) return NavigationDecision.navigate;
          final host = Uri.tryParse(req.url)?.host ?? '';
          final ok = host.endsWith('bronz-sa.com') || host.endsWith('salla.com') || host.endsWith('salla.sa');
          return ok ? NavigationDecision.navigate : NavigationDecision.prevent;
        },
      ))
      // هوية سفاري حتى يتعامل التحقق الأمني مع التطبيق كمتصفح عادي
      ..setUserAgent('Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Mobile/15E148 Safari/604.1')
      ..loadRequest(Uri.parse(storeUrl));
    _poll = Timer.periodic(const Duration(milliseconds: 1500), (_) => _check());
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  /// يفتح نافذة دخول سلة فوق الصفحة ويخفي بقية الموقع.
  static const _openLoginJs = r'''
(function(){
  if (!document.getElementById('bronz-login-css')) {
    var s = document.createElement('style');
    s.id = 'bronz-login-css';
    s.textContent = 'header,footer,.s-footer,salla-cookies,.promotion-bar,#__bs_notify__,salla-chat{display:none!important}body{background:#fff!important}';
    document.head.appendChild(s);
  }
  var tries = 0;
  (function open(){
    if (window.salla && salla.event && salla.config) {
      if (!salla.config.isGuest()) return;
      try { salla.event.dispatch('login::open', { withoutReload: true }); } catch (e) {}
      return;
    }
    if (++tries < 150) setTimeout(open, 200);
  })();
})();
''';

  Future<void> _check() async {
    if (_finishing || !mounted) return;
    try {
      final r = await _web.runJavaScriptReturningResult(
        "(window.salla && salla.config && !salla.config.isGuest()) ? '1' : '0'",
      );
      if ('$r'.replaceAll('"', '') == '1') await _finish();
    } catch (_) {}
  }

  Future<void> _finish() async {
    if (_finishing) return;
    _finishing = true;
    _poll?.cancel();
    if (mounted) setState(() => _loading = true);
    // الجلسة مشتركة مع المتجر المخفي — نعيد تحميله حتى يعرف العميل
    try {
      await StoreBridge.instance.refreshSession();
      await Push.identify();
    } catch (_) {}
    if (mounted) Navigator.of(context).pop(true);
  }

  Widget _intro(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Column(
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset('assets/v3/hero.jpg', fit: BoxFit.cover, alignment: Alignment.bottomCenter),
                Positioned(
                  top: top + 34,
                  left: 0,
                  right: 0,
                  child: const Center(child: BronzLogo(width: 140, color: Colors.white)),
                ),
                PositionedDirectional(
                  top: top + 7,
                  end: 16,
                  child: RoundIcon(icon: Ph.x, onTap: () => Navigator.of(context).pop(false)),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 14),
              child: Column(
                children: [
                  const Text('حيّاك في برونز', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  const Text('سجّل برقم جوالك وتابع طلباتك ومحفظتك',
                      style: TextStyle(fontSize: 13.5, color: BronzColors.muted)),
                  const SizedBox(height: 22),
                  FilledButton(
                    onPressed: () => setState(() => _started = true),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Ph.phone, size: 20, color: Colors.white),
                        SizedBox(width: 10),
                        Text('الدخول برقم الجوال'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: const Text(
                      'تصفّح المتجر بدون تسجيل',
                      style: TextStyle(
                        color: BronzColors.ink,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_started) return Scaffold(body: _intro(context));
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(
                children: [
                  RoundIcon(icon: PhosphorIcons.x(), onTap: () => Navigator.of(context).pop(false)),
                  const Expanded(
                    child: Text(
                      'تسجيل الدخول',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 44),
                ],
              ),
            ),
            Expanded(
              child: Stack(
                children: [
                  WebViewWidget(controller: _web),
                  if (_loading)
                    const ColoredBox(
                      color: BronzColors.bg,
                      child: Center(
                        child: SizedBox(
                          width: 28,
                          height: 28,
                          child: CircularProgressIndicator(strokeWidth: 2.4, color: BronzColors.ink),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
