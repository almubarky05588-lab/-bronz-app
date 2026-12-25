import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/store_bridge.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import 'login_screen.dart';

/// التسويق بالعمولة: العميل يطلب ← نجهّز كوبونه من اللوحة ← تظهر له بياناته هنا.
class AffiliateScreen extends StatefulWidget {
  const AffiliateScreen({super.key});

  @override
  State<AffiliateScreen> createState() => _AffiliateScreenState();
}

class _AffiliateScreenState extends State<AffiliateScreen> {
  static const _base = 'https://bronz-push.almubarky05588.workers.dev/aff';

  bool _loading = true;
  bool _sending = false;
  bool _guest = false;
  String _cid = '', _name = '', _phone = '';
  String _status = 'none';
  String _code = '', _link = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<Map<String, dynamic>?> _http(String method, String path, [Map<String, dynamic>? body]) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 12);
    try {
      final req = await client.openUrl(method, Uri.parse('$_base$path'));
      req.headers.contentType = ContentType.json;
      if (body != null) req.write(jsonEncode(body));
      final res = await req.close().timeout(const Duration(seconds: 15));
      final txt = await res.transform(utf8.decoder).join();
      final o = jsonDecode(txt);
      return o is Map<String, dynamic> ? o : null;
    } catch (_) {
      return null;
    } finally {
      client.close();
    }
  }

  void _apply(Map<String, dynamic>? o) {
    if (o == null) return;
    _status = '${o['status'] ?? 'none'}';
    _code = '${o['code'] ?? ''}';
    _link = '${o['link'] ?? ''}';
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final me = await StoreBridge.instance.call('me');
      if (me is Map && me['guest'] == false && me['user'] is Map) {
        final u = me['user'] as Map;
        _guest = false;
        _cid = '${u['id'] ?? ''}';
        _name = [u['first_name'], u['last_name']].where((x) => x != null && '$x'.isNotEmpty).join(' ');
        if (_name.isEmpty) _name = '${u['name'] ?? ''}';
        _phone = '${u['mobile_code'] ?? ''}${u['mobile'] ?? u['phone'] ?? ''}';
      } else {
        _guest = true;
      }
    } catch (_) {
      _guest = true;
    }
    if (!_guest && _cid.isNotEmpty) _apply(await _http('GET', '/status?cid=$_cid'));
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _request() async {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('طلب كوبون التسويق',
                  textAlign: TextAlign.center, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              const Text(
                'بنراجع طلبك ونجهّز كوبونك ورابط لوحتك خلال ٢٤ ساعة، ويوصلك إشعار أول ما يجهز.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14.5, height: 1.6, color: BronzColors.muted),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: FilledButton.styleFrom(
                  backgroundColor: BronzColors.ink,
                  minimumSize: const Size.fromHeight(54),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: const Text('أرسل الطلب', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('إلغاء', style: TextStyle(color: BronzColors.muted)),
              ),
            ],
          ),
        ),
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _sending = true);
    final o = await _http('POST', '/request', {'cid': _cid, 'name': _name, 'phone': _phone});
    if (!mounted) return;
    setState(() {
      _sending = false;
      _apply(o);
    });
    if (o == null) showBronzToast(context, 'تعذّر إرسال الطلب، حاول مرة ثانية');
  }

  void _copy() {
    Clipboard.setData(ClipboardData(text: _code));
    showBronzToast(context, 'تم نسخ الكوبون', icon: Icons.check_rounded);
  }

  void _share() {
    final msg = 'تسوّق عطورك ومكياجك الأصلي من برونز 🖤\nاستخدم كوبوني $_code عند الدفع\nhttps://bronz-sa.com';
    launchUrl(Uri.parse('https://wa.me/?text=${Uri.encodeComponent(msg)}'), mode: LaunchMode.externalApplication);
  }

  void _openPanel() {
    if (_link.isEmpty) return;
    launchUrl(Uri.parse(_link), mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('التسويق بالعمولة')),
      body: _loading
          ? const Center(
              child: SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(strokeWidth: 2.4, color: BronzColors.ink),
              ),
            )
          : RefreshIndicator(
              color: BronzColors.ink,
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
                children: [_hero(), const SizedBox(height: 16), _explain(), const SizedBox(height: 16), _body()],
              ),
            ),
    );
  }

  Widget _hero() => Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(BronzRadius.hero),
          color: BronzColors.soft,
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('اربح مع برونز 💰', style: TextStyle(color: BronzColors.ink, fontSize: 22, fontWeight: FontWeight.w800)),
            SizedBox(height: 8),
            Text(
              'احصل على كوبون خاص باسمك، وكل ما أحد اشترى فيه تاخذ عمولة من قيمة طلبه.',
              style: TextStyle(color: BronzColors.muted, fontSize: 14.5, height: 1.6),
            ),
          ],
        ),
      );

  Widget _explain() => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(BronzRadius.card),
          border: Border.all(color: BronzColors.line, width: 1.5),
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('كيف تشتغل؟', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            SizedBox(height: 10),
            _Step(n: '١', t: 'تطلب كوبونك، ونجهّزه لك باسمك'),
            _Step(n: '٢', t: 'تشارك الكوبون مع أهلك وأصحابك ومتابعينك'),
            _Step(n: '٣', t: 'أي عميل يشتري بكوبونك، تحصل على نسبة من الأرباح تتحوّل لحسابك البنكي'),
          ],
        ),
      );

  Widget _body() {
    if (_guest) {
      return _card(
        icon: Icons.person_outline_rounded,
        title: 'سجّل دخولك أول',
        text: 'عشان نجهّز كوبون باسمك، لازم تكون مسجّل دخول.',
        button: 'تسجيل الدخول',
        onTap: () async {
          if (await LoginScreen.open(context)) _load();
        },
      );
    }
    switch (_status) {
      case 'pending':
        return _card(
          icon: Icons.hourglass_top_rounded,
          title: 'جاري تحضير بياناتك ⏳',
          text: 'استلمنا طلبك، ونجهّز كوبونك ورابط لوحة المسوّق. بيوصلك إشعار أول ما يجهز.',
        );
      case 'ready':
        return _ready();
      case 'rejected':
        return _card(
          icon: Icons.info_outline_rounded,
          title: 'ما تمت الموافقة على طلبك حاليًا',
          text: 'تقدر تطلب مرة ثانية لاحقًا.',
          button: 'اطلب مرة ثانية',
          onTap: _sending ? null : _request,
        );
      default:
        return _card(
          icon: Icons.local_offer_outlined,
          title: 'كوبونك الخاص',
          text: 'اطلب كوبونك الحين، ونجهّزه لك خلال ٢٤ ساعة.',
          button: _sending ? 'جاري الإرسال…' : 'اطلب كوبون التسويق',
          onTap: _sending ? null : _request,
        );
    }
  }

  Widget _ready() => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(BronzRadius.card),
          border: Border.all(color: BronzColors.line, width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('كوبونك جاهز 🎉',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 18),
              decoration: BoxDecoration(
                color: BronzColors.soft,
                borderRadius: BorderRadius.circular(BronzRadius.field),
                border: Border.all(color: BronzColors.line),
              ),
              child: SelectableText(
                _code,
                textAlign: TextAlign.center,
                textDirection: TextDirection.ltr,
                style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: 3),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _btn('نسخ', Icons.copy_rounded, _copy, dark: false)),
                const SizedBox(width: 10),
                Expanded(child: _btn('مشاركة', Icons.ios_share_rounded, _share, dark: false)),
              ],
            ),
            if (_link.isNotEmpty) ...[
              const SizedBox(height: 10),
              _btn('لوحة المسوّق', Icons.bar_chart_rounded, _openPanel),
              const SizedBox(height: 8),
              const Text(
                'من لوحة المسوّق تشوف الطلبات اللي جت بكوبونك وعمولتك.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: BronzColors.muted),
              ),
            ],
          ],
        ),
      );

  Widget _btn(String label, IconData icon, VoidCallback onTap, {bool dark = true}) => SizedBox(
        height: 52,
        child: dark
            ? FilledButton.icon(
                onPressed: onTap,
                icon: Icon(icon, size: 20),
                label: Text(label, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
                style: FilledButton.styleFrom(
                  backgroundColor: BronzColors.ink,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              )
            : OutlinedButton.icon(
                onPressed: onTap,
                icon: Icon(icon, size: 19, color: BronzColors.ink),
                label: Text(label,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: BronzColors.ink)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: BronzColors.line, width: 1.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
      );

  Widget _card({
    required IconData icon,
    required String title,
    required String text,
    String? button,
    VoidCallback? onTap,
  }) =>
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(BronzRadius.card),
          border: Border.all(color: BronzColors.line, width: 1.5),
        ),
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(color: BronzColors.soft, shape: BoxShape.circle),
              child: Icon(icon, color: BronzColors.ink, size: 26),
            ),
            const SizedBox(height: 12),
            Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(text,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, height: 1.6, color: BronzColors.muted)),
            if (button != null) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton(
                  onPressed: onTap,
                  style: FilledButton.styleFrom(
                    backgroundColor: BronzColors.ink,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: Text(button, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ],
        ),
      );
}

class _Step extends StatelessWidget {
  final String n;
  final String t;
  const _Step({required this.n, required this.t});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 26,
              height: 26,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: BronzColors.ink, shape: BoxShape.circle),
              child: Text(n, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(t, style: const TextStyle(fontSize: 14.5, height: 1.55))),
          ],
        ),
      );
}
