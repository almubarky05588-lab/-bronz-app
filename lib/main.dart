import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/cart.dart';
import 'core/demo.dart';
import 'core/favorites.dart';
import 'core/notify_prefs.dart';
import 'core/push.dart';
import 'core/remote_config.dart';
import 'core/store_bridge.dart';
import 'core/theme.dart';
import 'screens/shell.dart';
import 'core/notify_tone.dart';
import 'core/order_watch.dart';
import 'widgets/common.dart';
import 'widgets/promo_popup.dart';
import 'widgets/update_prompt.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);
  await Future.wait([Cart.instance.load(), Favorites.instance.load(), NotifyPrefs.load()]);
  Push.init();
  NotifyTone.init(); // نغمة برونز للإشعارات
  RemoteConfig.instance.ensure(); // قطع الرئيسية والبوب اب من لوحة برونز
  runApp(const BronzApp());
}

class BronzApp extends StatelessWidget {
  const BronzApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'برونز',
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      // طبقة الربط المخفية: صفحة المتجر بمقاس جوال كامل لكنها شفافة وخلف الواجهة
      builder: (context, child) => Stack(
        children: [
          const Positioned(left: 0, top: 0, width: 400, height: 860, child: StoreBridgeHost()),
          // شريط الحالة أسود افتراضيًا — الواجهات التصويرية تقلبه أبيض بنفسها
          if (child != null)
            Positioned.fill(
              child: AnnotatedRegion<SystemUiOverlayStyle>(value: SystemUiOverlayStyle.dark, child: child),
            ),
        ],
      ),
      home: const _Launch(),
    );
  }
}

/// الرئيسية تُبنى وتحمّل بياناتها من أول لحظة، والرسم الرصاصي فوقها
/// حتى يجهز المتجر — ثم يختفي بتلاشٍ ناعم، وبعدها إذن الإشعارات ثم البوب اب.
class _Launch extends StatefulWidget {
  const _Launch();

  @override
  State<_Launch> createState() => _LaunchState();
}

class _LaunchState extends State<_Launch> with WidgetsBindingObserver {
  bool _showSplash = true;
  bool _removeSplash = false;
  bool _storeReady = false;
  DateTime? _pausedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _waitForStore();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// لما يرجع العميل للتطبيق بعد دقيقة أو أكثر: نجيب أحدث إعدادات اللوحة ونعرض البوب اب.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _pausedAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed && _removeSplash && !kScreenshots) {
      final away = _pausedAt == null ? Duration.zero : DateTime.now().difference(_pausedAt!);
      if (away >= const Duration(seconds: 60)) {
        RemoteConfig.instance.refresh().then((_) async {
          if (!await UpdatePrompt.check()) PromoPopup.maybeShow();
        });
        OrderWatch.check();
      }
    }
  }

  Future<void> _waitForStore() async {
    final started = DateTime.now();
    var storeReady = false;
    try {
      for (var n = 0;; n++) {
        try {
          await StoreBridge.instance.waitReady(seconds: kScreenshots ? 40 : 12);
          break;
        } catch (e) {
          gDiag += ' [$n ${DateTime.now().difference(started).inSeconds}s $e]';
          if (!kScreenshots || n > 20) rethrow;
          await Future.delayed(const Duration(seconds: 2));
        }
      }
      storeReady = true;
      if (mounted) setState(() => _storeReady = true);
      await Future.delayed(const Duration(milliseconds: 1100));
    } catch (_) {
      // لو تأخر المتجر نكمل؛ الرئيسية تعرض حالة إعادة المحاولة بنفسها
    }
    final elapsed = DateTime.now().difference(started);
    const minimum = splashMotion; // حركة شاشة الافتتاح تكمل للنهاية (مع الغمزة)
    if (elapsed < minimum) await Future.delayed(minimum - elapsed);
    if (!mounted) return;
    setState(() => _showSplash = false);
    await Future.delayed(const Duration(milliseconds: 450));
    if (!mounted) return;
    setState(() => _removeSplash = true);

    Push.uiReady();
    if (storeReady) {
      Push.identify();
      // تنبيه لو تغيّرت حالة طلب من آخر مرة
      Future.delayed(const Duration(seconds: 4), OrderWatch.check);
    }

    if (kScreenshots) return; // وضع تصوير المتجر: بدون نوافذ

    // إذن الإشعارات أولًا (مرة وحدة بالعمر)، ثم البوب اب لو مفعّل من اللوحة
    await Future.delayed(const Duration(milliseconds: 600));
    // تحديث جديد؟ (لو إجباري نوقف هنا لين يحدّث)
    try {
      await RemoteConfig.instance.ensure().timeout(const Duration(seconds: 8));
    } catch (_) {}
    if (!mounted) return;
    if (await UpdatePrompt.check()) return;
    if (!mounted) return;
    await Push.askPermission();
    if (!mounted) return;
    await Future.delayed(const Duration(milliseconds: 500));
    await PromoPopup.showWhenReady();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // في وضع تصوير المتجر ما نبني الشاشات إلا بعد جاهزية المتجر (حتى ما تتصوّر حالة خطأ)
        Positioned.fill(
          child: ColoredBox(
            color: BronzColors.bg,
            child: (!kScreenshots || _storeReady) ? const Shell() : const _Diag(),
          ),
        ),
        if (!_removeSplash)
          Positioned.fill(
            child: IgnorePointer(
              ignoring: !_showSplash,
              child: AnimatedOpacity(
                opacity: _showSplash ? 1 : 0,
                duration: const Duration(milliseconds: 420),
                curve: Curves.easeOut,
                child: const BrandSplash(),
              ),
            ),
          ),
      ],
    );
  }
}

String gDiag = '';

class _Diag extends StatefulWidget {
  const _Diag();
  @override
  State<_Diag> createState() => _DiagState();
}

class _DiagState extends State<_Diag> {
  String t = '...';
  Timer? _t;
  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 5), (_) async {
      try {
        final r = await StoreBridge.instance.controller.runJavaScriptReturningResult(
            "location.href+' | '+document.title+' | '+document.readyState+' | salla='+(typeof salla)+' | '+(document.body?document.body.innerText.slice(0,600):'nobody')");
        if (mounted) setState(() => t = '$gDiag\n$r');
      } catch (e) {
        if (mounted) setState(() => t = 'ERR $e');
      }
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.fromLTRB(20, 80, 20, 20), child: Text(t, style: const TextStyle(fontSize: 13, color: Colors.black)));
}
