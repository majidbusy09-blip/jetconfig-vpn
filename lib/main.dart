import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_v2ray_client/flutter_v2ray.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';
import 'package:installed_apps/installed_apps.dart';
import 'package:installed_apps/app_info.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'recovery_policy.dart';
import 'live_connection_policy.dart';
import 'live_connection_verifier.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const JetConfigApp());
}

// مشخصات نسخه (نمایش داخل اپ) — با هر ریلیز با pubspec هماهنگ کن
// مثال: pubspec 2.2.8+222 → همین دو مقدار را هم‌خوان نگه دار
// در کامنت از شکل appVersion = '...' استفاده نکن (ورک‌فلو گیت‌هاب آن را اشتباه می‌خواند)
const String appVersion = 'v2.6.40';
const int appVersionCode = 340;
/// کانال بسته‌بندی: با --dart-define=APK_CHANNEL=arm64|universal|arm32 در بیلد ست می‌شود
const String apkChannel = String.fromEnvironment('APK_CHANNEL', defaultValue: 'arm64');
const String appUpdateMetaUrl = 'https://majid6064.ir/app_version.json';
const String tunnelBypassMetaUrl = 'https://majid6064.ir/tunnel_bypass.json';
const int tunnelBypassRefreshHours = 72; // هر ۷۲ ساعت یک‌بار از سرور
const String appLogoUrl = 'https://majid6064.ir/logo.png';
const String telegramBotUrl = 'https://t.me/JetConfig1bot';
const String sosApiUrl = 'https://majid6064.ir/sos_api.php';
const String telegramChannelUrl = 'https://t.me/jetconfig11';
const String appBannersUrl = 'https://majid6064.ir/app_banners.json';


/// تم ظاهری اپ — classic = ظاهر فعلی | jet = برند جت
class JetUiTheme {
  final String id;
  final String label;
  final Color bg;
  final Color card;
  final Color cardBorder;
  final Color accent;
  final Color accentSoft;
  final Color success;
  final Color successDeep;
  final Color connectIdleA;
  final Color connectIdleB;
  final Color text;
  final Color muted;
  final Color sheet;

  const JetUiTheme({
    required this.id,
    required this.label,
    required this.bg,
    required this.card,
    required this.cardBorder,
    required this.accent,
    required this.accentSoft,
    required this.success,
    required this.successDeep,
    required this.connectIdleA,
    required this.connectIdleB,
    required this.text,
    required this.muted,
    required this.sheet,
  });

  static const JetUiTheme classic = JetUiTheme(
    id: 'classic',
    label: 'کلاسیک',
    bg: Color(0xFF0A0E1A),
    card: Color(0xFF131B2E),
    cardBorder: Color(0x14FFFFFF),
    accent: Color(0xFF00E5FF),
    accentSoft: Color(0xFF00D2FF),
    success: Color(0xFF00FFA3),
    successDeep: Color(0xFF008B74),
    connectIdleA: Color(0xFF00D2FF),
    connectIdleB: Color(0xFF0052D4),
    text: Colors.white,
    muted: Colors.white54,
    sheet: Color(0xFF131B2E),
  );

  static const JetUiTheme jet = JetUiTheme(
    id: 'jet',
    label: 'جت',
    bg: Color(0xFF050914),
    card: Color(0xCC101A30),
    cardBorder: Color(0xAA7C3AED),
    accent: Color(0xFF22D3EE), // فیروزه‌ای روشن
    accentSoft: Color(0xFFA78BFA), // بنفش نرم
    success: Color(0xFF2DD4BF), // فیروزه‌ای موفقیت
    successDeep: Color(0xFF0F766E),
    connectIdleA: Color(0xFF38BDF8), // آبی
    connectIdleB: Color(0xFF8B5CF6), // بنفش
    text: Colors.white,
    muted: Color(0xFF94A3B8),
    sheet: Color(0xEE0A1228),
  );

  static JetUiTheme byId(String? id) {
    if (id == jet.id) return jet;
    return classic;
  }
}



/// قوس نئون برای دکمه اتصال تم جت
class _NeonArcPainter extends CustomPainter {
  final Color color;
  final double sweep;
  final double stroke;
  _NeonArcPainter({required this.color, this.sweep = 0.3, this.stroke = 2.5});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(4, 4, size.width - 8, size.height - 8);
    final paint = Paint()
      ..color = color.withOpacity(0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, -1.2, sweep * 2 * math.pi, false, paint);
    final paint2 = Paint()
      ..color = color.withOpacity(0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke * 0.6
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 2.0, sweep * 1.2 * math.pi, false, paint2);
  }

  @override
  bool shouldRepaint(covariant _NeonArcPainter old) =>
      old.color != color || old.sweep != sweep || old.stroke != stroke;
}

// برنامه‌های داخلی — خارج از تونل (حالت بجز برنامه‌های داخلی)
// مرورگرها اینجا نیستند؛ دامنه .ir با routing مستقیم می‌شود
const List<String> _defaultIranianLocalPackages = [
  'app.nobitex',
  'ir.nobitex',
  'ir.nobitex.market',
  'ir.wallex.app',
  'ir.tabdeal.app',
  'com.ramzinex.app',
  'ir.bitpin',
  'com.abantether',
  'com.asanpardakht',
  'com.asanpardakht.app',
  'ir.asanpardakht',
  'com.ap.app',
  'ir.mizan.hamrahcard',
  'com.mizan.hamrahcard',
  'com.bpm.sekeh',
  'com.sadadpsp.eva',
  'ir.sep.qpay',
  'ir.pec.cpay',
  'com.pec.top',
  'ir.parsianbank.top',
  'com.tara.app',
  'com.digikala.digipay',
  'ir.digipay.app',
  'com.snapppay.app',
  'ir.bmi.bam.nativeweb',
  'ir.melli.bam',
  'ir.bmi.bam',
  'ir.bmi.baam',
  'com.bmi.omad',
  'ir.bmi.token',
  'com.sadadpsp.bmi',
  'ir.bankmaskan.mobilebank',
  'ir.bankmaskan.rayanmehr',
  'ir.bankmaskan.hamrah',
  'com.maskan.mobilebank',
  'ir.bankmaskan.android',
  'com.tosan.maskan',
  'ir.bankmellat.mobile',
  'com.mellat.mobile',
  'ir.bankmellat.android',
  'com.tosan.mellat',
  'ir.tejaratbank.tata.mobile.android.tejarat',
  'ir.tejaratbank.mobilebank',
  'com.tejarat.mbank',
  'com.saderat.mb',
  'ir.bsi.mobilebank',
  'ir.bsi.sapp',
  'com.tosan.saderat',
  'ir.mresalat.app',
  'ir.resalat.mbank',
  'ir.rqbank',
  'ir.qmb.hamrah',
  'ir.rqb.app',
  'com.samanpr.blu',
  'ir.blubank',
  'ir.sb24.mobilbank',
  'com.saman.mobile',
  'ir.banksepah.mobilebank',
  'ir.omidbank.app',
  'com.tosan.sepah',
  'ir.bpi.mobilebank',
  'com.pasargad.mobile',
  'ir.parsianbank.mobilebank',
  'ir.agribank.mobile',
  'ir.bankrefah.mobilebank',
  'ir.citybank.mobilebank',
  'ir.day24.mobilebank',
  'ir.sina.mobile',
  'ir.ayandeh.hamrah',
  'ir.postbank.mobile',
  'ir.ttbank.mobilebank',
  'cab.snapp.passenger',
  'com.snapp.passenger',
  'cab.snapp.driver',
  'ir.tapsi.cab',
  'com.digikala.mobile',
  'ir.divar',
  'ir.sheypoor.mobile',
  'org.neshan.maps',
  'ir.balad.navigation',
  'com.torob',
  'ir.basalam.app',
  'ir.alibaba.travel',
  'ir.mtnirancell.myirancell',
  'ir.mci.ecareapp',
  'ir.rightel.ecare',
  'ir.eitaa.messenger',
  'ir.rubika.app',
  'ir.resaneh.rubika',
  'ir.ble.messenger',
  'ir.gov.my',
  'ir.police.my',
  'com.tapsi.passenger',
  'taxi.tapsi.passenger',
  'com.digikala.app',
  'com.farsitel.bazaar',
  'com.cafe.bazaar',
  'ir.mservices.market',
  'com.myket',
  'ir.shaparak.ap',
];

const List<Map<String, String>> selectableVpnApps = [
  {'pkg': 'org.telegram.messenger', 'name': 'تلگرام'},
  {'pkg': 'org.telegram.messenger.web', 'name': 'تلگرام (وب/نسخه دیگر)'},
  {'pkg': 'org.telegram.messenger.beta', 'name': 'تلگرام بتا'},
  {'pkg': 'org.thunderdog.challegram', 'name': 'Telegram X'},
  {'pkg': 'org.telegram.plus', 'name': 'تلگرام پلاس'},
  {'pkg': 'nekox.messenger', 'name': 'NekoX'},
  {'pkg': 'com.instagram.android', 'name': 'اینستاگرام'},
  {'pkg': 'com.instagram.barcelona', 'name': 'Threads'},
  {'pkg': 'com.google.android.youtube', 'name': 'یوتیوب'},
  {'pkg': 'com.twitter.android', 'name': 'توییتر / X'},
  {'pkg': 'com.whatsapp', 'name': 'واتساپ'},
  {'pkg': 'com.whatsapp.w4b', 'name': 'واتساپ بیزنس'},
  {'pkg': 'com.zhiliaoapp.musically', 'name': 'تیک‌تاک'},
  {'pkg': 'com.ss.android.ugc.trill', 'name': 'تیک‌تاک بین‌الملل'},
  {'pkg': 'com.android.chrome', 'name': 'کروم'},
  {'pkg': 'com.chrome.beta', 'name': 'کروم بتا'},
  {'pkg': 'org.mozilla.firefox', 'name': 'فایرفاکس'},
  {'pkg': 'com.brave.browser', 'name': 'Brave'},
  {'pkg': 'com.microsoft.emmx', 'name': 'Edge'},
  {'pkg': 'com.opera.browser', 'name': 'اوپرا'},
  {'pkg': 'com.sec.android.app.sbrowser', 'name': 'مرورگر سامسونگ'},
  {'pkg': 'com.google.android.gm', 'name': 'جیمیل'},
  {'pkg': 'com.discord', 'name': 'دیسکورد'},
  {'pkg': 'com.spotify.music', 'name': 'اسپاتیفای'},
  {'pkg': 'com.reddit.frontpage', 'name': 'ردیت'},
  {'pkg': 'com.linkedin.android', 'name': 'لینکدین'},
  {'pkg': 'com.facebook.katana', 'name': 'فیسبوک'},
  {'pkg': 'com.facebook.orca', 'name': 'مسنجر'},
  {'pkg': 'com.facebook.lite', 'name': 'فیسبوک لایت'},
  {'pkg': 'com.snapchat.android', 'name': 'اسنپ‌چت'},
  {'pkg': 'com.pinterest', 'name': 'پین‌ترست'},
  {'pkg': 'com.google.android.apps.maps', 'name': 'گوگل مپ'},
  {'pkg': 'com.google.android.googlequicksearchbox', 'name': 'گوگل'},
  {'pkg': 'com.openai.chatgpt', 'name': 'ChatGPT'},
  {'pkg': 'com.google.android.apps.youtube.music', 'name': 'یوتیوب موزیک'},
];



/// نقاط مدار نئون
class _OrbitDotsPainter extends CustomPainter {
  final Color color;
  final Color color2;
  _OrbitDotsPainter({required this.color, required this.color2});

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 4;
    for (var i = 0; i < 14; i++) {
      final a = (i / 14) * math.pi * 2;
      final op = 0.30 + (i % 3) * 0.22;
      final paint = Paint()
        ..color = (i.isEven ? color : color2).withOpacity(op.clamp(0.0, 1.0))
        ..style = PaintingStyle.fill;
      final p = Offset(c.dx + r * math.cos(a), c.dy + r * math.sin(a));
      canvas.drawCircle(p, i % 4 == 0 ? 3.2 : 2.0, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _OrbitDotsPainter old) =>
      old.color != color || old.color2 != color2;
}

/// قوس‌های چندتایی نئون
class _NeonArcsPainter extends CustomPainter {
  final Color color;
  final Color color2;
  final bool active;
  _NeonArcsPainter({required this.color, required this.color2, required this.active});

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 6;
    final rect = Rect.fromCircle(center: c, radius: r);
    final p1 = Paint()
      ..color = color.withOpacity(active ? 0.95 : 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = active ? 4.5 : 2.8
      ..strokeCap = StrokeCap.round
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, active ? 2.5 : 1.2);
    final p2 = Paint()
      ..color = color2.withOpacity(active ? 0.85 : 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = active ? 3.4 : 2.2
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5);
    canvas.drawArc(rect, -0.25, 1.15, false, p1);
    canvas.drawArc(rect, 1.9, 0.95, false, p2);
    canvas.drawArc(rect, 3.7, 0.75, false, p1);
  }

  @override
  bool shouldRepaint(covariant _NeonArcsPainter old) =>
      old.active != active || old.color != color;
}


class ServerModel {
  final String name;
  final String host;
  final int port;
  final String protocol;
  final String config;
  int ping;

  ServerModel({
    required this.name,
    required this.host,
    required this.port,
    required this.protocol,
    required this.config,
    this.ping = -1,
  });

  factory ServerModel.fromJson(Map<String, dynamic> json) {
    final portRaw = json['port'];
    final port = portRaw is int
        ? portRaw
        : int.tryParse('${portRaw ?? ''}') ?? 443;
    return ServerModel(
      name: '${json['name'] ?? 'سرور هوشمند'}',
      host: '${json['host'] ?? ''}',
      port: port <= 0 ? 443 : port,
      protocol: '${json['protocol'] ?? 'VPN'}',
      config: '${json['config'] ?? ''}',
    );
  }
}


/// صفحه تمام‌صفحه اسکن QR برای کانفیگ شخصی
class _JetQrScanPage extends StatefulWidget {
  const _JetQrScanPage();

  @override
  State<_JetQrScanPage> createState() => _JetQrScanPageState();
}

class _JetQrScanPageState extends State<_JetQrScanPage> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    facing: CameraFacing.back,
    torchEnabled: false,
  );
  bool _handled = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    for (final b in capture.barcodes) {
      final raw = (b.rawValue ?? b.displayValue ?? '').trim();
      if (raw.isEmpty) continue;
      _handled = true;
      Navigator.of(context).pop(raw);
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          title: const Text('اسکن کد QR', style: TextStyle(fontWeight: FontWeight.w800)),
          actions: [
            IconButton(
              tooltip: 'چراغ قوه',
              onPressed: () => _controller.toggleTorch(),
              icon: const Icon(Icons.flash_on_rounded),
            ),
          ],
        ),
        body: Stack(
          fit: StackFit.expand,
          children: [
            MobileScanner(
              controller: _controller,
              onDetect: _onDetect,
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                color: Colors.black54,
                child: const Text(
                  'کد QR کانفیگ یا لینک اشتراک را داخل کادر بگیرید',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class JetConfigApp extends StatelessWidget {
  const JetConfigApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'JET VPN',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0A0E1A),
        fontFamily: 'Tahoma',
      ),
      home: const MainVpnScreen(),
    );
  }
}

class MainVpnScreen extends StatefulWidget {
  const MainVpnScreen({super.key});

  @override
  State<MainVpnScreen> createState() => _MainVpnScreenState();
}

class _MainVpnScreenState extends State<MainVpnScreen> with TickerProviderStateMixin, WidgetsBindingObserver {
  late final V2ray flutterV2ray = V2ray(
    onStatusChanged: (status) {
      if (!mounted) return;
      final prevRaw = (_lastV2rayState ?? '').toUpperCase().trim();
      final nextRaw = (status.state ?? '').toUpperCase().trim();
      _lastV2rayState = status.state;

      final wasConnected = prevRaw == 'CONNECTED';
      final nowConnected = nextRaw == 'CONNECTED';

      setState(() {
        v2rayStatus = status;
      });

      // تازه CONNECTED
      if (nowConnected && !wasConnected) {
        _connLog('status CONNECTED (want=$_userWantsConnected)');
        if (!_uiForceDisconnected && _userWantsConnected) {
          _verifyLiveConnection(silent: false);
        }
        return;
      }

      // ترک CONNECTED یا رویداد DISCONNECTED
      final left = wasConnected && !nowConnected;
      final discEvent = _statusMeansDisconnected(nextRaw) && !wasConnected;
      if (!left && !discEvent) return;

      final nowMs = DateTime.now().millisecondsSinceEpoch;
      if (_isRecovering && nowMs < _recoveryOwnsStopUntilMs) {
        _connLog('status drop ignored (recovery owns)');
        if (mounted) {
          setState(() {
            _connectionVerified = false;
            isConnecting = true;
          });
        }
        return;
      }

      // کاربر دیگر نمی‌خواهد وصل باشد
      if (!_userWantsConnected || _weInitiatedStop) {
        _connLog('status drop UI-only (no intent) $nextRaw');
        if (mounted) {
          setState(() {
            isConnecting = false;
            _connectionVerified = false;
            _uiForceDisconnected = true;
            _isRecovering = false;
            activePing = -1;
          });
        }
        _stopHealthWatch();
        _stopNativeStopPoll();
        return;
      }

      // هنوز intent=true → قطع موقت یا نوتیف؟
      final nowBg = DateTime.now().millisecondsSinceEpoch;
      if (nowBg < _backgroundGraceUntilMs || nowBg < _resumeGraceUntilMs) {
        _connLog('status drop ignored (bg/resume grace) $nextRaw');
        // در سوئیچ اپ UI را قطع/وصل نکن — هسته ممکن است لحظه‌ای گزارش ناپایدار بدهد
        return;
      }
      // اگر intent هنوز وصل است و هسته دوباره CONNECTED شد، UI را قرمز نکن
      if (_userWantsConnected && _statusMeansConnected(nextRaw)) {
        return;
      }
      if (mounted) {
        setState(() {
          // فقط وقتی واقعاً از CONNECTED خارج شده‌ایم
          if (!_statusMeansConnected(nextRaw)) {
            _connectionVerified = false;
            isConnecting = true;
            activePing = -1;
          }
        });
      }
      Future(() async {
        final nativeStop = await _peekNativeUserStop();
        if (!mounted) return;
        if (nativeStop) {
          _connLog('status drop → USER notif');
          await _disconnectSameAsMainButton(reason: 'notification');
          return;
        }
        if (!_userWantsConnected || _weInitiatedStop) return;
        final netOk = await _hasDeviceNetwork();
        if (!mounted || !_userWantsConnected) return;
        if (!netOk) {
          _connLog('status drop → network down, wait');
          if (mounted) {
            setState(() {
              _deviceNetworkDown = true;
              isConnecting = false;
            });
          }
          if (connectionModeSmart) _startHealthWatch(slow: true);
          return;
        }
        _connLog('status drop → soft recovery');
        _requestSmartRecovery('status_drop');
      });
    },
  );

  V2RayStatus v2rayStatus = V2RayStatus();
  final TextEditingController _userController = TextEditingController();
  final TextEditingController _passController = TextEditingController();

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  late AnimationController _rotateController;

  /// استایل انیمیشن دکمه تم جت: 0 مدار نئون اصلی | 1 تنفس نئون | 2 جرقه مداری | 3 جریان انرژی
  int _jetAnimStyle = 0;

  /// تب اصلی انتخاب‌شده در نوار پایین
  int _mainTabIndex = 0;
  List<Map<String, dynamic>> _shopFeaturedPlans = [];
  List<Map<String, dynamic>> _shopGroups = []; // {title, cat, plans: [...]}
  String _shopSelectedCat = 'all';
  String? _shopOpenCat; // دسته باز در حالت آکاردئون (null = همه بسته)
  Map<String, String>? _shopBanner;
  bool _shopPlansLoading = false;
  bool _shopPlansLoaded = false;
  int _shopBannerIndex = 0;
  List<Map<String, String>> _shopBannerPool = [];

  bool isLoading = false;
  /// توکن فاکتور در انتظار تأیید (پولینگ بعد از پرداخت)
  String? _pendingPayToken;
  bool _paymentWatchRunning = false;
  bool isConnecting = false;
  bool isPingingAll = false;
  bool isRefreshingServers = false;
  String tunnelMode = 'bypass_local'; // full | bypass_local | selected
  List<String> _iranPackages = List<String>.from(_defaultIranianLocalPackages);
  List<String> _iranDomains = [
    r'regexp:.*\.ir$',
    'domain:ir',
    'domain:digikala.com',
    'domain:shaparak.ir',
    'domain:bmi.ir',
    'domain:bankmellat.ir',
    'domain:cafebazaar.ir',
    'domain:myket.ir',
  ];
  List<String> selectedVpnPackages = [
    'org.telegram.messenger',
    'com.instagram.android',
    'com.google.android.youtube',
    'com.android.chrome',
    'com.twitter.android',
    'com.whatsapp',
  ];
  bool get onlyFilteredApps => tunnelMode != 'full';
  String _selectedAppsFilter = '';
  bool _obscurePassword = true;
  /// choose | login | register
  String _authGate = 'choose';
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _ticketSubjectCtrl = TextEditingController();
  final TextEditingController _ticketBodyCtrl = TextEditingController();
  List<Map<String, dynamic>> _tickets = [];
  List<Map<String, dynamic>> _appNotifs = [];
  int _notifUnread = 0;
  final Set<String> _dismissedNotifIds = <String>{};
  bool _ticketsLoading = false;
  Timer? _ticketPollTimer;
  // تنظیمات کاربر
  /// ظاهر: classic | jet
  String uiThemeId = 'jet';
  JetUiTheme get ui => JetUiTheme.byId(uiThemeId);
  bool get isJetTheme => uiThemeId == 'jet';
  bool autoRefreshOnStart = true; // بروزرسانی اشتراک هنگام باز شدن
  /// جلوگیری از تکرار دیالوگ انقضا در یک نشست
  bool _subAlertShownThisSession = false;
  bool autoPingOnStart = false; // پینگ خودکار هنگام باز شدن
  bool preferLastServer = true; // نگه داشتن آخرین سرور انتخاب‌شده
  /// مود اتصال: true = هوشمند (یک دکمه، بدون لیست سرور) / false = دستی
  bool connectionModeSmart = true;
  /// آیا کاربر حداقل یک‌بار مود را انتخاب کرده؟
  bool connectionModeChosen = false;
  bool _modePickerLock = false;
  /// ترجیح در مود هوشمند: true = پایداری / false = کم‌ترین تأخیر
  bool preferStability = true;
  /// کاربر عمداً می‌خواهد وصل بماند (برای بازیابی خودکار)
  bool _userWantsConnected = false;
  /// لاگ اتصال داخل‌اپ (موقتی برای دیباگ؛ بعداً مخفی می‌شود)
  final List<String> _connLogs = <String>[];
  /// رویدادهای تشخیصی Gemini؛ بدون کلید یا متن سؤال
  final List<String> _geminiApiLogs = <String>[];
  Future<void> _geminiDiagReady = Future<void>.value();
  Future<void> _geminiDiagWriteQueue = Future<void>.value();
  /// تا این زمان بعد از resume، health با d=-1 بازیابی نکند
  int _resumeGraceUntilMs = 0;
  /// هنگام background/back — dropهای لحظه‌ای status را جدی نگیر
  int _backgroundGraceUntilMs = 0;
  int _debugTapCount = 0;
  bool _debugLogUnlocked = false;
  static const int _connLogMax = 200;
  bool _isRecovering = false;
  int _recoveryGen = 0;
  /// نسل عملیات اتصال — با قطع کاربر باطل می‌شود تا awaitهای قدیمی start نزنند
  int _connectGen = 0;
  DateTime? _lastRecoveryAt;
  int _healthFailCount = 0;
  /// آستانه شکست پشت‌سرهم delay قبل از قطع UI / بازیابی (فاز A)
  static const int _healthFailThreshold = 5;
  /// سقف تلاش بازیابی در یک پنجره زمانی (فاز B)
  static const int _recoveryMaxPerWindow = 4;
  static const int _recoveryWindowMinutes = 15;
  int _recoveryAttemptsInWindow = 0;
  DateTime? _recoveryWindowStart;
  /// بعد از شکست بازیابی: پایش با فاصله بیشتر
  bool _healthSlowMode = false;
  Timer? _healthTimer;
  /// جلوگیری از اجرای هم‌زمان چند health tick
  bool _healthTickRunning = false;
  /// اینترنت خود دستگاه (وای‌فای/داده) قطع است
  bool _deviceNetworkDown = false;
  int activePing = -1;
  String currentIpAddress = '...';
  String? _lastV2rayState;
  DateTime? _lastIpFetchAt;
  bool _ipFetchInFlight = false;
  /// بعد از stop، تا رسیدن status قطع از هسته، UI را فوری قطع نشان بده
  bool _uiForceDisconnected = false;
  /// true وقتی خودمان stop زدیم (دکمه اپ) نه نوتیفیکیشن
  bool _weInitiatedStop = false;
  /// تا این زمان (epoch ms) قطع DISCONNECTED مال تعویض سرور است نه کاربر
  int _recoveryOwnsStopUntilMs = 0;
  int _coreDeadCount = 0;
  Timer? _nativeStopPoll;
  AppLifecycleState _appLifecycleState = AppLifecycleState.resumed;
  /// اپ در پیش‌زمینه است؟
  bool _appInForeground = true;
  /// فقط بعد از تأیید واقعی (getConnectedServerDelay) دکمه سبز می‌شود
  bool _connectionVerified = false;
  int _verifyGen = 0; // برای باطل کردن verifyهای قدیمی
  final LiveConnectionVerifier _liveConnectionVerifier =
      LiveConnectionVerifier();

  Map<String, dynamic>? userData;
  String? savedUser;
  String? savedPass;
  /// پروفایل‌های حساب JET (یوزر/رمز) — حذف ≠ حذف اشتراک سرور
  List<Map<String, String>> profiles = [];
  /// پروفایل‌های شخصی (کانفیگ/لینک محلی) — حداکثر _kMaxLocalConfigs
  static const int _kMaxLocalConfigs = 20;
  List<Map<String, dynamic>> _localConfigs = [];
  /// منبع فعال اتصال: jet_account | local_config
  String _activeConfigSource = 'jet_account';
  String? _activeLocalConfigId;
  /// ورود بدون حساب jetvpn (مسیر کانفیگ شخصی) — فقط در حافظه نشست؛ با بستن اپ پاک می‌شود
  bool _guestLocalSession = false;
  /// باز/بسته بودن فهرست سرورهای حساب در تب کانفیگ من
  bool _jetServersExpanded = false;
  bool _jetAiSheetOpen = false;
  int? _aiSessionOkAtMs;
  int? _aiLastSuggestAtMs;
  Map<String, dynamic>? _aiLastSuggestion;
  int _aiBgProbeAtMs = 0;
  int? _aiRecoveryStartedMs;
  String? _aiRecoveryReason;
  /// پیام داخل شیت ه.م (جلوی sheet؛ نه پشت آن)
  String? _jetAiBannerMsg;
  bool _jetAiBannerError = false;
  static const FlutterSecureStorage _secureStore = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );
  List<ServerModel> serverList = [];
  int selectedServerIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _geminiDiagReady = _restoreGeminiApiLogs();
    _restorePendingPayToken();

    _initCore();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.96, end: 1.07).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _rotateController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();

    _loadSavedPreferences().then((_) => _restoreWantConnectedAfterLoad());
    _fetchCurrentIp();
    // بررسی نامحسوس نسخه (فقط اگر ادمین enabled کرده باشد)
    Future.delayed(const Duration(seconds: 2), () async {
      if (!mounted) return;
      await _cleanupInstalledUpdateIfNeeded();
      if (mounted) _checkAppUpdate(silent: true);
      // حضور کلاینت — fire-and-forget
      if (mounted) unawaited(_reportClientPresence());
    });
  }

  Future<void> _initCore() async {
    await flutterV2ray.initialize(
      notificationIconResourceType: 'mipmap',
      notificationIconResourceName: 'ic_launcher',
    );
  }

  /// آماده‌سازی کانفیگ برای هسته: JSON خام پاسارگاد یا لینک vless://
  /// اطمینان از inbound محلی HTTP روی 10809 تا اپ بتواند IP خروجی را بخواند
  String _ensureLocalHttpInbound(String configJson) {
    try {
      final decoded = jsonDecode(configJson);
      if (decoded is! Map) return configJson;
      final map = Map<String, dynamic>.from(decoded as Map);
      final inbounds = <dynamic>[];
      if (map['inbounds'] is List) {
        inbounds.addAll(List<dynamic>.from(map['inbounds'] as List));
      }
      bool hasHttp10809 = false;
      for (final ib in inbounds) {
        if (ib is! Map) continue;
        final proto = '${ib['protocol'] ?? ''}'.toLowerCase();
        final port = ib['port'];
        if (proto == 'http' && (port == 10809 || port == '10809')) {
          hasHttp10809 = true;
          break;
        }
      }
      if (!hasHttp10809) {
        inbounds.add({
          'tag': 'http-in-jet',
          'port': 10809,
          'listen': '127.0.0.1',
          'protocol': 'http',
          'settings': {
            'timeout': 0,
            'allowTransparent': false,
          },
          'sniffing': {
            'enabled': true,
            'destOverride': ['http', 'tls', 'quic'],
            'routeOnly': false,
          },
        });
      }
      // SOCKS کمکی
      bool hasSocks = false;
      for (final ib in inbounds) {
        if (ib is! Map) continue;
        final proto = '${ib['protocol'] ?? ''}'.toLowerCase();
        if (proto == 'socks') {
          hasSocks = true;
          break;
        }
      }
      if (!hasSocks) {
        inbounds.add({
          'tag': 'socks-in-jet',
          'port': 10808,
          'listen': '127.0.0.1',
          'protocol': 'socks',
          'settings': {
            'auth': 'noauth',
            'udp': true,
          },
          'sniffing': {
            'enabled': true,
            'destOverride': ['http', 'tls', 'quic'],
            'routeOnly': false,
          },
        });
      }
      // sniffing روی inboundهای موجود (کمک به روتینگ دامنه‌ای)
      for (var i = 0; i < inbounds.length; i++) {
        final ib = inbounds[i];
        if (ib is! Map) continue;
        final m = Map<String, dynamic>.from(ib);
        final sniff = m['sniffing'];
        if (sniff is! Map || sniff['enabled'] != true) {
          m['sniffing'] = {
            'enabled': true,
            'destOverride': ['http', 'tls', 'quic'],
            'routeOnly': false,
          };
          inbounds[i] = m;
        }
      }
      map['inbounds'] = inbounds;
      return jsonEncode(map);
    } catch (_) {
      return configJson;
    }
  }

  String _prepareConfigForCore(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return s;

    if (s.startsWith('{')) {
      try {
        final decoded = jsonDecode(s);
        if (decoded is Map) {
          final map = Map<String, dynamic>.from(decoded);
          _injectIranDomainDirectRules(map);
          return _ensureLocalHttpInbound(jsonEncode(map));
        }
      } catch (_) {
        return s;
      }
      return s;
    }

    if (s.startsWith('vless://') ||
        s.startsWith('vmess://') ||
        s.startsWith('trojan://') ||
        s.startsWith('ss://')) {
      try {
        final parsedUrl = V2ray.parseFromURL(s);
        final full = parsedUrl.getFullConfiguration();
        try {
          final decoded = jsonDecode(full);
          if (decoded is Map) {
            final map = Map<String, dynamic>.from(decoded);
            _injectIranDomainDirectRules(map);
            return _ensureLocalHttpInbound(jsonEncode(map));
          }
        } catch (_) {}
        return _ensureLocalHttpInbound(full);
      } catch (_) {
        return s;
      }
    }

    return s;
  }

  void _injectIranDomainDirectRules(Map<String, dynamic> cfg) {
    // همیشه شبکهٔ محلی (LAN) مستقیم — لازم برای Smart View / Miracast / Cast محلی
    // دامنه‌های .ir فقط وقتی تونل «کل گوشی» نیست
    // + پایداری استریم (یوتیوب و …): بلاک QUIC/UDP:443 تا روی TCP بیفتد
    String directTag = 'direct';
    String blockTag = 'block';
    final outs = cfg['outbounds'];
    if (outs is List) {
      var foundDirect = false;
      var foundBlock = false;
      for (final o in outs) {
        if (o is! Map) continue;
        final tag = '${o['tag'] ?? ''}'.toLowerCase();
        final proto = '${o['protocol'] ?? ''}'.toLowerCase();
        if (tag == 'direct' || tag == 'freedom' || tag == 'direct-out') {
          directTag = '${o['tag']}';
          foundDirect = true;
        } else if (!foundDirect && proto == 'freedom') {
          directTag = '${o['tag'] ?? 'direct'}';
          foundDirect = true;
        }
        if (tag == 'block' || tag == 'blocked' || tag == 'blackhole') {
          blockTag = '${o['tag']}';
          foundBlock = true;
        } else if (!foundBlock && proto == 'blackhole') {
          blockTag = '${o['tag'] ?? 'block'}';
          foundBlock = true;
        }
      }
      if (!foundDirect) {
        outs.add({'protocol': 'freedom', 'tag': 'direct'});
        directTag = 'direct';
      }
      if (!foundBlock) {
        outs.add({'protocol': 'blackhole', 'tag': 'block'});
        blockTag = 'block';
      }
    } else {
      cfg['outbounds'] = [
        {'protocol': 'freedom', 'tag': 'direct'},
        {'protocol': 'blackhole', 'tag': 'block'},
      ];
      directTag = 'direct';
      blockTag = 'block';
    }

    // DNS پایدار + ترجیح IPv4 (کاهش گیر یوتیوب روی IPv6 نیمه‌کاره)
    if (cfg['dns'] is! Map) {
      cfg['dns'] = {
        'servers': ['1.1.1.1', '8.8.8.8'],
        'queryStrategy': 'UseIPv4',
      };
    } else {
      final dns = Map<String, dynamic>.from(cfg['dns'] as Map);
      if (dns['servers'] is! List || (dns['servers'] as List).isEmpty) {
        dns['servers'] = ['1.1.1.1', '8.8.8.8'];
      }
      dns['queryStrategy'] = dns['queryStrategy'] ?? 'UseIPv4';
      cfg['dns'] = dns;
    }

    final privateRule = {
      'type': 'field',
      'ip': [
        'geoip:private',
        '10.0.0.0/8',
        '127.0.0.0/8',
        '172.16.0.0/12',
        '192.168.0.0/16',
        '169.254.0.0/16',
        '224.0.0.0/4',
      ],
      'outboundTag': directTag,
    };

    final iranRule = {
      'type': 'field',
      'domain': List<String>.from(_iranDomains),
      'outboundTag': directTag,
    };

    // QUIC = UDP/443 — بلاک تا کلاینت‌ها (یوتیوب و …) به TCP برگردند
    final quicBlockRule = {
      'type': 'field',
      'network': 'udp',
      'port': '443',
      'outboundTag': blockTag,
    };

    Map<String, dynamic> routing = cfg['routing'] is Map
        ? Map<String, dynamic>.from(cfg['routing'] as Map)
        : {'domainStrategy': 'IPIfNonMatch', 'rules': <dynamic>[]};
    final rules = <dynamic>[];
    if (routing['rules'] is List) {
      rules.addAll(List<dynamic>.from(routing['rules'] as List));
    }

    final hasPrivate = rules.any((r) =>
        r is Map &&
        r['ip'] is List &&
        (r['ip'] as List).any((d) => '$d'.contains('private') || '$d'.contains('192.168')));
    if (!hasPrivate) {
      rules.insert(0, privateRule);
    }

    if (tunnelMode != 'full') {
      final hasIran = rules.any((r) =>
          r is Map &&
          r['domain'] is List &&
          (r['domain'] as List).any((d) => '$d'.contains('.ir')));
      if (!hasIran) {
        rules.insert(0, iranRule);
      }
    }

    final hasQuicBlock = rules.any((r) =>
        r is Map &&
        '${r['network'] ?? ''}'.toLowerCase() == 'udp' &&
        '${r['port'] ?? ''}'.contains('443') &&
        ('${r['outboundTag'] ?? ''}'.toLowerCase().contains('block') ||
            '${r['outboundTag'] ?? ''}'.toLowerCase().contains('blackhole')));
    if (!hasQuicBlock) {
      // بعد از private/iran — قبل از قوانین عمومی پنل
      var insertAt = 0;
      if (hasPrivate) insertAt++;
      if (tunnelMode != 'full') {
        final hasIranNow = rules.any((r) =>
            r is Map &&
            r['domain'] is List &&
            (r['domain'] as List).any((d) => '$d'.contains('.ir')));
        if (hasIranNow) insertAt++;
      }
      if (insertAt > rules.length) insertAt = rules.length;
      rules.insert(insertAt, quicBlockRule);
    }

    routing['rules'] = rules;
    routing['domainStrategy'] = routing['domainStrategy'] ?? 'IPIfNonMatch';
    cfg['routing'] = routing;
  }

  static const List<String> _alwaysDirectPackages = [
    'com.jetconfig.vpn',
    'com.android.systemui',
    'com.android.phone',
    'com.android.server.telecom',
    'com.android.settings',
  ];

  /// Smart View / Screen Mirroring / Cast محلی — همیشه خارج از تونل
  static const List<String> _castMirrorPackages = [
    'com.samsung.android.smartmirroring',
    'com.samsung.android.screenmirroring',
    'com.samsung.android.allshare.service.mediashare',
    'com.samsung.android.allshare.service.fileshare',
    'com.samsung.android.mdx',
    'com.samsung.android.mdx.kit',
    'com.samsung.android.mdx.quickboard',
    'com.samsung.android.tvplus',
    'com.samsung.android.video',
    'com.samsung.android.homemenu',
    'com.samsung.android.app.tvout',
    'com.sec.android.app.wfctrl',
    'com.samsung.android.oneconnect',
    'com.samsung.android.networkstack',
    // gms/gsf نباید از تونل خارج شوند — یوتیوب و سرویس‌های گوگل به آن‌ها وابسته‌اند
    // (خروجشان باعث پخش‌نشدن اپ یوتیوب می‌شد؛ مرورگر مشکلی نداشت)
    'com.google.android.apps.chromecast.app',
    'com.google.android.apps.nbu.files',
    'com.android.companiondevicemanager',
    'com.android.networkstack',
    'com.android.networkstack.tethering',
    'com.samsung.android.mobileservice',
    'com.samsung.android.cmfa.framework',
    'com.samsung.android.scs',
    'com.samsung.android.wifi.p2paware',
    'com.sec.android.daemonapp',
    'com.samsung.android.sm.devicesecurity',
    'com.samsung.android.themecenter',
  ];


  /// خانواده‌های پکیج — با تیک یکی، مرتبط‌های نصب‌شده نامحسوس اضافه می‌شوند
  /// (نسخه‌های رسمی/لایت/بتا + WebView/سرویس‌های لازم برای همان خانواده)
  static const Map<String, List<String>> _relatedVpnPackages = {
    // —— تلگرام ——
    'org.telegram.messenger': [
      'org.telegram.messenger',
      'org.telegram.messenger.web',
      'org.telegram.messenger.beta',
      'org.thunderdog.challegram',
      'org.telegram.plus',
      'nekox.messenger',
      'com.android.webview',
      'com.google.android.webview',
    ],
    'org.telegram.messenger.web': [
      'org.telegram.messenger',
      'org.telegram.messenger.web',
      'org.telegram.messenger.beta',
      'com.android.chrome',
      'com.chrome.beta',
      'com.google.android.apps.chrome',
      'com.sec.android.app.sbrowser',
      'org.mozilla.firefox',
      'com.android.webview',
      'com.google.android.webview',
    ],
    'org.telegram.messenger.beta': [
      'org.telegram.messenger',
      'org.telegram.messenger.web',
      'org.telegram.messenger.beta',
    ],
    'org.thunderdog.challegram': [
      'org.thunderdog.challegram',
      'org.telegram.messenger',
      'org.telegram.messenger.web',
    ],
    // —— اینستا / تردز ——
    'com.instagram.android': [
      'com.instagram.android',
      'com.instagram.barcelona',
      'com.instagram.android.preload',
      'com.instagram.lite',
      'com.android.webview',
      'com.google.android.webview',
    ],
    'com.instagram.barcelona': [
      'com.instagram.android',
      'com.instagram.barcelona',
    ],
    'com.instagram.lite': [
      'com.instagram.android',
      'com.instagram.lite',
    ],
    // —— فیسبوک / مسنجر ——
    'com.facebook.katana': [
      'com.facebook.katana',
      'com.facebook.lite',
      'com.facebook.orca',
      'com.facebook.mlite',
      'com.facebook.system',
      'com.facebook.appmanager',
      'com.facebook.services',
      'com.android.webview',
      'com.google.android.webview',
    ],
    'com.facebook.orca': [
      'com.facebook.orca',
      'com.facebook.katana',
      'com.facebook.mlite',
      'com.facebook.lite',
    ],
    'com.facebook.lite': [
      'com.facebook.lite',
      'com.facebook.katana',
      'com.facebook.orca',
    ],
    // —— واتساپ ——
    'com.whatsapp': [
      'com.whatsapp',
      'com.whatsapp.w4b',
    ],
    'com.whatsapp.w4b': [
      'com.whatsapp',
      'com.whatsapp.w4b',
    ],
    // —— یوتیوب ——
    'com.google.android.youtube': [
      'com.google.android.youtube',
      'com.google.android.apps.youtube.music',
      'com.google.android.youtube.tv',
      'com.vanced.android.youtube',
      'app.revanced.android.youtube',
      'com.android.vending',
    ],
    'com.google.android.apps.youtube.music': [
      'com.google.android.apps.youtube.music',
      'com.google.android.youtube',
    ],
    // —— توییتر / X ——
    'com.twitter.android': [
      'com.twitter.android',
      'com.twitter.android.lite',
      'com.android.webview',
      'com.google.android.webview',
    ],
    // —— تیک‌تاک ——
    'com.zhiliaoapp.musically': [
      'com.zhiliaoapp.musically',
      'com.ss.android.ugc.trill',
      'com.ss.android.ugc.aweme',
      'com.android.webview',
      'com.google.android.webview',
    ],
    'com.ss.android.ugc.trill': [
      'com.ss.android.ugc.trill',
      'com.zhiliaoapp.musically',
    ],
    // —— دیسکورد ——
    'com.discord': [
      'com.discord',
      'com.android.webview',
      'com.google.android.webview',
    ],
    // —— ردیت ——
    'com.reddit.frontpage': [
      'com.reddit.frontpage',
      'com.reddit.frontpage.lite',
      'com.android.webview',
      'com.google.android.webview',
    ],
    // —— اسپاتیفای ——
    'com.spotify.music': [
      'com.spotify.music',
      'com.spotify.lite',
    ],
    // —— لینکدین ——
    'com.linkedin.android': [
      'com.linkedin.android',
      'com.android.webview',
      'com.google.android.webview',
    ],
    // —— اسنپ‌چت ——
    'com.snapchat.android': [
      'com.snapchat.android',
      'com.android.webview',
      'com.google.android.webview',
    ],
    // —— پین‌ترست ——
    'com.pinterest': [
      'com.pinterest',
      'com.android.webview',
      'com.google.android.webview',
    ],
    // —— ChatGPT / OpenAI ——
    'com.openai.chatgpt': [
      'com.openai.chatgpt',
      'com.android.webview',
      'com.google.android.webview',
      'com.android.chrome',
    ],
    // —— گوگل (جستجو / جیمیل / مپ) ——
    'com.google.android.googlequicksearchbox': [
      'com.google.android.googlequicksearchbox',
      'com.google.android.gm',
      'com.google.android.apps.maps',
    ],
    'com.google.android.gm': [
      'com.google.android.gm',
      'com.google.android.gms',
    ],
    'com.google.android.apps.maps': [
      'com.google.android.apps.maps',
    ],
    // —— مرورگرها + WebView ——
    'com.android.chrome': [
      'com.android.chrome',
      'com.chrome.beta',
      'com.chrome.dev',
      'com.chrome.canary',
      'com.google.android.apps.chrome',
      'com.android.webview',
      'com.google.android.webview',
    ],
    'com.chrome.beta': [
      'com.android.chrome',
      'com.chrome.beta',
      'com.android.webview',
      'com.google.android.webview',
    ],
    'com.google.android.apps.chrome': [
      'com.android.chrome',
      'com.google.android.apps.chrome',
      'com.android.webview',
      'com.google.android.webview',
    ],
    'org.mozilla.firefox': [
      'org.mozilla.firefox',
      'org.mozilla.firefox_beta',
      'org.mozilla.focus',
      'org.mozilla.fenix',
    ],
    'com.sec.android.app.sbrowser': [
      'com.sec.android.app.sbrowser',
      'com.sec.android.app.sbrowser.beta',
      'com.android.webview',
      'com.google.android.webview',
    ],
    'com.opera.browser': [
      'com.opera.browser',
      'com.opera.mini.native',
      'com.opera.mini.android',
    ],
    'com.brave.browser': [
      'com.brave.browser',
      'com.brave.browser_beta',
    ],
    'com.microsoft.emmx': [
      'com.microsoft.emmx',
    ],
    'com.android.webview': [
      'com.android.webview',
      'com.google.android.webview',
    ],
    'com.google.android.webview': [
      'com.android.webview',
      'com.google.android.webview',
    ],
    // —— سیگنال / تلگرام‌مانند ——
    'org.thoughtcrime.securesms': [
      'org.thoughtcrime.securesms',
    ],
    // —— اسکایپ ——
    'com.skype.raider': [
      'com.skype.raider',
      'com.skype.m2',
    ],
    // —— تلگرام‌های متفرقه رایج ایران ——
    'org.telegram.plus': [
      'org.telegram.plus',
      'org.telegram.messenger',
      'org.telegram.messenger.web',
    ],
    'nekox.messenger': [
      'nekox.messenger',
      'org.telegram.messenger',
    ],
  };

  Set<String> _expandRelatedPackages(Iterable<String> selected) {
    final out = <String>{...selected};
    for (final pkg in List<String>.from(out)) {
      final rel = _relatedVpnPackages[pkg];
      if (rel != null) out.addAll(rel);
      for (final entry in _relatedVpnPackages.entries) {
        if (entry.value.contains(pkg)) out.addAll(entry.value);
      }
    }
    return out;
  }

  /// اعضای خانوادهٔ یک پکیج (برای تیک/حذف هوشمند در UI)
  Set<String> _familyOf(String pkg) {
    final out = <String>{pkg};
    final rel = _relatedVpnPackages[pkg];
    if (rel != null) out.addAll(rel);
    for (final entry in _relatedVpnPackages.entries) {
      if (entry.value.contains(pkg)) out.addAll(entry.value);
    }
    return out;
  }


  Future<void> _loadCachedTunnelBypass() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('tunnel_bypass_json');
      if (raw == null || raw.isEmpty) return;
      final data = json.decode(raw);
      if (data is! Map) return;
      _applyTunnelBypassMap(Map<String, dynamic>.from(data), save: false);
    } catch (e) {
      debugPrint('loadCachedTunnelBypass: $e');
    }
  }

  void _applyTunnelBypassMap(Map<String, dynamic> data, {bool save = true}) {
    try {
      final pkgs = data['packages'];
      final doms = data['domains'];
      if (pkgs is List && pkgs.isNotEmpty) {
        final list = pkgs.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
        if (list.length >= 10) {
          _iranPackages = list;
        }
      }
      if (doms is List && doms.isNotEmpty) {
        final list = doms.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
        if (list.isNotEmpty) {
          _iranDomains = list;
        }
      }
      if (save) {
        SharedPreferences.getInstance().then((prefs) async {
          await prefs.setString('tunnel_bypass_json', json.encode(data));
          await prefs.setInt('tunnel_bypass_fetched_at', DateTime.now().millisecondsSinceEpoch);
        });
      }
    } catch (e) {
      debugPrint('applyTunnelBypassMap: $e');
    }
  }

  /// لیست اپ/دامنه داخلی را در صورت نیاز از سرور تازه می‌کند (fallback = لیست داخل اپ)
  Future<void> _refreshTunnelBypassIfNeeded({bool force = false}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final last = prefs.getInt('tunnel_bypass_fetched_at') ?? 0;
      final ageMs = DateTime.now().millisecondsSinceEpoch - last;
      final maxAge = tunnelBypassRefreshHours * 3600 * 1000;
      if (!force && last > 0 && ageMs < maxAge) {
        return;
      }
      final res = await http
          .get(Uri.parse(tunnelBypassMetaUrl))
          .timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return;
      final data = json.decode(res.body);
      if (data is Map) {
        _applyTunnelBypassMap(Map<String, dynamic>.from(data), save: true);
        debugPrint('tunnel bypass list refreshed (${_iranPackages.length} pkgs)');
      }
    } catch (e) {
      debugPrint('refreshTunnelBypass: $e');
    }
  }

  /// حالت «انتخاب من»: هر اپی که تیک نخورده مستقیم است؛ فقط تیک‌خورده‌ها از VPN
  Future<List<String>?> _blockedAppsForConnect() async {
    final castBypass = <String>{
      ..._alwaysDirectPackages,
      ..._castMirrorPackages,
    };

    // حتی «کل گوشی»: سرویس‌های آینه‌سازی/Cast محلی مستقیم بمانند
    if (tunnelMode == 'full') {
      return castBypass.toList();
    }
    if (tunnelMode == 'bypass_local') {
      return {..._iranPackages, ...castBypass}.toList();
    }

    if (selectedVpnPackages.isEmpty) {
      return {..._iranPackages, ...castBypass}.toList();
    }

    final selected = _expandRelatedPackages(selectedVpnPackages);
    final block = <String>{...castBypass};

    try {
      // false = شامل اپ‌های سیستم هم بشود تا واقعاً «فقط انتخابی» باشد
      final apps = await InstalledApps.getInstalledApps(excludeSystemApps: false, withIcon: false, detectPlatformType: false);
      for (final a in apps) {
        final pkg = a.packageName;
        if (pkg.isEmpty) continue;
        if (selected.contains(pkg)) continue;
        block.add(pkg);
      }
    } catch (e) {
      debugPrint('installed_apps error: $e');
      for (final item in selectableVpnApps) {
        final pkg = item['pkg']!;
        if (!selected.contains(pkg)) block.add(pkg);
      }
      block.addAll(_iranPackages);
    }

    for (final p in _iranPackages) {
      if (!selected.contains(p)) block.add(p);
    }

    return block.toList();
  }

  String get tunnelModeLabel {
    switch (tunnelMode) {
      case 'full':
        return 'کل گوشی';
      case 'selected':
        return 'انتخاب من';
      default:
        return 'هوشمند'; // تونل: بجز برنامه‌های داخلی
    }
  }

  bool _statusMeansConnected(String? state) {
    final st = (state ?? '').toUpperCase().trim();
    return st == 'CONNECTED';
  }

  bool _statusMeansDisconnected(String? state) {
    final st = (state ?? '').toUpperCase().trim();
    if (st.isEmpty) return false;
    return st.contains('DISCONNECT') ||
        st == 'IDLE' ||
        st == 'NONE' ||
        st == 'STOPPED' ||
        st == 'NO_PROCESS';
  }

  /// وضعیت واقعی دکمه/UI — هسته CONNECTED + تأیید تأخیر واقعی

  /// stop هسته با علامت «خودمان قطع کردیم» تا بازیابی هوشمند اشتباهی نزند
  Future<void> _stopVpnCore({bool userIntent = true}) async {
    if (userIntent) {
      _weInitiatedStop = true;
      _userWantsConnected = false;
      _isRecovering = false;
    }
    try {
      await flutterV2ray.stopV2Ray();
    } catch (_) {}
  }


  void _connLog(String msg) {
    final n = DateTime.now();
    final ts = '${n.hour.toString().padLeft(2, '0')}:'
        '${n.minute.toString().padLeft(2, '0')}:'
        '${n.second.toString().padLeft(2, '0')}';
    final line = '$ts  $msg';
    _connLogs.insert(0, line);
    if (_connLogs.length > _connLogMax) {
      _connLogs.removeRange(_connLogMax, _connLogs.length);
    }
    debugPrint('CONN $line');
  }


  static const String _kGeminiDiagPrefsKey = 'jet_gemini_api_diag_v1';

  Future<void> _restoreGeminiApiLogs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kGeminiDiagPrefsKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = json.decode(raw);
      if (decoded is! List) return;
      final saved = decoded.whereType<String>();
      final merged = <String>{..._geminiApiLogs, ...saved}.take(50).toList();
      _geminiApiLogs
        ..clear()
        ..addAll(merged);
    } catch (_) {}
  }

  Future<void> _flushGeminiApiLogs() async {
    try {
      await _geminiDiagReady;
      await _geminiDiagWriteQueue;
    } catch (_) {}
  }

  void _geminiApiLog(
    String event, {
    String action = 'chat',
    int? httpStatus,
    String? apiStatus,
    String? message,
    String? exceptionType,
    String? endpoint,
    String? method,
    String? contentType,
    String? server,
    String? requestId,
    String? bodyKind,
    String? model,
  }) {
    final now = DateTime.now();
    var safe = (message ?? '').replaceAll(RegExp(r'[\r\n]+'), ' ').trim();
    safe = safe
        .replaceAll(RegExp(r'AIza[0-9A-Za-z_\-]{10,}'), '[REDACTED_KEY]')
        .replaceAll(RegExp(r'(key\s*[=:]\s*)[^&\s,;]+', caseSensitive: false), r'$1[REDACTED]')
        .replaceAll(RegExp(r'(authorization\s*[:=]\s*bearer\s+)[^\s,;]+', caseSensitive: false), r'$1[REDACTED]')
        .replaceAll(RegExp(r'(cookie\s*[:=]\s*)[^\s,;]+', caseSensitive: false), r'$1[REDACTED]')
        .replaceAll(RegExp(r'https?://[^\s]+'), '[REDACTED_URL]');
    if (safe.length > 240) safe = '${safe.substring(0, 240)}…';
    final ep = (endpoint == null || endpoint.isEmpty)
        ? 'unspecified'
        : endpoint.replaceAll(RegExp(r'key=[^&\s]+'), 'key=[REDACTED]');
    final line = '${now.toIso8601String()} | action=$action | event=$event'
        ' | endpoint=$ep'
        '${method == null || method.isEmpty ? '' : ' | method=$method'}'
        '${model == null || model.isEmpty ? '' : ' | model=$model'}'
        '${httpStatus == null ? '' : ' | HTTP=$httpStatus'}'
        '${contentType == null || contentType.isEmpty ? '' : ' | contentType=$contentType'}'
        '${server == null || server.isEmpty ? '' : ' | server=$server'}'
        '${requestId == null || requestId.isEmpty ? '' : ' | reqId=$requestId'}'
        '${bodyKind == null || bodyKind.isEmpty ? '' : ' | body=$bodyKind'}'
        '${apiStatus == null || apiStatus.isEmpty ? '' : ' | status=$apiStatus'}'
        '${exceptionType == null || exceptionType.isEmpty ? '' : ' | exception=$exceptionType'}'
        '${safe.isEmpty ? '' : ' | message=$safe'}';
    _geminiApiLogs.insert(0, line);
    if (_geminiApiLogs.length > 50) _geminiApiLogs.removeRange(50, _geminiApiLogs.length);
    _geminiDiagWriteQueue = _geminiDiagWriteQueue.then<void>((_) async {
      await _geminiDiagReady;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kGeminiDiagPrefsKey, json.encode(_geminiApiLogs.take(50).toList()));
    }).catchError((_) {});
    debugPrint('GEMINI_DIAG $line');
  }

  /// تشخیص پاسخ HTML گیت‌وی/فیلتر در برابر JSON رسمی API
  Map<String, String> _geminiDescribeResponse(http.Response res) {
    final ct = (res.headers['content-type'] ?? res.headers['Content-Type'] ?? '').toLowerCase();
    final server = res.headers['server'] ?? res.headers['Server'] ?? '';
    final reqId = res.headers['x-request-id'] ??
        res.headers['X-Request-Id'] ??
        res.headers['x-guploader-uploadid'] ??
        res.headers['x-goog-request-id'] ??
        '';
    final body = res.body;
    final trimmed = body.trimLeft();
    final looksHtml = ct.contains('text/html') ||
        trimmed.toLowerCase().startsWith('<!doctype') ||
        trimmed.toLowerCase().startsWith('<html');
    String bodyKind = 'unknown';
    if (looksHtml) {
      bodyKind = 'html_gateway';
    } else if (ct.contains('json') || trimmed.startsWith('{')) {
      bodyKind = 'json';
    } else if (trimmed.isEmpty) {
      bodyKind = 'empty';
    } else {
      bodyKind = 'text';
    }
    String snippet = '';
    if (looksHtml) {
      // عنوان تقریبی صفحه HTML بدون محتوای طولانی
      final titleMatch = RegExp(r'<title[^>]*>([^<]*)</title>', caseSensitive: false).firstMatch(body);
      final title = titleMatch != null ? titleMatch.group(1)!.trim() : '';
      snippet = title.isNotEmpty ? 'html_title=$title' : 'html_body_len=${body.length}';
    } else {
      snippet = _redactSecrets(body.replaceAll(RegExp(r'\s+'), ' ').trim());
      if (snippet.length > 200) snippet = '${snippet.substring(0, 200)}…';
    }
    return {
      'contentType': ct.length > 80 ? ct.substring(0, 80) : ct,
      'server': server.length > 60 ? server.substring(0, 60) : server,
      'requestId': reqId.length > 80 ? reqId.substring(0, 80) : reqId,
      'bodyKind': bodyKind,
      'snippet': snippet,
    };
  }

  String _maskSupportUsername(String? username) {
    final value = (username ?? '').trim();
    if (value.isEmpty) return 'نامشخص';
    if (value.length <= 2) return '***';
    return '${value.substring(0, 2)}***${value.substring(value.length - 2)}';
  }

  String _supportField(Map<String, dynamic> data, String key) {
    final value = data[key];
    if (value == null || '$value'.trim().isEmpty || '$value' == 'null') {
      return 'نامشخص';
    }
    return '$value';
  }

  List<String> _buildSubscriptionDiagnosticLines() {
    final data = userData;
    if (data == null) return const ['اطلاعات اشتراک: در نشست فعلی دریافت نشده است'];

    final totalRaw = data['total_gb'];
    final total = totalRaw is num ? totalRaw.toDouble() : double.tryParse('$totalRaw');
    final remainingRaw = data['remaining_gb'];
    final remaining = remainingRaw is num
        ? remainingRaw.toDouble()
        : double.tryParse('$remainingRaw');
    final totalText = total == null
        ? 'نامشخص'
        : total <= 0
            ? 'نامحدود'
            : '${total.toStringAsFixed(total % 1 == 0 ? 0 : 2)} GB';
    final remainingText = total != null && total <= 0
        ? 'نامحدود'
        : remaining == null
            ? 'نامشخص'
            : '${remaining.toStringAsFixed(remaining % 1 == 0 ? 0 : 2)} GB';
    final isTest = data['is_test_service'] == true ||
        data['is_test_service'] == 1 ||
        data['is_test_service'] == '1' ||
        data['is_test'] == true;
    final cycleKnown = data['cycle_known'] == true ||
        data['cycle_known'] == 1 ||
        data['cycle_known'] == '1';

    return [
      'وضعیت اشتراک: ${_hasActiveSubscription(data) ? 'فعال/قابل استفاده' : 'غیرفعال یا نامشخص'}',
      'وضعیت پاسخ سرور: ${_supportField(data, 'status')}',
      'وجود اشتراک در API: ${_supportField(data, 'has_subscription')}',
      'شناسه پلن: ${_supportField(data, 'plan_key')}',
      'اشتراک آزمایشی: ${isTest ? 'بله' : 'خیر/نامشخص'}',
      'حجم کل: $totalText',
      'حجم باقی‌مانده: $remainingText',
      'حجم پلن: ${_supportField(data, 'plan_volume_gb')} GB',
      'حجم تمدید اخیر: ${_supportField(data, 'last_renew_gb')} GB',
      'حجم چرخه: ${_supportField(data, 'volume_cycle_gb')} GB',
      'حجم نمایشی چرخه: ${_supportField(data, 'display_total_gb')} GB',
      'درصد مصرف چرخه: ${_supportField(data, 'used_cycle_percent')}%',
      'چرخه مصرف تأییدشده توسط سرور: ${cycleKnown ? 'بله' : 'خیر/نامشخص'}',
      'اعتبار زمانی باقی‌مانده: ${_supportField(data, 'expire_days')}',
      'هشدار نزدیک اتمام حجم: ${_supportField(data, 'should_warn_volume')}',
    ];
  }

  Future<String> _buildSupportDiagnosticReportAsync({int maxLogLines = 30}) async {
    await _flushGeminiApiLogs();
    return _buildSupportDiagnosticReport(maxLogLines: maxLogLines);
  }

  String _buildSupportDiagnosticReport({int maxLogLines = 30}) {
    final selected = serverList.isNotEmpty
        ? serverList[selectedServerIndex.clamp(0, serverList.length - 1)]
        : null;
    final connectionState = _isVpnConnected
        ? 'متصل'
        : isConnecting
            ? 'در حال اتصال'
            : 'قطع';
    final recentLogs = _connLogs.take(maxLogLines).toList().reversed.toList();
    final selectedProtocolPort = selected == null
        ? 'نامشخص'
        : selected.protocol + '/' + selected.port.toString();
    final selectedPing = selected == null || selected.ping <= 0
        ? 'نامشخص'
        : selected.ping.toString() + ' ms';
    return [
      'JET VPN — گزارش فنی پشتیبانی',
      'زمان محلی: ${DateTime.now().toIso8601String()}',
      'نسخه: $appVersion | Build: $appVersionCode | Channel: $apkChannel',
      'سیستم‌عامل: ${Platform.operatingSystem} | ${Platform.operatingSystemVersion}',
      'حساب: ${_maskSupportUsername(savedUser ?? userData?['username']?.toString())}',
      'وضعیت اتصال: $connectionState',
      'وضعیت هسته: ${v2rayStatus.state ?? 'نامشخص'}',
      'اتصال تأییدشده: ${_connectionVerified ? 'بله' : 'خیر'}',
      'حالت اتصال: ${connectionModeSmart ? 'هوشمند' : 'دستی'}',
      'حالت تونل: $tunnelMode',
      'سرور منتخب: ${selected?.name ?? 'انتخاب نشده'}',
      'پروتکل/پورت: $selectedProtocolPort',
      'پینگ سرور منتخب: $selectedPing',
      'پینگ اتصال فعال: ${activePing >= 0 ? '$activePing ms' : 'نامشخص'}',
      '--- گزارش اشتراک ---',
      ..._buildSubscriptionDiagnosticLines(),
      '--- رویدادهای اخیر اتصال ---',
      if (recentLogs.isEmpty) 'در این نشست رویداد اتصالی ثبت نشده است',
      ...recentLogs,
      '--- گزارش تشخیصی Gemini (رویدادهای ذخیره‌شده روی دستگاه) ---',
      if (_geminiApiLogs.isEmpty) 'هیچ رویداد Gemini در این دستگاه ثبت نشده است',
      ..._geminiApiLogs.reversed,
    ].join('\n');
  }

  static const String _kWantConnectedPref = 'vpn_user_wants_connected';

  Future<void> _persistWantConnected(bool want) async {
    try {
      final p = await SharedPreferences.getInstance();
      if (want) {
        await p.setBool(_kWantConnectedPref, true);
      } else {
        await p.setBool(_kWantConnectedPref, false);
      }
    } catch (_) {}
  }

  Future<void> _clearStaleNativeStopFlags() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.reload();
      await p.remove('v2ray_user_stop');
      await p.remove('flutter.v2ray_user_stop');
    } catch (_) {}
    try {
      final dir = await getApplicationDocumentsDirectory();
      final f = File('${dir.path}/jet_vpn_user_stop');
      if (await f.exists()) await f.delete();
    } catch (_) {}
    try {
      // filesDir marker if plugin uses it via path_provider support
    } catch (_) {}
  }

  Future<bool> _peekNativeUserStop() async {
    var found = false;
    // ۱) فایل مارکر (قابل‌اطمینان‌تر از prefs بین Native و Flutter)
    try {
      final dir = await getApplicationDocumentsDirectory();
      final f = File('${dir.path}/jet_vpn_user_stop');
      if (await f.exists()) {
        found = true;
        try { await f.delete(); } catch (_) {}
        _connLog('nativeFlag FILE user_stop');
      }
      // بعضی بیلدها support dir جدا دارند
      try {
        final sup = await getApplicationSupportDirectory();
        final f2 = File('${sup.path}/jet_vpn_user_stop');
        if (await f2.exists()) {
          found = true;
          try { await f2.delete(); } catch (_) {}
          _connLog('nativeFlag FILE2 user_stop');
        }
      } catch (_) {}
    } catch (e) {
      _connLog('nativeFlag file err: $e');
    }
    // ۲) SharedPreferences + reload
    try {
      final p = await SharedPreferences.getInstance();
      try { await p.reload(); } catch (_) {}
      if (p.getBool('v2ray_user_stop') == true) {
        found = true;
        await p.remove('v2ray_user_stop');
        try { await p.reload(); } catch (_) {}
        _connLog('nativeFlag PREFS user_stop');
      }
    } catch (e) {
      _connLog('nativeFlag prefs err: $e');
    }
    return found;
  }

  /// فقط قطع عمدی کاربر (دکمه / نوتیف) — intent را باطل می‌کند
  void _applyUserDisconnect({String reason = 'user'}) {
    _connLog('USER_DISCONNECT intent=false ($reason)');
    try {
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      // قطع ناشی از stop داخلی بازیابی را در آمار کاربر قاطی نکن
      final recoveryOwned = _isRecovering || nowMs < _recoveryOwnsStopUntilMs;
      final intentional = reason == 'toggle_button' ||
          reason == 'user' ||
          reason == 'ai_apply' ||
          reason.startsWith('notification');
      if (!recoveryOwned && intentional) {
        final dur = (_aiSessionOkAtMs != null && nowMs > _aiSessionOkAtMs!)
            ? (nowMs - _aiSessionOkAtMs!)
            : null;
        unawaited(_aiLogEvent('disconnect_user', extra: {
          'reason': reason,
          if (dur != null) 'session_ms': dur,
          'hour': DateTime.now().hour,
          'weekday': DateTime.now().weekday,
        }));
      }
      if (!recoveryOwned) {
        _aiSessionOkAtMs = null;
      }
    } catch (_) {}
    _userWantsConnected = false;
    // ignore: unawaited_futures
    _persistWantConnected(false);
    _weInitiatedStop = true;
    _isRecovering = false;
    _recoveryOwnsStopUntilMs = 0;
    _recoveryGen++;
    _connectGen++;
    _verifyGen++;
    _healthFailCount = 0;
    _coreDeadCount = 0;
    _healthSlowMode = false;
    _deviceNetworkDown = false;
    _stopHealthWatch();
    _stopNativeStopPoll();
    isConnecting = false;
    _connectionVerified = false;
    _uiForceDisconnected = true;
    activePing = -1;
    Future(() async {
      try {
        final p = await SharedPreferences.getInstance();
        await p.remove('v2ray_user_stop');
      } catch (_) {}
      try {
        final dir = await getApplicationDocumentsDirectory();
        final f = File('${dir.path}/jet_vpn_user_stop');
        if (await f.exists()) await f.delete();
      } catch (_) {}
    });
  }

  /// مسیر واحد قطع عمدی: intent + stop هسته + UI
  Future<void> _disconnectSameAsMainButton({String reason = 'user'}) async {
    _applyUserDisconnect(reason: reason);
    if (mounted) {
      setState(() {
        _uiForceDisconnected = true;
        _connectionVerified = false;
        activePing = -1;
        isConnecting = false;
        _isRecovering = false;
      });
    }
    try {
      await flutterV2ray.stopV2Ray();
    } catch (e) {
      _connLog('stopV2Ray err: $e');
    }
    try {
      await Future.delayed(const Duration(milliseconds: 200));
      await flutterV2ray.stopV2Ray();
    } catch (_) {}
    Future.delayed(const Duration(milliseconds: 700), () {
      if (mounted) _fetchCurrentIp(force: true);
    });
  }

  /// بازیابی فقط اگر هنوز intent کاربر true باشد
  void _requestSmartRecovery(String reason) {
    if (!connectionModeSmart) {
      _connLog('recovery skip (manual mode) $reason');
      return;
    }
    if (!_userWantsConnected) {
      _connLog('recovery skip (no intent) $reason');
      return;
    }
    if (_weInitiatedStop) {
      _connLog('recovery skip (user stop) $reason');
      return;
    }
    _connLog('recovery request: $reason');
    _scheduleSmartRecovery(reason);
  }

  void _startNativeStopPoll() {
    _nativeStopPoll?.cancel();
    // فقط پرچم نوتیف = قطع دائم کاربر. delay منفی اینجا قطع دائم نمی‌کند.
    _nativeStopPoll = Timer.periodic(const Duration(milliseconds: 700), (_) async {
      if (!mounted) return;
      if (!_userWantsConnected || _weInitiatedStop) {
        if (!_userWantsConnected && !_isRecovering && !isConnecting) {
          _stopNativeStopPoll();
        }
        return;
      }
      try {
        final stop = await _peekNativeUserStop();
        if (stop) {
          _connLog('poll → USER_INITIATED notif flag');
          await _disconnectSameAsMainButton(reason: 'notification_poll');
        }
      } catch (_) {}
    });
  }

  void _stopNativeStopPoll() {
    _nativeStopPoll?.cancel();
    _nativeStopPoll = null;
  }


  bool get _isVpnConnected => LiveConnectionPolicy.isUiConnected(
        coreConnected: _statusMeansConnected(v2rayStatus.state),
        connectionVerified: _connectionVerified,
        forceDisconnected: _uiForceDisconnected,
      );

  /// بعد از CONNECTED هسته: آیا اینترنت از داخل تونل واقعاً جواب می‌دهد؟
  /// [silent]: برگشت به اپ — UI را قرمز/درحال‌اتصال نکن و روی یک بار fail تونل را stop نکن.
  Future<void> _verifyLiveConnection({bool silent = false}) async {
    final gen = ++_verifyGen;
    if (!silent && mounted) {
      setState(() {
        isConnecting = true; // فقط وقتی اتصال تازه شروع شده
        _connectionVerified = false;
      });
    }

    final verification = await _liveConnectionVerifier.verify(
      silent: silent,
      isCurrent: () => mounted && gen == _verifyGen,
      forceDisconnected: () => _uiForceDisconnected,
      coreConnected: () => _statusMeansConnected(v2rayStatus.state),
      getConnectedServerDelay: () => flutterV2ray.getConnectedServerDelay(),
      timeout: const Duration(milliseconds: 4500),
    );
    if (verification.status == LiveConnectionVerificationStatus.cancelled) {
      return;
    }

    if (verification.status == LiveConnectionVerificationStatus.coreDisconnected) {
      if (mounted) {
        setState(() {
          isConnecting = false;
          _connectionVerified = false;
          activePing = -1;
        });
      }
      return;
    }

    final delay = verification.delayMs;

    if (delay >= 0 && delay <= 15000) {
      if (mounted) {
        setState(() {
          _connectionVerified = true;
          _aiSessionOkAtMs = DateTime.now().millisecondsSinceEpoch;
          unawaited(_aiLogEvent('connect_ok', extra: {
            'hour': DateTime.now().hour,
            'weekday': DateTime.now().weekday,
          }));
          isConnecting = false;
          _uiForceDisconnected = false;
          activePing = delay;
        });
      }
      if (!silent) {
        Future.delayed(const Duration(milliseconds: 1500), () {
          if (mounted) _fetchCurrentIp(force: true);
        });
        _fetchCurrentIp(force: true);
      }
      if (connectionModeSmart && _userWantsConnected && !_isRecovering) {
        _startHealthWatch(slow: false);
      }
      return;
    }

    // fail
    debugPrint('verifyLiveConnection failed delay=$delay silent=$silent');

    if (silent) {
      // برگشت به اپ: هسته را stop نکن. اگر هنوز CONNECTED است UI را قطع نشان نده.
      final coreStill = _statusMeansConnected(v2rayStatus.state);
      if (mounted) {
        setState(() {
          if (coreStill && _userWantsConnected && !_uiForceDisconnected) {
            // نمایش وصل بماند؛ پینگ را فعلاً نگه دار یا ناشناس
            _connectionVerified = true;
            isConnecting = false;
            // activePing را صفر نکن مگر نامعتبر بود
          } else {
            _connectionVerified = false;
            isConnecting = false;
            activePing = -1;
          }
        });
      }
      return;
    }

    // یک بار دیگر با تأخیر کوتاه امتحان کن (اولین وصل گاهی delay=-1 لحظه‌ای می‌دهد)
    _connLog('verify FAIL delay=$delay — soft retry');
    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted || gen != _verifyGen || !_userWantsConnected) return;
    if (_uiForceDisconnected || _weInitiatedStop) return;
    if (_statusMeansConnected(v2rayStatus.state)) {
      try {
        final d2 = await flutterV2ray
            .getConnectedServerDelay()
            .timeout(const Duration(milliseconds: 4500));
        if (d2 is int && d2 >= 0 && d2 <= 15000) {
          if (mounted) {
            setState(() {
              _connectionVerified = true;
              isConnecting = false;
              _uiForceDisconnected = false;
              activePing = d2;
            });
          }
          _connLog('verify soft-retry OK d=$d2');
          if (connectionModeSmart && _userWantsConnected && !_isRecovering) {
            _startHealthWatch(slow: false);
          }
          return;
        }
      } catch (_) {}
    }

    // اتصال تازه برقرار نشد — intent را فقط اگر هوشمند نیست باطل کن
    _connLog('verify FAIL delay=$delay');
    try {
      await flutterV2ray.stopV2Ray();
    } catch (_) {}
    if (!mounted || gen != _verifyGen) return;
    setState(() {
      _connectionVerified = false;
      isConnecting = false;
      activePing = -1;
    });
    _fetchCurrentIp(force: true);
    if (connectionModeSmart && _userWantsConnected && !_isRecovering) {
      // stop موقت برای تعویض سرور — weInitiatedStop نگذار تا recovery بلاک نشود
      _requestSmartRecovery('verify_fail');
    } else {
      _applyUserDisconnect(reason: 'verify_fail_manual');
      if (mounted) setState(() {});
      _showToast('اتصال برقرار نشد — سرور قطع یا ناموجود است');
    }
  }

  /// وقتی VPN وصل است، درخواست از پروکسی محلی هسته می‌رود تا IP واقعی خروجی بیاید
  /// پورت‌های inbound محلی هسته (HTTP)
  static const List<int> _localHttpProxyPorts = [10809, 10808, 2081, 2080];

  /// گرفتن IP خام از چند سرویس معتبر (مثل Happ / v2rayNG)
  Future<String?> _httpGetIp({required bool viaProxy}) async {
    final bust = DateTime.now().millisecondsSinceEpoch;
    final urls = <String>[
      'https://api.ipify.org?t=$bust',
      'https://api64.ipify.org?t=$bust',
      'https://icanhazip.com',
      'https://ifconfig.me/ip',
      'https://checkip.amazonaws.com',
    ];

    String? parseIp(String body) {
      final text = body.trim();
      // cloudflare trace: ip=x.x.x.x
      final m = RegExp(r'(?:^|\n)ip=([0-9a-fA-F:\.]+)').firstMatch(text);
      if (m != null) return m.group(1);
      final first = text.split(RegExp(r'[\s,;]+')).firstWhere(
        (s) => s.isNotEmpty,
        orElse: () => '',
      );
      if (first.isEmpty || first.length > 45) return null;
      if (first.contains('<') || first.contains('{')) return null;
      // IPv4 or IPv6-ish
      if (RegExp(r'^\d{1,3}(\.\d{1,3}){3}$').hasMatch(first) ||
          first.contains(':')) {
        return first;
      }
      return null;
    }

    if (viaProxy) {
      for (final port in _localHttpProxyPorts) {
        final client = HttpClient();
        client.connectionTimeout = const Duration(seconds: 4);
        client.idleTimeout = const Duration(seconds: 4);
        client.findProxy = (uri) => 'PROXY 127.0.0.1:$port';
        client.badCertificateCallback = (cert, host, port) => true;
        try {
          for (final u in urls) {
            try {
              final req =
                  await client.getUrl(Uri.parse(u)).timeout(const Duration(seconds: 4));
              req.headers.set(HttpHeaders.cacheControlHeader, 'no-cache');
              req.headers.set(HttpHeaders.pragmaHeader, 'no-cache');
              final res = await req.close().timeout(const Duration(seconds: 4));
              if (res.statusCode == 200) {
                final body = await res.transform(utf8.decoder).join();
                final ip = parseIp(body);
                if (ip != null) return ip;
              }
            } catch (_) {
              continue;
            }
          }
          // cloudflare trace از طریق پروکسی
          try {
            final req = await client
                .getUrl(Uri.parse('https://www.cloudflare.com/cdn-cgi/trace'))
                .timeout(const Duration(seconds: 4));
            final res = await req.close().timeout(const Duration(seconds: 4));
            if (res.statusCode == 200) {
              final body = await res.transform(utf8.decoder).join();
              final ip = parseIp(body);
              if (ip != null) return ip;
            }
          } catch (_) {}
        } finally {
          client.close(force: true);
        }
      }
      // در حالت تونل کامل، سیستم ممکن است خودش از VPN رد کند
    }

    // ——— مسیر مستقیم (بدون پروکسی اپ) — برای حالت قطع الزامی است
    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 6);
    client.idleTimeout = const Duration(seconds: 6);
    // مهم: هرگز پروکسی سیستم/قبلی نماند
    client.findProxy = (uri) => 'DIRECT';
    client.badCertificateCallback = (cert, host, port) => true;
    try {
      for (final u in urls) {
        try {
          final req =
              await client.getUrl(Uri.parse(u)).timeout(const Duration(seconds: 5));
          req.headers.set(HttpHeaders.cacheControlHeader, 'no-cache');
          req.headers.set(HttpHeaders.pragmaHeader, 'no-cache');
          final res = await req.close().timeout(const Duration(seconds: 5));
          if (res.statusCode == 200) {
            final body = await res.transform(utf8.decoder).join();
            final ip = parseIp(body);
            if (ip != null) return ip;
          }
        } catch (_) {
          continue;
        }
      }
      try {
        final req = await client
            .getUrl(Uri.parse('https://www.cloudflare.com/cdn-cgi/trace'))
            .timeout(const Duration(seconds: 5));
        final res = await req.close().timeout(const Duration(seconds: 5));
        if (res.statusCode == 200) {
          final body = await res.transform(utf8.decoder).join();
          final ip = parseIp(body);
          if (ip != null) return ip;
        }
      } catch (_) {}
    } finally {
      client.close(force: true);
    }

    // فال‌بک پکیج http (ممکن است از proxy سیستم اندروید تبعیت کند)
    for (final u in urls) {
      try {
        final res = await http
            .get(
              Uri.parse(u),
              headers: const {
                'Cache-Control': 'no-cache, no-store',
                'Pragma': 'no-cache',
              },
            )
            .timeout(const Duration(seconds: 5));
        if (res.statusCode == 200) {
          final ip = parseIp(res.body);
          if (ip != null) return ip;
        }
      } catch (_) {
        continue;
      }
    }
    try {
      final res = await http
          .get(Uri.parse('https://www.cloudflare.com/cdn-cgi/trace'))
          .timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        final ip = parseIp(res.body);
        if (ip != null) return ip;
      }
    } catch (_) {}
    return null;
  }

  /// قطع: IP واقعی گوشی | وصل: بدون عدد گمراه‌کننده (اپ از تونل خارج است)
  Future<void> _fetchCurrentIp({bool force = false}) async {
    if (_ipFetchInFlight && !force) return;
    final now = DateTime.now();
    if (!force &&
        _lastIpFetchAt != null &&
        now.difference(_lastIpFetchAt!).inSeconds < 2) {
      return;
    }
    _ipFetchInFlight = true;
    if (force && mounted) {
      setState(() => currentIpAddress = '...');
    }
    try {
      if (_isVpnConnected) {
        // روی اندروید خودِ اپ معمولاً از VPN رد نمی‌شود؛
        // عدد اشتباه (IP ایران) نشان نمی‌دهیم.
        if (mounted) {
          setState(() => currentIpAddress = 'محافظت‌شده');
          _lastIpFetchAt = DateTime.now();
        }
        // تلاش بی‌صدا برای IP خروجی از پروکسی محلی (اختیاری)
        final tip = await _httpGetIp(viaProxy: true);
        if (mounted && tip != null && tip.isNotEmpty && _isVpnConnected) {
          setState(() => currentIpAddress = tip);
          _lastIpFetchAt = DateTime.now();
        }
      } else {
        await Future.delayed(const Duration(milliseconds: 400));
        final ip = await _httpGetIp(viaProxy: false);
        if (mounted) {
          setState(() {
            currentIpAddress = (ip != null && ip.isNotEmpty) ? ip : '---';
          });
          _lastIpFetchAt = DateTime.now();
        }
      }
    } catch (_) {
      if (mounted && (currentIpAddress == '...' || currentIpAddress == '---')) {
        setState(() => currentIpAddress = _isVpnConnected ? 'محافظت‌شده' : '---');
      }
    } finally {
      _ipFetchInFlight = false;
    }
  }

  @override
  void dispose() {
    _stopNativeStopPoll();
    _stopHealthWatch();
    _pulseController.dispose();
    _rotateController.dispose();
    _userController.dispose();
    _passController.dispose();
        WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  String _formatBytes(dynamic bytesInput) {
    int bytes = 0;
    if (bytesInput is int) {
      bytes = bytesInput;
    } else if (bytesInput is String) {
      bytes = int.tryParse(bytesInput) ?? 0;
    }
    if (bytes <= 0) return '0 KB';
    const suffixes = ['B', 'KB', 'MB', 'GB', 'TB'];
    int i = (math.log(bytes) / math.log(1024)).floor();
    if (i >= suffixes.length) i = suffixes.length - 1;
    if (i == 0) return '$bytes B';
    double size = bytes / math.pow(1024, i);
    return '${size.toStringAsFixed(size < 10 ? 1 : 0)} ${suffixes[i]}';
  }

  String _getDisplayRemaining() {
    if (userData == null) return '—';
    if (!_hasActiveSubscription()) return '—';
    final total = userData!['total_gb'];
    final remaining = userData!['remaining_gb'];
    final totalNum = total is num ? total.toDouble() : double.tryParse('$total');
    // حجم نامحدود پنل
    if (totalNum != null && totalNum <= 0) {
      return '∞';
    }
    if (total == null || total == 0 || total == 0.0 || total == '0') {
      return '∞';
    }
    final r = remaining is num ? remaining.toDouble() : double.tryParse('$remaining');
    if (r == null) return '—';
    final s = r == r.roundToDouble() ? r.toInt().toString() : r.toStringAsFixed(2);
    return '$s GB';
  }


  bool _shouldShowSosHelp([Map? data]) {
    // دکمه اضطراری حذف شد — خرید/تمدید داخل اپ جایگزین است
    return false;
  }

  Future<void> _confirmAndRequestSos() async {
    if (!mounted) return;
    final d = userData;
    if (d == null || !_shouldShowSosHelp(d)) {
      _showToast('کمک اضطراری فقط وقتی اشتراک کاملاً تمام شده فعال است');
      return;
    }
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            backgroundColor: const Color(0xFF131B2E),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Row(
              children: [
                Icon(Icons.health_and_safety_outlined, color: Color(0xFF00E5FF)),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'کمک اضطراری',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
              ],
            ),
            content: const Text(
              'اشتراک‌ت تمام شده.\n\n'
              'با این دکمه فقط یک‌بار در ماه می‌تونی کمک بگیری:\n'
              '• اگر حجم تمام شده: حدود ۱۰۰ مگابایت\n'
              '• اگر زمان تمام شده: ۱ روز اعتبار\n\n'
              'هدف فقط اینه که بتونی بری ربات و تمدید یا خرید کنی — تکرار نمی‌شه.',
              style: TextStyle(color: Colors.white70, height: 1.45, fontSize: 13.5),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('انصراف', style: TextStyle(color: Colors.grey)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00E5FF),
                  foregroundColor: Colors.black,
                ),
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('درخواست کمک'),
              ),
            ],
          ),
        );
      },
    );
    if (go == true) {
      await _requestSosEmergency();
    }
  }

  Future<void> _requestSosEmergency() async {
    final u = savedUser;
    final pw = savedPass;
    if (u == null || pw == null || u.isEmpty || pw.isEmpty) {
      _showToast('ابتدا وارد حساب شو');
      return;
    }
    if (mounted) {
      setState(() => isLoading = true);
    }
    try {
      final uri = Uri.parse(
        '$sosApiUrl?username=${Uri.encodeComponent(u)}&password=${Uri.encodeComponent(pw)}',
      );
      final res = await http.post(uri).timeout(const Duration(seconds: 20));
      Map<String, dynamic> data = {};
      try {
        data = Map<String, dynamic>.from(json.decode(res.body) as Map);
      } catch (_) {}
      if (res.statusCode >= 200 && res.statusCode < 300 && data['ok'] == true) {
        final msg = '${data['msg'] ?? 'کمک اضطراری اعمال شد'}';
        if (mounted) {
          await showDialog<void>(
            context: context,
            builder: (ctx) {
              return Directionality(
                textDirection: TextDirection.rtl,
                child: AlertDialog(
                  backgroundColor: const Color(0xFF131B2E),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  title: const Text('انجام شد', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  content: Text(msg, style: const TextStyle(color: Colors.white70, height: 1.45)),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text('باشه', style: TextStyle(color: Colors.grey)),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF00FFA3),
                        foregroundColor: Colors.black,
                      ),
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        _openTelegram(telegramBotUrl);
                      },
                      child: const Text('باز کردن ربات'),
                    ),
                  ],
                ),
              );
            },
          );
        }
        await _fetchUserData(u, pw, isManualRefresh: true, doPingOnLoad: false);
      } else {
        final m = '${data['msg'] ?? 'درخواست کمک اضطراری ناموفق بود'}';
        _showToast(m, isError: true);
      }
    } catch (e) {
      _showToast('خطا در ارتباط با سرور کمک اضطراری', isError: true);
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  /// دکمه «تمدید در ربات» فقط وقتی حجم/زمان رو به اتمام است
  /// حجم ≤۲۰٪ مانده یا صفر | زمان ≤۳ روز / ساعت / دقیقه / منقضی
  bool _shouldShowRenewInBot() {
    if (userData == null) return false;
    // اشتراک تست تمدید ندارد و نباید دکمه/اخطار تمدید بیاید
    if (_isTestUsername(userData) || userData!['is_test_service'] == true) {
      return false;
    }

    final totalRaw = userData!['total_gb'];
    final remRaw = userData!['remaining_gb'];
    final total = totalRaw is num ? totalRaw.toDouble() : double.tryParse('$totalRaw');
    final rem = remRaw is num ? remRaw.toDouble() : double.tryParse('$remRaw');
    if (total != null && total > 0) {
      final left = rem ?? 0.0;
      if (left <= 0) return true;
      final sw = userData!['should_warn_volume'];
      if (sw == true || sw == 1 || sw == '1') return true;
      if (sw == false || sw == 0 || sw == '0') {
        // API: هنوز حجم کافی است
      } else if (total > 15.0) {
        if (left <= 5.0) return true;
      } else if ((left / total) <= 0.20) {
        return true;
      }
    }

    final expire = userData!['expire_days'];
    if (expire == null) return false;
    final expireStr = '$expire'.trim();
    if (expireStr.isEmpty ||
        expireStr == 'null' ||
        expireStr.contains('نامحدود') ||
        expireStr.contains('VIP') ||
        expireStr.contains('Unlimited')) {
      return false;
    }
    if (expireStr.contains('منقضی') || expireStr.contains('پایان')) return true;
    if (expireStr.contains('ساعت') || expireStr.contains('دقیقه')) return true;
    if (expireStr.contains('روز')) {
      final d = int.tryParse(expireStr.replaceAll(RegExp(r'[^0-9]'), ''));
      if (d != null && d <= 3) return true;
      return false;
    }
    final intVal = int.tryParse(expireStr.replaceAll(RegExp(r'[^0-9\-]'), ''));
    if (intVal != null && intVal >= 0 && intVal <= 3) return true;
    return false;
  }




  /// سبد هوشمند: نیاز به خرید/تمدید
  bool _needsShopAttention() {
    if (userData == null) return false;
    if (!_hasActiveSubscription()) return true;
    if (userData?['is_test_service'] == true || _isTestUsername(userData)) return true;
    return _shouldShowRenewInBot();
  }

  /// کارت‌های خرید/تمدید روی داشبورد فقط وقتی لازم است
  bool _showDashboardShopCards() {
    if (_activeConfigSource == 'local_config') return false;
    if (userData == null) return false;
    if (!_hasActiveSubscription()) return true; // کاربر بدون اشتراک / منقضی
    if (userData?['is_test_service'] == true || _isTestUsername(userData)) return true;
    return _shouldShowRenewInBot(); // رو به اتمام
  }

  bool _isTestUsername([Map? data]) {
    final d = data ?? userData;
    if (d == null) return false;
    if (d['is_test_service'] == true || d['is_test'] == true) return true;
    final u = '${d['username'] ?? savedUser ?? ''}'.toLowerCase();
    if (u.startsWith('test_') || u.contains('_test')) return true;
    final pk = '${d['plan_key'] ?? ''}'.toLowerCase();
    if (pk.contains('test') || pk == 'test_free') return true;
    // حجم تست‌مانند (حدود ۱۰۰ مگ)
    final totalRaw = d['total_gb'];
    final total = totalRaw is num ? totalRaw.toDouble() : double.tryParse('$totalRaw');
    if (total != null && total > 0 && total <= 0.15) return true;
    return false;
  }

  /// انقضای کامل: حجم صفر (وقتی سقف حجم دارد) یا زمان منقضی
  bool _isSubscriptionExpired([Map? data]) {
    final d = data ?? userData;
    if (d == null) return false;

    final totalRaw = d['total_gb'];
    final remRaw = d['remaining_gb'];
    final total = totalRaw is num ? totalRaw.toDouble() : double.tryParse('$totalRaw');
    final rem = remRaw is num ? remRaw.toDouble() : double.tryParse('$remRaw');
    if (total != null && total > 0) {
      final left = rem ?? 0.0;
      if (left <= 0.001) return true;
    }

    final status = '${d['status'] ?? d['panel_status'] ?? ''}'.toLowerCase();
    if (status.contains('expired') || status.contains('disabled') || status == 'limited') {
      // limited اغلب یعنی اتمام حجم
      if (status == 'limited' || status.contains('expired')) return true;
    }

    final expire = d['expire_days'];
    if (expire == null) return false;
    final expireStr = '$expire'.trim();
    if (expireStr.isEmpty ||
        expireStr == 'null' ||
        expireStr.contains('نامحدود') ||
        expireStr.contains('VIP') ||
        expireStr.contains('Unlimited')) {
      return false;
    }
    if (expireStr.contains('منقضی') || expireStr.contains('پایان')) return true;
    if (expireStr.contains('روز')) {
      final dNum = int.tryParse(expireStr.replaceAll(RegExp(r'[^0-9\-]'), ''));
      if (dNum != null && dNum <= 0) return true;
    }
    final intVal = int.tryParse(expireStr.replaceAll(RegExp(r'[^0-9\-]'), ''));
    if (intVal != null && intVal < 0) return true;
    if (intVal != null && intVal == 0 && !expireStr.contains('ساعت') && !expireStr.contains('دقیقه')) {
      return true;
    }
    return false;
  }

  /// نزدیک اتمام (هنوز منقضی کامل نیست)
  bool _isSubscriptionNearEnd([Map? data]) {
    final d = data ?? userData;
    if (d == null) return false;
    if (_isSubscriptionExpired(d)) return false;

    final totalRaw = d['total_gb'];
    final remRaw = d['remaining_gb'];
    final planRaw = d['plan_volume_gb'];
    final total = totalRaw is num ? totalRaw.toDouble() : double.tryParse('$totalRaw');
    final rem = remRaw is num ? remRaw.toDouble() : double.tryParse('$remRaw');
    final planVol = planRaw is num ? planRaw.toDouble() : double.tryParse('$planRaw');
    final left = rem ?? 0.0;
    if (left > 0) {
      // هیبرید: سقف بزرگ → آستانه مطلق گیگ | سقف کوچک یا بستهٔ آخر → درصد
      // should_warn_volume از API اگر آمده اولویت دارد
      final sw = d['should_warn_volume'];
      if (sw == true || sw == 1 || sw == '1') return true;
      if (sw == false || sw == 0 || sw == '0') {
        // API صراحتاً گفته اخطار نده (مگر زمان)
      } else if (total != null && total > 15.0) {
        if (left <= 5.0) return true;
      } else {
        double? basis = planVol;
        if (basis == null || basis <= 0) basis = total;
        if (basis != null && basis > 0 && (left / basis) <= 0.20) {
          return true;
        }
      }
    }

    final expire = d['expire_days'];
    if (expire == null) return false;
    final expireStr = '$expire'.trim();
    if (expireStr.isEmpty ||
        expireStr == 'null' ||
        expireStr.contains('نامحدود') ||
        expireStr.contains('VIP') ||
        expireStr.contains('Unlimited')) {
      return false;
    }
    if (expireStr.contains('ساعت') || expireStr.contains('دقیقه')) return true;
    if (expireStr.contains('روز')) {
      final dNum = int.tryParse(expireStr.replaceAll(RegExp(r'[^0-9]'), ''));
      if (dNum != null && dNum > 0 && dNum <= 3) return true;
    }
    final intVal = int.tryParse(expireStr.replaceAll(RegExp(r'[^0-9\-]'), ''));
    if (intVal != null && intVal > 0 && intVal <= 3) return true;
    return false;
  }

  Future<void> _maybeShowSubscriptionAlert(Map data, {bool fromManualRefresh = false}) async {
    if (!mounted) return;
    final expired = _isSubscriptionExpired(data);
    final isTest = _isTestUsername(data) || data['is_test_service'] == true;
    // تست: فقط پیام اتمام؛ اخطار «رو به اتمام» نشان داده نشود
    final near = !expired && !isTest && _isSubscriptionNearEnd(data);
    if (!expired && !near) return;

    final prefs = await SharedPreferences.getInstance();
    final uname = '${data['username'] ?? savedUser ?? ''}';
    final today = DateTime.now().toIso8601String().substring(0, 10);

    if (expired) {
      if (_subAlertShownThisSession && !fromManualRefresh) return;
      final last = prefs.getString('sub_alert_expired_$uname') ?? '';
      // حداکثر یک‌بار در روز مگر رفرش دستی
      if (last == today && !fromManualRefresh) return;
      await prefs.setString('sub_alert_expired_$uname', today);
      _subAlertShownThisSession = true;
      await _showSubscriptionDialog(expired: true, data: data);
      return;
    }

    // هشدار نزدیک اتمام — حداکثر یک‌بار در روز
    final lastW = prefs.getString('sub_alert_warn_$uname') ?? '';
    if (lastW == today && !fromManualRefresh) return;
    await prefs.setString('sub_alert_warn_$uname', today);
    await _showSubscriptionDialog(expired: false, data: data);
  }

  Future<void> _showSubscriptionDialog({required bool expired, required Map data}) async {
    if (!mounted) return;
    final isTest = _isTestUsername(data);
    final rem = _getDisplayRemaining();
    final exp = _getDisplayExpire();

    final title = expired
        ? (isTest ? 'اشتراک تست تمام شد' : 'اشتراک به پایان رسید')
        : 'اخطار: اشتراک رو به اتمام';

    String body;
    if (expired) {
      if (isTest) {
        body =
            'دورهٔ تست تموم شده.\n\nاگر از سرعت و کیفیت راضی بودی، با خرید اشتراک جدید بدون وقفه ادامه بده.';
      } else {
        body =
            'حجم یا اعتبار زمانی این اکانت تمام شده و اتصال پایدار نخواهد بود.\n\n'
            'باقیمانده: $rem\nاعتبار: $exp\n\n'
            'می‌تونی از داخل همین اپ یا از ربات تلگرام تمدید کنی یا بستهٔ جدید بخری.\n\n'
            'از داخل اپ یا ربات تلگرام می‌تونی تمدید یا خرید کنی.';
      }
    } else {
      // فقط پیام اطلاع‌رسانی — بدون دکمه تمدید (کاربر از دکمه‌های پایین صفحه تمدید می‌کند)
      body =
          'اشتراک‌ت به‌زودی تموم می‌شه.\n\n'
          'باقیمانده: $rem\nاعتبار: $exp\n\n'
          'هر وقت خواستی از داخل اپ یا از ربات تلگرام تمدید کن.';
    }

    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) {
        // نزدیک اتمام: فقط بستن — بدون دکمه اقدام
        final List<Widget> actions = [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              expired ? 'بعداً' : 'متوجه شدم',
              style: const TextStyle(color: Colors.grey),
            ),
          ),
        ];
        if (expired) {
          final primaryLabel = isTest ? 'خرید اشتراک' : 'تمدید / خرید';
          actions.add(
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF5252),
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                Navigator.of(ctx).pop();
                if (isTest) {
                  _openPurchasePlans();
                } else {
                  _openRenewPlans();
                }
              },
              child: Text(primaryLabel),
            ),
          );
        }
        return Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            backgroundColor: const Color(0xFF131B2E),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Row(
              children: [
                Icon(
                  expired ? Icons.warning_amber_rounded : Icons.info_outline_rounded,
                  color: expired ? const Color(0xFFFF5252) : Colors.amberAccent,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
              ],
            ),
            content: Text(
              body,
              style: const TextStyle(color: Colors.white70, height: 1.45, fontSize: 13.5),
            ),
            actionsAlignment: MainAxisAlignment.spaceBetween,
            actions: actions,
          ),
        );
      },
    );
  }


  String _getDisplayTotal() {
    if (userData == null) return '∞';
    double? pick(dynamic raw) {
      if (raw == null) return null;
      final v = raw is num ? raw.toDouble() : double.tryParse('$raw');
      if (v == null || v <= 0) return null;
      return v;
    }
    // حجم پنل صفر یا منفی = نامحدود
    final panelTotal = userData!['total_gb'];
    final panelNum = panelTotal is num ? panelTotal.toDouble() : double.tryParse('$panelTotal');
    if (panelNum != null && panelNum <= 0) return '∞';

    // فقط وقتی سرور cycle_known=true و display/cycle داده — هیچ حدس کلاینتی
    final cycleKnown = userData!['cycle_known'] == true ||
        userData!['cycle_known'] == 1 ||
        userData!['cycle_known'] == '1';
    if (!cycleKnown) {
      // بدون چرخه: اگر total پنل مثبت بود همان را نشان بده
      if (panelNum != null && panelNum > 0) {
        final c = panelNum == panelNum.roundToDouble()
            ? panelNum.toInt().toString()
            : panelNum.toStringAsFixed(2);
        return '$c GB';
      }
      return '—';
    }
    final shown = pick(userData!['display_total_gb']) ??
        pick(userData!['volume_cycle_gb']);
    if (shown == null) {
      return '—';
    }
    final c = shown == shown.roundToDouble()
        ? shown.toInt().toString()
        : shown.toStringAsFixed(2);
    return '$c GB';
  }

  String _getDisplayExpire() {
    if (userData == null) return '—';
    if (!_hasActiveSubscription()) {
      return '${userData!['expire_days'] ?? 'بدون اشتراک'}';
    }
    final total = userData!['total_gb'];
    final expire = userData!['expire_days'];
    final expireStr = '$expire'.trim();

    if (expire == null ||
        expireStr == 'null' ||
        expireStr.isEmpty ||
        expireStr.contains('نامحدود') ||
        expireStr.contains('VIP') ||
        expireStr.contains('Unlimited') ||
        ((total == 0 || total == null) && (expireStr == '0' || expireStr == '0 روز' || expireStr == 'منقضی شده'))) {
      return '∞';
    }

    // متن API را خراب نکن: «۲۴ ساعت مانده» نباید بشود «۲۴ روز»
    if (expireStr.contains('ساعت')) {
      final h = int.tryParse(expireStr.replaceAll(RegExp(r'[^0-9]'), ''));
      if (h != null && h > 0) return '$h ساعت';
      return expireStr;
    }
    if (expireStr.contains('دقیقه')) {
      final m = int.tryParse(expireStr.replaceAll(RegExp(r'[^0-9]'), ''));
      if (m != null && m > 0) return '$m دقیقه';
      return expireStr;
    }
    if (expireStr.contains('منقضی') || expireStr.contains('پایان')) {
      return expireStr.contains('حجم') ? 'پایان حجم' : 'منقضی شده';
    }
    if (expireStr.contains('روز')) {
      final d = int.tryParse(expireStr.replaceAll(RegExp(r'[^0-9]'), ''));
      if (d != null) {
        if (d <= 0 && (total == 0 || total == null)) return '∞';
        if (d <= 0) return 'منقضی شده';
        return '$d روز';
      }
      return expireStr;
    }

    // عدد خالص از API
    final intVal = int.tryParse(expireStr.replaceAll(RegExp(r'[^0-9\-]'), ''));
    if (intVal != null) {
      if (intVal <= 0 && (total == 0 || total == null)) return '∞';
      if (intVal <= 0) return 'منقضی شده';
      return '$intVal روز';
    }

    return expireStr;
  }

  void _showToast(String msg, {bool isError = true}) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(
        textDirection: TextDirection.rtl,
        children: [
          Icon(
            isError ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded,
            color: isError ? const Color(0xFFFF5252) : const Color(0xFF00FFA3),
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              msg,
              textDirection: TextDirection.rtl,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
      behavior: SnackBarBehavior.floating,
      backgroundColor: const Color(0xFF1E293B),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isError ? const Color(0xFFFF5252).withOpacity(0.6) : const Color(0xFF00E5FF).withOpacity(0.6),
          width: 1.3,
        ),
      ),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      duration: const Duration(seconds: 3),
    ));
  }


  static const String _kProfilesKey = 'app_profiles_json';

  Future<void> _persistProfiles() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kProfilesKey, json.encode(profiles));
  }

  Future<void> _loadProfilesFromPrefs(SharedPreferences prefs) async {
    final raw = prefs.getString(_kProfilesKey);
    final List<Map<String, String>> loaded = [];
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = json.decode(raw);
        if (decoded is List) {
          for (final e in decoded) {
            if (e is Map) {
              final u = '${e['username'] ?? ''}'.trim();
              final pw = '${e['password'] ?? ''}';
              if (u.isEmpty) continue;
              loaded.add({
                'username': u,
                'password': pw,
                'label': '${e['label'] ?? u}'.trim().isEmpty ? u : '${e['label'] ?? u}'.trim(),
              });
            }
          }
        }
      } catch (_) {}
    }
    // مهاجرت از ذخیرهٔ تک‌اشتراکی قبلی
    final legacyUser = prefs.getString('saved_username');
    final legacyPass = prefs.getString('saved_password') ?? '';
    if (legacyUser != null &&
        legacyUser.trim().isNotEmpty &&
        legacyPass.isNotEmpty &&
        !loaded.any((e) => e['username'] == legacyUser.trim())) {
      loaded.add({
        'username': legacyUser.trim(),
        'password': legacyPass,
        'label': legacyUser.trim(),
      });
    }
    profiles = loaded;
    if (loaded.isNotEmpty) {
      await prefs.setString(_kProfilesKey, json.encode(loaded));
    }
  }

  Future<void> _upsertProfile(String username, String password, {String? label}) async {
    final u = username.trim();
    if (u.isEmpty) return;
    final lbl = (label ?? u).trim().isEmpty ? u : (label ?? u).trim();
    final idx = profiles.indexWhere((e) => e['username'] == u);
    final entry = {'username': u, 'password': password, 'label': lbl};
    if (idx >= 0) {
      // برچسب قبلی را نگه دار اگر کاربر عوض نکرده
      final prevLabel = profiles[idx]['label'];
      if (label == null && prevLabel != null && prevLabel.isNotEmpty) {
        entry['label'] = prevLabel!;
      }
      profiles[idx] = entry;
    } else {
      profiles.add(entry);
    }
    await _persistProfiles();
  }

  Future<void> _deleteProfile(String username) async {
    final u = username.trim();
    profiles.removeWhere((e) => e['username'] == u);
    await _persistProfiles();
    final prefs = await SharedPreferences.getInstance();
    if (savedUser == u) {
      // اگر پروفایل فعال حذف شد
      await _clearActiveSession(prefs, stopVpn: true);
      if (profiles.isNotEmpty) {
        final next = profiles.first;
        await _activateProfile(next['username']!, next['password']!, fetch: true);
      }
    }
  }

  Future<void> _clearActiveSession(SharedPreferences prefs, {bool stopVpn = false}) async {
    _mainTabIndex = 0;
    await prefs.remove('saved_username');
    await prefs.remove('saved_password');
    await prefs.setBool('guest_local_session', false);
    await prefs.remove('last_server_id');
    await prefs.remove('last_server_config');
    await prefs.remove('last_server_name');
    await prefs.remove('last_server_host');
    await prefs.remove('last_server_port');
    await prefs.remove('cached_user_json');
    await prefs.remove('cached_servers_json');
    await prefs.remove('cached_for_username');
    if (stopVpn) {
      try {
        if (_isVpnConnected || _statusMeansConnected(v2rayStatus.state)) {
          _weInitiatedStop = true;
          await flutterV2ray.stopV2Ray();
        }
      } catch (_) {}
    }
    if (mounted) {
      setState(() {
        savedUser = null;
        savedPass = null;
        _guestLocalSession = false;
        _activeConfigSource = 'jet_account';
        _activeLocalConfigId = null;
        userData = null;
        serverList.clear();
        selectedServerIndex = 0;
        activePing = -1;
        _connectionVerified = false;
        _uiForceDisconnected = true;
        isConnecting = false;
        _userWantsConnected = false;
        _isRecovering = false;
        _authGate = 'choose';
      });
    } else {
      _guestLocalSession = false;
      _activeConfigSource = 'jet_account';
      _activeLocalConfigId = null;
    }
  }

  Future<void> _activateProfile(String username, String password, {bool fetch = true}) async {
    // قطع اتصال قبلی قبل از سوئیچ
    _verifyGen++;
    _recoveryGen++;
    _userWantsConnected = false;
    _weInitiatedStop = true;
    _stopHealthWatch();
    try {
      await flutterV2ray.stopV2Ray();
    } catch (_) {}
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('saved_username', username);
    await prefs.setString('saved_password', password);
    await prefs.setBool('guest_local_session', false);
    // کش سرور پروفایل قبلی را پاک کن تا قاطی نشود
    await prefs.remove('cached_user_json');
    await prefs.remove('cached_servers_json');
    await prefs.remove('cached_for_username');
    await prefs.remove('last_server_id');
    if (mounted) {
      setState(() {
        savedUser = username;
        savedPass = password;
        _guestLocalSession = false;
        userData = null;
        serverList.clear();
        selectedServerIndex = 0;
        activePing = -1;
        _connectionVerified = false;
        _uiForceDisconnected = true;
        isConnecting = false;
        _userController.text = username;
        _passController.text = password;
      });
    }
    await _upsertProfile(username, password);
    if (fetch) {
      await _fetchUserData(username, password, doPingOnLoad: false);
    }
  }

  Future<void> _loadSavedPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    await _loadProfilesFromPrefs(prefs);
    await _loadLocalConfigsFromPrefs(prefs);
    // نشست مهمان عمداً پایدار نیست تا بعد از بستن اپ دوباره صفحه ورود بیاید
    await prefs.setBool('guest_local_session', false);
    _guestLocalSession = false;
    final user = prefs.getString('saved_username');
    final pass = prefs.getString('saved_password') ?? '';
    String savedTunnel = prefs.getString('pref_tunnel_mode') ?? '';
    if (savedTunnel.isEmpty) {
      final oldBool = prefs.getBool('only_filtered_apps');
      savedTunnel = (oldBool == false) ? 'full' : 'bypass_local';
    }
    if (savedTunnel != 'full' && savedTunnel != 'bypass_local' && savedTunnel != 'selected') {
      savedTunnel = 'bypass_local';
    }
    final savedSelectedRaw = prefs.getString('pref_selected_vpn_packages');
    List<String> savedSelected = [
      'org.telegram.messenger',
      'com.instagram.android',
      'com.google.android.youtube',
      'com.android.chrome',
      'com.twitter.android',
      'com.whatsapp',
    ];
    if (savedSelectedRaw != null && savedSelectedRaw.isNotEmpty) {
      try {
        final dec = json.decode(savedSelectedRaw);
        if (dec is List) {
          savedSelected = dec.map((e) => '$e').where((e) => e.isNotEmpty).toList();
        }
      } catch (_) {}
    }
    final prefTheme = prefs.getString('pref_ui_theme') ?? 'jet';
    final prefAutoRefresh = prefs.getBool('pref_auto_refresh_on_start') ?? true;
    final prefAutoPing = prefs.getBool('pref_auto_ping_on_start') ?? false;
    final prefKeepServer = prefs.getBool('pref_prefer_last_server') ?? true;
    final prefSmart = prefs.getBool('pref_connection_mode_smart') ?? true;
    final prefModeChosen = prefs.getBool('pref_connection_mode_chosen') ?? false;
    final prefStability = prefs.getBool('pref_prefer_stability') ?? true;

    Map<String, dynamic>? cachedUser;
    List<ServerModel> cachedServers = [];
    final cachedUserRaw = prefs.getString('cached_user_json');
    final cachedServersRaw = prefs.getString('cached_servers_json');
    final cachedForUser = prefs.getString('cached_for_username');
    if (user != null &&
        cachedForUser == user &&
        cachedUserRaw != null &&
        cachedUserRaw.isNotEmpty) {
      try {
        final decoded = json.decode(cachedUserRaw);
        if (decoded is Map<String, dynamic> && decoded['ok'] == true) {
          cachedUser = decoded;
        }
      } catch (_) {}
    }
    if (user != null &&
        cachedForUser == user &&
        cachedServersRaw != null &&
        cachedServersRaw.isNotEmpty) {
      try {
        final list = json.decode(cachedServersRaw);
        if (list is List) {
          cachedServers = list
              .whereType<Map>()
              .map((e) => ServerModel.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        }
      } catch (_) {}
    }

    if (mounted) {
      setState(() {
        tunnelMode = savedTunnel;
        // ignore: discarded_futures
        _loadCachedTunnelBypass().then((_) => _refreshTunnelBypassIfNeeded());
        selectedVpnPackages = savedSelected;
        uiThemeId = (prefTheme == 'classic') ? 'classic' : 'jet';
      autoRefreshOnStart = prefAutoRefresh;
        autoPingOnStart = prefAutoPing;
        preferLastServer = prefKeepServer;
        connectionModeSmart = prefSmart;
        connectionModeChosen = prefModeChosen;
        preferStability = prefStability;
        if (user != null && user.isNotEmpty && pass.isNotEmpty) {
          savedUser = user;
          savedPass = pass;
          _userController.text = user;
          _passController.text = pass;
          _guestLocalSession = false;
        }
        if (cachedUser != null && (user != null && user.isNotEmpty)) {
          userData = cachedUser;
          if (cachedServers.isNotEmpty) {
            serverList = cachedServers;
            selectedServerIndex = _indexOfSavedServerFromPrefs(cachedServers, prefs);
          }
        }
      });
    }

    if (_activeConfigSource == 'local_config') {
      await _restoreLocalConfigAfterLoad(prefs);
    }

    if (user != null && user.isNotEmpty && pass.isNotEmpty &&
        _activeConfigSource != 'local_config') {
      final hasCache = cachedUser != null && cachedServers.isNotEmpty;
      // بروزرسانی خودکار فقط اگر تنظیم روشن باشد یا کش نداشته باشیم
      if (prefAutoRefresh || !hasCache) {
        _fetchUserData(
          user,
          pass,
          silentBackground: hasCache,
          doPingOnLoad: prefAutoPing,
        );
      } else if (prefAutoPing && hasCache && cachedServers.isNotEmpty) {
        // فقط پینگ بدون فراخوانی API
        _pingAllServers(allowFallbackSwitch: false);
      }
    }
  }

  Future<void> _restoreLocalConfigAfterLoad(SharedPreferences prefs) async {
    final id = _activeLocalConfigId;
    Map<String, dynamic>? active;
    if (id != null && id.isNotEmpty) {
      for (final item in _localConfigs) {
        if ('${item['id']}' == id) {
          active = item;
          break;
        }
      }
    }
    if (active == null) {
      await prefs.setBool(_kWantConnectedPref, false);
      _userWantsConnected = false;
      if (mounted) {
        setState(() {
          serverList = [];
          selectedServerIndex = 0;
          activePing = -1;
          isConnecting = false;
          _connectionVerified = false;
        });
        _showToast('پروفایل محلی قبلی پیدا نشد؛ از تب کانفیگ من دوباره آن را اعمال کنید', isError: true);
      }
      return;
    }
    try {
      final servers = await _resolveLocalConfigServers(active);
      if (servers.isEmpty) throw Exception('پروفایل سروری ندارد');
      if (!mounted) return;
      setState(() {
        serverList = servers;
        selectedServerIndex = 0;
        activePing = -1;
        _connectionVerified = false;
        if (_guestLocalSession || userData == null) {
          userData = {
            'ok': true,
            'has_subscription': false,
            'username': '${active!['name'] ?? 'local'}',
            'status': 'local_profile',
            'is_local_profile': true,
            'can_claim_test': false,
            'can_renew': false,
            'total_gb': 0,
            'remaining_gb': 0,
            'expire_days': 0,
            'servers_count': servers.length,
          };
        }
      });
      _connLog('restored local profile id=$id servers=${servers.length}');
    } catch (e) {
      await prefs.setBool(_kWantConnectedPref, false);
      _userWantsConnected = false;
      if (mounted) {
        setState(() {
          serverList = [];
          selectedServerIndex = 0;
          activePing = -1;
          isConnecting = false;
          _connectionVerified = false;
        });
        _showToast('بازیابی کانفیگ شخصی ناموفق بود؛ پروفایل را دوباره اعمال کنید', isError: true);
      }
      debugPrint('restoreLocalConfigAfterLoad: $e');
    }
  }

  Future<void> _saveUiTheme(String id) async {
    final v = (id == 'jet') ? 'jet' : 'classic';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('pref_ui_theme', v);
    if (mounted) setState(() => uiThemeId = v);
  }

  Future<void> _savePrefBool(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  /// شناسه پایدار سرور
  /// مهم: UUID برای همه سرورهای یک اکانت یکی است؛ نباید مبنا باشد.
  /// مبنا: host:port (و در صورت نیاز تکهٔ یکتای کانفیگ)
  String _stableServerId(ServerModel s) {
    final host = s.host.trim().toLowerCase();
    if (host.isNotEmpty) {
      return '$host:${s.port}';
    }
    final c = s.config.trim();
    // host را از لینک دربیاور
    final hostInLink = RegExp(
      r'(?:vless|trojan|ss)://[^@]+@([^:/?#]+)',
      caseSensitive: false,
    ).firstMatch(c);
    if (hostInLink != null && (hostInLink.group(1)?.isNotEmpty ?? false)) {
      final h = hostInLink.group(1)!.toLowerCase();
      final portM = RegExp(r'@[^:/?#]+:(\d+)').firstMatch(c);
      final pt = portM != null ? portM.group(1) : '${s.port}';
      return '$h:$pt';
    }
    return s.name.trim().toLowerCase();
  }

  Future<void> _saveSelectedServer(ServerModel s, {int? index}) async {
    final prefs = await SharedPreferences.getInstance();
    final id = _stableServerId(s);
    await prefs.setString('last_server_id', id);
    await prefs.setString('last_server_config', s.config);
    await prefs.setString('last_server_name', s.name);
    await prefs.setString('last_server_host', s.host);
    await prefs.setInt('last_server_port', s.port);
    final i = index ?? serverList.indexOf(s);
    if (i >= 0) await prefs.setInt('last_server_index', i);
  }

  int _indexOfSavedServerFromPrefs(List<ServerModel> list, SharedPreferences prefs) {
    if (list.isEmpty) return 0;
    final id = prefs.getString('last_server_id') ?? '';
    final cfg = prefs.getString('last_server_config') ?? '';
    final name = prefs.getString('last_server_name') ?? '';
    final host = prefs.getString('last_server_host') ?? '';
    final port = prefs.getInt('last_server_port') ?? 0;

    if (id.isNotEmpty) {
      final byId = list.indexWhere((s) => _stableServerId(s) == id);
      if (byId >= 0) return byId;
    }
    if (cfg.isNotEmpty) {
      final byCfg = list.indexWhere((s) => s.config == cfg);
      if (byCfg >= 0) return byCfg;
    }
    if (host.isNotEmpty) {
      final byHostPort = list.indexWhere((s) => s.host == host && (port == 0 || s.port == port));
      if (byHostPort >= 0) return byHostPort;
      final byHost = list.indexWhere((s) => s.host == host);
      if (byHost >= 0) return byHost;
      final byCfgHost = list.indexWhere((s) => s.config.contains(host));
      if (byCfgHost >= 0) return byCfgHost;
    }
    if (name.isNotEmpty) {
      final byName = list.indexWhere((s) => s.name == name);
      if (byName >= 0) return byName;
    }
    // پیدا نشد: ایندکس قبلی را فقط اگر در محدوده باشد نگه دار
    final prev = selectedServerIndex;
    if (prev >= 0 && prev < list.length) return prev;
    return 0;
  }

  Future<void> _saveTunnelMode(String mode) async {
    if (mode != 'full' && mode != 'bypass_local' && mode != 'selected') {
      mode = 'bypass_local';
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('pref_tunnel_mode', mode);
    await prefs.setBool('only_filtered_apps', mode != 'full');
    if (mounted) {
      setState(() {
        tunnelMode = mode;
      });
    }
    if (mode == 'selected' && selectedVpnPackages.isEmpty && mounted) {
      _showToast('برای انتخاب اپ‌ها دکمه را لمس طولانی کنید', isError: false);
    }
    if (_isVpnConnected) {
      _showToast('در حال اعمال حالت تونل...', isError: false);
      await _toggleConnect();
      await Future.delayed(const Duration(milliseconds: 300));
      await _toggleConnect();
    }
  }

  Future<void> _saveSelectedVpnPackages(List<String> pkgs) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('pref_selected_vpn_packages', json.encode(pkgs));
    if (mounted) {
      setState(() {
        selectedVpnPackages = List<String>.from(pkgs);
      });
    }
    if (_isVpnConnected && tunnelMode == 'selected') {
      _showToast('در حال اعمال لیست اپ‌ها...', isError: false);
      await _toggleConnect();
      await Future.delayed(const Duration(milliseconds: 300));
      await _toggleConnect();
    }
  }

  Future<void> _showSelectedAppsSheet() async {
    if (!mounted) return;

    final knownNames = <String, String>{
      for (final e in selectableVpnApps) e['pkg']!: e['name']!,
      'com.android.chrome': 'کروم (Chrome)',
      'com.chrome.beta': 'کروم بتا',
      'com.chrome.dev': 'کروم Dev',
      'com.google.android.apps.chrome': 'کروم',
      'com.android.webview': 'Android System WebView',
      'com.google.android.webview': 'Android System WebView',
      'org.telegram.messenger': 'تلگرام',
      'org.telegram.messenger.web': 'تلگرام (وب)',
      'org.telegram.messenger.beta': 'تلگرام بتا',
      'org.thunderdog.challegram': 'Telegram X',
      'com.instagram.android': 'اینستاگرام',
      'com.instagram.barcelona': 'Threads',
      'com.google.android.youtube': 'یوتیوب',
      'com.whatsapp': 'واتساپ',
      'com.twitter.android': 'توییتر / X',
      'org.mozilla.firefox': 'فایرفاکس',
      'com.sec.android.app.sbrowser': 'مرورگر سامسونگ',
      'com.opera.browser': 'اوپرا',
      'com.brave.browser': 'Brave',
      'com.microsoft.emmx': 'Edge',
      'com.facebook.katana': 'فیسبوک',
      'com.facebook.orca': 'مسنجر',
      'com.zhiliaoapp.musically': 'تیک‌تاک',
      'com.discord': 'دیسکورد',
    };

    const forceCheckPackages = <String>[
      'com.android.chrome',
      'com.chrome.beta',
      'com.chrome.dev',
      'com.google.android.apps.chrome',
      'com.android.webview',
      'com.google.android.webview',
      'org.telegram.messenger',
      'org.telegram.messenger.web',
      'org.telegram.messenger.beta',
      'org.thunderdog.challegram',
      'org.telegram.plus',
      'nekox.messenger',
      'com.instagram.android',
      'com.instagram.barcelona',
      'com.instagram.lite',
      'com.facebook.katana',
      'com.facebook.orca',
      'com.facebook.lite',
      'com.google.android.youtube',
      'com.google.android.apps.youtube.music',
      'com.whatsapp',
      'com.whatsapp.w4b',
      'com.twitter.android',
      'com.zhiliaoapp.musically',
      'com.ss.android.ugc.trill',
      'com.discord',
      'com.reddit.frontpage',
      'com.spotify.music',
      'com.linkedin.android',
      'com.snapchat.android',
      'com.openai.chatgpt',
      'com.google.android.gm',
      'com.google.android.apps.maps',
      'org.mozilla.firefox',
      'com.sec.android.app.sbrowser',
      'com.opera.browser',
      'com.brave.browser',
      'com.microsoft.emmx',
    ];

    var catalog = <Map<String, String>>[];
    final seen = <String>{};

    void addPkg(String pkg, String name) {
      if (pkg.isEmpty || pkg == 'com.jetconfig.vpn') return;
      if (seen.contains(pkg)) return;
      seen.add(pkg);
      catalog.add({'pkg': pkg, 'name': name});
    }

    // ۱) همه اپ‌های قابل‌اجرا (حتی سیستمی مثل کروم)
    try {
      final apps = await InstalledApps.getInstalledApps(
        excludeSystemApps: false,
        excludeNonLaunchableApps: false,
        withIcon: false,
        detectPlatformType: false,
      );
      for (final a in apps) {
        final pkg = a.packageName;
        // شلوغی سیستم را کم کن؛ ولی کروم/تلگرام و ... را نگه دار
        final isForced = forceCheckPackages.contains(pkg) ||
            knownNames.containsKey(pkg) ||
            pkg.contains('chrome') ||
            pkg.contains('telegram') ||
            pkg.contains('instagram') ||
            pkg.contains('firefox') ||
            pkg.contains('webview');
        final isJunk = pkg.startsWith('com.android.providers.') ||
            pkg.startsWith('com.android.server.') ||
            pkg == 'android' ||
            pkg.startsWith('com.qualcomm.') ||
            pkg.startsWith('com.samsung.android.providers.');
        if (isJunk && !isForced) continue;
        final name = (a.name.trim().isNotEmpty)
            ? a.name.trim()
            : (knownNames[pkg] ?? pkg);
        addPkg(pkg, name);
      }
    } catch (e) {
      debugPrint('sheet getInstalledApps: $e');
    }

    // ۲) پکیج‌های مهم را مستقیم با packageNames بگیر (قابل‌اطمینان‌تر)
    try {
      final forced = await InstalledApps.getInstalledApps(
        packageNames: forceCheckPackages,
        excludeSystemApps: false,
        withIcon: false,
        detectPlatformType: false,
      );
      for (final a in forced) {
        final pkg = a.packageName;
        final name = (a.name.trim().isNotEmpty)
            ? a.name.trim()
            : (knownNames[pkg] ?? pkg);
        addPkg(pkg, name);
      }
    } catch (e) {
      debugPrint('sheet packageNames: $e');
    }

    // ۳) isAppInstalled تک‌تک برای اطمینان از کروم و ...
    for (final pkg in forceCheckPackages) {
      if (seen.contains(pkg)) continue;
      try {
        final ok = await InstalledApps.isAppInstalled(pkg);
        if (ok == true) {
          String name = knownNames[pkg] ?? pkg;
          try {
            final info = await InstalledApps.getAppInfo(pkg, withIcon: false);
            if (info != null && info.name.trim().isNotEmpty) name = info.name.trim();
          } catch (_) {}
          addPkg(pkg, name);
        }
      } catch (_) {}
    }

    if (catalog.isEmpty) {
      for (final e in selectableVpnApps) {
        addPkg(e['pkg']!, e['name']!);
      }
    }

    for (final pkg in selectedVpnPackages) {
      if (!seen.contains(pkg)) {
        addPkg(pkg, knownNames[pkg] ?? pkg);
      }
    }

    void sortCatalog(List<Map<String, String>> list, Set<String> checked) {
      list.sort((a, b) {
        final ac = checked.contains(a['pkg']);
        final bc = checked.contains(b['pkg']);
        if (ac != bc) return ac ? -1 : 1;
        // محبوب‌ها بالاتر در جستجو
        int score(Map<String, String> e) {
          final pkg = e['pkg'] ?? '';
          if (pkg == 'com.android.chrome') return 0;
          if (pkg.contains('telegram')) return 1;
          if (pkg.contains('instagram')) return 2;
          if (pkg.contains('chrome')) return 3;
          return 10;
        }
        final s = score(a).compareTo(score(b));
        if (s != 0) return s;
        return (a['name'] ?? '').compareTo(b['name'] ?? '');
      });
    }

    var draft = List<String>.from(selectedVpnPackages);
    sortCatalog(catalog, draft.toSet());
    _selectedAppsFilter = '';

    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF131B2E),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: StatefulBuilder(
            builder: (ctx, setLocal) {
              final media = MediaQuery.of(ctx);
              final kb = media.viewInsets.bottom;
              final maxListH = (media.size.height - kb) * 0.42;

              List<Map<String, String>> visible() {
                final f = _selectedAppsFilter.trim().toLowerCase();
                final list = catalog.where((e) {
                  if (f.isEmpty) return true;
                  final name = (e['name'] ?? '').toLowerCase();
                  final pkg = (e['pkg'] ?? '').toLowerCase();
                  // جستجوی هوشمند: chr → chrome
                  if (f == 'chr' || f == 'chro' || f == 'chrom') {
                    return name.contains('chrome') ||
                        name.contains('کروم') ||
                        pkg.contains('chrome');
                  }
                  if (f.contains('کروم')) {
                    return name.contains('کروم') ||
                        name.contains('chrome') ||
                        pkg.contains('chrome');
                  }
                  return name.contains(f) || pkg.contains(f);
                }).toList();
                sortCatalog(list, draft.toSet());
                return list;
              }

              return Padding(
                padding: EdgeInsets.only(bottom: kb),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 40,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: Colors.white24,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const Text(
                          'انتخاب من',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'فقط اپ‌های تیک‌خورده از VPN می‌روند.\nبا تیک هر اپ، پیش‌نیازهای مرتبط (اگر نصب باشند) خودکار اضافه می‌شوند.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white38, fontSize: 11.5, height: 1.35),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          style: const TextStyle(color: Colors.white, fontSize: 13),
                          decoration: InputDecoration(
                            hintText: 'جستجو (مثلاً chrome یا کروم)',
                            hintStyle: const TextStyle(color: Colors.white30),
                            prefixIcon: const Icon(Icons.search, color: Colors.white38, size: 20),
                            filled: true,
                            fillColor: const Color(0xFF0D1424),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          ),
                          onChanged: (v) => setLocal(() => _selectedAppsFilter = v),
                        ),
                        const SizedBox(height: 8),
                        ConstrainedBox(
                          constraints: BoxConstraints(maxHeight: maxListH.clamp(120.0, 420.0)),
                          child: Builder(
                            builder: (_) {
                              final items = visible();
                              if (items.isEmpty) {
                                return const Padding(
                                  padding: EdgeInsets.all(24),
                                  child: Text(
                                    'اپی پیدا نشد — اگر کروم نصب است یک‌بار VPN را قطع کنید و دوباره لیست را باز کنید',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: Colors.white54, fontSize: 12),
                                  ),
                                );
                              }
                              return ListView.builder(
                                shrinkWrap: true,
                                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                                itemCount: items.length,
                                itemBuilder: (_, i) {
                                  final item = items[i];
                                  final pkg = item['pkg']!;
                                  final name = item['name']!;
                                  final on = draft.contains(pkg);
                                  return CheckboxListTile(
                                    value: on,
                                    activeColor: const Color(0xFF00E5FF),
                                    title: Text(name, style: const TextStyle(color: Colors.white, fontSize: 13.5)),
                                    subtitle: Text(pkg, style: const TextStyle(color: Colors.white30, fontSize: 10)),
                                    onChanged: (v) {
                                      setLocal(() {
                                        final family = _familyOf(pkg);
                                        final installed = catalog.map((e) => e['pkg']!).toSet();
                                        if (v == true) {
                                          for (final p in family) {
                                            // حتی اگر در کاتالوگ نباشد، برای اتصال ذخیره شود
                                            if (p == pkg || installed.contains(p) || forceCheckPackages.contains(p)) {
                                              if (!draft.contains(p)) draft.insert(0, p);
                                            }
                                          }
                                        } else {
                                          draft.removeWhere((p) => family.contains(p));
                                        }
                                        sortCatalog(catalog, draft.toSet());
                                      });
                                    },
                                  );
                                },
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF00E5FF),
                              foregroundColor: Colors.black,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            onPressed: () async {
                              final installed = catalog.map((e) => e['pkg']!).toSet();
                              final expanded = _expandRelatedPackages(draft).toList();
                              // فقط نصب‌شده‌ها + چیزهایی که کاربر صریح داشته
                              final checked = <String>[];
                              for (final pkg in expanded) {
                                if (installed.contains(pkg) || draft.contains(pkg) || forceCheckPackages.contains(pkg)) {
                                  if (!checked.contains(pkg)) checked.add(pkg);
                                }
                              }
                              Navigator.pop(ctx);
                              await _saveSelectedVpnPackages(checked);
                            },
                            child: Text(
                              'ذخیره (${draft.length} اپ)',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Future<void> _openTelegram(String url) async {
    // نکته: روی اندروید ۱۱+ اغلب canLaunchUrl برای t.me اشتباهی false می‌دهد
    // و باعث خطای «امکان باز کردن تلگرام وجود ندارد» می‌شود — مستقیم launch می‌کنیم.
    try {
      final uri = Uri.parse(url);
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (ok) return;
      final ok2 = await launchUrl(uri, mode: LaunchMode.platformDefault);
      if (ok2) return;
      _showToast('امکان باز کردن تلگرام وجود ندارد');
    } catch (_) {
      try {
        final uri = Uri.parse(url);
        await launchUrl(uri, mode: LaunchMode.platformDefault);
      } catch (__) {
        _showToast('خطا در باز کردن لینک');
      }
    }
  }


  /// User-Agent شبیه کلاینت‌های رسمی تا در پنل «کلاینت‌های اشتراک» درست دیده شود
  String _clientUserAgent() {
    try {
      final os = Platform.isAndroid
          ? 'Android'
          : (Platform.isIOS ? 'iOS' : Platform.operatingSystem);
      var ver = Platform.operatingSystemVersion;
      // کوتاه‌سازی نسخه طولانی اندروید
      if (ver.length > 40) {
        ver = ver.substring(0, 40);
      }
      return 'JetConfig/$appVersion ($os; $ver)';
    } catch (_) {
      return 'JetConfig/$appVersion';
    }
  }

  /// ثبت حضور کلاینت واقعی در پنل (سابسکریپشن از روی گوشی با UA درست)
  Future<void> _registerClientOnPanel(Map data) async {
    try {
      final sub = (data['subscription_url'] ?? data['sub_link'] ?? '').toString().trim();
      if (sub.isEmpty || !sub.startsWith('http')) return;
      final req = http.Request('GET', Uri.parse(sub));
      req.headers['User-Agent'] = _clientUserAgent();
      req.headers['Accept'] = '*/*';
      final client = http.Client();
      try {
        final streamed = await client.send(req).timeout(const Duration(seconds: 8));
        // بدنه لازم نیست؛ فقط هدر برای ثبت در پنل
        await streamed.stream.drain();
      } finally {
        client.close();
      }
    } catch (e) {
      debugPrint('registerClientOnPanel: $e');
    }
  }


  Future<String> _getOrCreateDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    var id = prefs.getString('app_device_id') ?? '';
    if (id.length < 12) {
      final rnd = DateTime.now().millisecondsSinceEpoch.toRadixString(16);
      final r2 = (DateTime.now().microsecondsSinceEpoch % 0xFFFFFF).toRadixString(16);
      id = 'd_${rnd}_$r2';
      await prefs.setString('app_device_id', id);
    }
    return id;
  }

  /// گزارش حضور اپ برای مانیتورینگ نسخه (غیرمسدود؛ بدون اثر روی VPN)
  /// حداکثر هر ۱۲ ساعت؛ با تغییر version_code فوری.
  /// گزارش حضور/نسخه — بدون رمز عبور. لینک حساب فقط از مسیر ورود (status) سمت سرور.
  Future<void> _reportClientPresence({bool force = false}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastMs = prefs.getInt('client_ping_last_ms') ?? 0;
      final lastCode = prefs.getInt('client_ping_last_code') ?? 0;
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      const twelveH = 12 * 60 * 60 * 1000;
      final versionChanged = lastCode != appVersionCode;
      // force فقط وقتی نسخه عوض شده معنا دارد؛ در غیر این صورت سقف ۱۲ ساعت
      if (!versionChanged && lastMs > 0 && (nowMs - lastMs) < twelveH) {
        return;
      }
      final installId = await _getOrCreateDeviceId();
      final body = <String, String>{
        'action': 'client_ping',
        'install_id': installId,
        'device_id': installId,
        'app_version': appVersion,
        'version_code': '$appVersionCode',
        'channel': apkChannel,
        'os_name': Platform.operatingSystem,
        'os_version': Platform.operatingSystemVersion,
      };
      final res = await http
          .post(
            Uri.parse('https://majid6064.ir/api.php'),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 8));
      if (res.statusCode >= 200 && res.statusCode < 300) {
        await prefs.setInt('client_ping_last_ms', nowMs);
        await prefs.setInt('client_ping_last_code', appVersionCode);
      }
    } catch (_) {
      // عمداً سکوت — مانیتورینگ نباید تجربه کاربر را خراب کند
    }
  }

  Future<void> _loadTickets() async {
    if (mounted) setState(() => _ticketsLoading = true);
    try {
      final deviceId = await _getOrCreateDeviceId();
      final uri = Uri.parse('https://majid6064.ir/api.php');
      final res = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: {'action': 'ticket_list', 'device_id': deviceId},
          )
          .timeout(const Duration(seconds: 15));
      final data = Map<String, dynamic>.from(json.decode(res.body) as Map);
      if (data['ok'] == true) {
        final list = (data['tickets'] as List? ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        if (mounted) setState(() => _tickets = list);
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _ticketsLoading = false);
    }
  }

  Future<void> _createTicket(String subject, String body, {String? username, String? email}) async {
    try {
      final deviceId = await _getOrCreateDeviceId();
      final uri = Uri.parse('https://majid6064.ir/api.php');
      final res = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: {
              'action': 'ticket_create',
              'device_id': deviceId,
              'subject': subject,
              'body': body,
              if (username != null && username.isNotEmpty) 'username': username,
              if (email != null && email.isNotEmpty) 'email': email,
            },
          )
          .timeout(const Duration(seconds: 20));
      Map<String, dynamic> data = {};
      try {
        data = Map<String, dynamic>.from(json.decode(res.body) as Map);
      } catch (_) {
        _showToast('پاسخ سرور نامعتبر بود (کد ${res.statusCode})', isError: true);
        return;
      }
      if (res.statusCode >= 200 && res.statusCode < 300 && data['ok'] == true) {
        _showToast(data['msg']?.toString() ?? 'تیکت ثبت شد', isError: false);
        await _loadTickets();
      } else {
        _showToast(data['msg']?.toString() ?? 'ثبت تیکت ناموفق', isError: true);
      }
    } catch (e) {
      _showToast('خطا در ارسال تیکت — اتصال یا سرور را بررسی کنید', isError: true);
    }
  }

  Future<void> _openTicketThread(int ticketId) async {
    final deviceId = await _getOrCreateDeviceId();
    final uri = Uri.parse('https://majid6064.ir/api.php');
    final res = await http
        .post(
          uri,
          headers: {'Content-Type': 'application/x-www-form-urlencoded'},
          body: {
            'action': 'ticket_thread',
            'device_id': deviceId,
            'ticket_id': '$ticketId',
          },
        )
        .timeout(const Duration(seconds: 15));
    final data = Map<String, dynamic>.from(json.decode(res.body) as Map);
    if (data['ok'] != true) {
      _showToast(data['msg']?.toString() ?? 'خطا در دریافت تیکت', isError: true);
      return;
    }
    final ticket = Map<String, dynamic>.from(data['ticket'] as Map);
    final msgs = (data['messages'] as List? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    if (!mounted) return;
    final replyCtrl = TextEditingController();
    var liveMsgs = List<Map<String, dynamic>>.from(msgs);
    _ticketPollTimer?.cancel();
    _ticketPollTimer = Timer.periodic(const Duration(seconds: 5), (timer) async {
      if (!mounted) { timer.cancel(); return; }
      try {
        final resP = await http.post(uri, headers: {'Content-Type': 'application/x-www-form-urlencoded'}, body: {
          'action': 'ticket_thread', 'device_id': deviceId, 'ticket_id': '${ticketId}',
        }).timeout(const Duration(seconds: 10));
        final dP = Map<String, dynamic>.from(json.decode(resP.body) as Map);
        if (dP['ok'] == true) {
          final newMsgs = (dP['messages'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
          if (newMsgs.length != liveMsgs.length) {
            timer.cancel();
            if (mounted && Navigator.canPop(context)) {
              Navigator.pop(context);
              await _openTicketThread(ticketId);
            }
          }
        }
      } catch (_) {}
    });
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF121A2A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
          ),
          child: SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.72,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  ticket['subject']?.toString() ?? 'تیکت',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 4),
                Text(
                  'وضعیت: ${ticket['status'] ?? ''}',
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: ListView.builder(
                    itemCount: msgs.length,
                    itemBuilder: (_, i) {
                      final m = msgs[i];
                      final isAdmin = (m['sender']?.toString() ?? '') == 'admin';
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isAdmin ? const Color(0xFF0F2920) : const Color(0xFF132033),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isAdmin ? const Color(0xFF14532D) : const Color(0xFF1E3A5F),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isAdmin ? 'پشتیبانی' : 'شما',
                              style: TextStyle(
                                color: isAdmin ? const Color(0xFF86EFAC) : const Color(0xFF93C5FD),
                                fontSize: 11,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              m['body']?.toString() ?? '',
                              style: const TextStyle(color: Colors.white, fontSize: 13.5, height: 1.4),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                if ((ticket['status']?.toString() ?? '') != 'closed') ...[
                  TextField(
                    controller: replyCtrl,
                    maxLines: 3,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    decoration: InputDecoration(
                      hintText: 'پاسخ شما...',
                      hintStyle: TextStyle(color: Colors.white.withOpacity(0.35)),
                      filled: true,
                      fillColor: const Color(0xFF0B1220),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: () async {
                      final body = replyCtrl.text.trim();
                      if (body.length < 2) return;
                      try {
                        final res2 = await http
                            .post(
                              uri,
                              headers: {'Content-Type': 'application/x-www-form-urlencoded'},
                              body: {
                                'action': 'ticket_reply',
                                'device_id': deviceId,
                                'ticket_id': '$ticketId',
                                'body': body,
                              },
                            )
                            .timeout(const Duration(seconds: 15));
                        final d2 = Map<String, dynamic>.from(json.decode(res2.body) as Map);
                        if (d2['ok'] == true) {
                          if (ctx.mounted) Navigator.pop(ctx);
                          _showToast('پاسخ ارسال شد', isError: false);
                          await _openTicketThread(ticketId);
                        } else {
                          _showToast(d2['msg']?.toString() ?? 'خطا', isError: true);
                        }
                      } catch (_) {
                        _showToast('خطای ارتباط', isError: true);
                      }
                    },
                    child: const Text('ارسال پاسخ'),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
      _ticketPollTimer?.cancel();
  }
  Future<void> _openSupportTicketsSheet() async {
    await _loadTickets();
    if (!mounted) return;
    String statusMsg = '';
    bool statusErr = false;
    bool sending = false;
    bool includeDiagnostics = true;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF121A2A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
          ),
          child: SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.78,
            child: StatefulBuilder(
              builder: (ctx, setLocal) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('پشتیبانی', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Text(
                      'بدون نیاز به ورود می‌توانید تیکت بگذارید و پاسخ ادمین را اینجا ببینید.',
                      style: TextStyle(color: Colors.white.withOpacity(0.55), fontSize: 12, height: 1.35),
                    ),
                    if (statusMsg.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: statusErr ? const Color(0x33FF5252) : const Color(0x3300FFA3),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: statusErr ? const Color(0xFFFF5252) : const Color(0xFF00FFA3)),
                        ),
                        child: Text(
                          statusMsg,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: statusErr ? const Color(0xFFFF8A80) : const Color(0xFF69F0AE),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextField(
                      controller: _ticketSubjectCtrl,
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                      decoration: InputDecoration(
                        labelText: 'موضوع',
                        labelStyle: const TextStyle(color: Colors.white54),
                        filled: true,
                        fillColor: const Color(0xFF0B1220),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _ticketBodyCtrl,
                      maxLines: 4,
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                      decoration: InputDecoration(
                        labelText: 'متن پیام',
                        labelStyle: const TextStyle(color: Colors.white54),
                        filled: true,
                        fillColor: const Color(0xFF0B1220),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      visualDensity: VisualDensity.compact,
                      activeColor: const Color(0xFF00E5FF),
                      value: includeDiagnostics,
                      onChanged: (value) => setLocal(() => includeDiagnostics = value ?? false),
                      title: const Text(
                        'ضمیمه گزارش فنی و وضعیت اشتراک',
                        style: TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600),
                      ),
                      subtitle: const Text(
                        'شامل نسخه برنامه، وضعیت اتصال، اطلاعات اشتراک و رویدادهای اخیر؛ بدون رمز عبور و کانفیگ سرور',
                        style: TextStyle(color: Colors.white54, fontSize: 10.5, height: 1.25),
                      ),
                    ),
                    const SizedBox(height: 4),
                    ElevatedButton(
                      onPressed: sending
                          ? null
                          : () async {
                              final s = _ticketSubjectCtrl.text.trim();
                              final b = _ticketBodyCtrl.text.trim();
                              if (s.length < 2 || b.length < 2) {
                                setLocal(() {
                                  statusMsg = 'موضوع و متن را بنویسید (حداقل ۲ کاراکتر).';
                                  statusErr = true;
                                });
                                return;
                              }
                              setLocal(() {
                                sending = true;
                                statusMsg = 'در حال ارسال...';
                                statusErr = false;
                              });
                              try {
                                final diagnostic = includeDiagnostics
                                    ? await _buildSupportDiagnosticReportAsync(maxLogLines: 25)
                                    : null;
                                final deviceId = await _getOrCreateDeviceId();
                                final uri = Uri.parse('https://majid6064.ir/api.php');
                                final res = await http
                                    .post(
                                      uri,
                                      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
                                      body: {
                                        'action': 'ticket_create',
                                        'device_id': deviceId,
                                        'subject': s,
                                        'body': includeDiagnostics
                                            ? '$b\n\n$diagnostic'
                                            : b,
                                        if ((_userController.text.trim().isNotEmpty
                                                ? _userController.text.trim()
                                                : (savedUser ?? ''))
                                            .isNotEmpty)
                                          'username': _userController.text.trim().isNotEmpty
                                              ? _userController.text.trim()
                                              : (savedUser ?? ''),
                                      },
                                    )
                                    .timeout(const Duration(seconds: 20));
                                Map<String, dynamic> data = {};
                                try {
                                  data = Map<String, dynamic>.from(json.decode(res.body) as Map);
                                } catch (_) {}
                                if (res.statusCode >= 200 && res.statusCode < 300 && data['ok'] == true) {
                                  _ticketSubjectCtrl.clear();
                                  _ticketBodyCtrl.clear();
                                  await _loadTickets();
                                  setLocal(() {
                                    sending = false;
                                    statusMsg = data['msg']?.toString() ?? 'تیکت ثبت شد.';
                                    statusErr = false;
                                  });
                                } else {
                                  setLocal(() {
                                    sending = false;
                                    statusMsg = data['msg']?.toString() ??
                                        'ثبت ناموفق (کد ${res.statusCode}). api.php را روی سرور چک کنید.';
                                    statusErr = true;
                                  });
                                }
                              } catch (e) {
                                setLocal(() {
                                  sending = false;
                                  statusMsg = 'خطای ارتباط با سرور. اینترنت یا api.php را بررسی کنید.';
                                  statusErr = true;
                                });
                              }
                            },
                      child: Text(sending ? 'صبر کنید...' : 'ارسال تیکت'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () => _openTelegram(telegramBotUrl),
                      icon: const Icon(Icons.telegram, color: Color(0xFF00FFA3)),
                      label: const Text('ربات تلگرام (اختیاری)', style: TextStyle(color: Color(0xFF00FFA3))),
                    ),
                    const SizedBox(height: 12),
                    const Align(
                      alignment: Alignment.centerRight,
                      child: Text('تیکت‌های من', style: TextStyle(color: Colors.white70, fontSize: 13)),
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      child: _ticketsLoading
                          ? const Center(child: CircularProgressIndicator())
                          : (_tickets.isEmpty
                              ? const Center(child: Text('تیکتی نیست', style: TextStyle(color: Colors.white38)))
                              : ListView.builder(
                                  itemCount: _tickets.length,
                                  itemBuilder: (_, i) {
                                    final tk = _tickets[i];
                                    return ListTile(
                                      contentPadding: EdgeInsets.zero,
                                      title: Text(
                                        '#${tk['id']} ${tk['subject'] ?? ''}',
                                        style: const TextStyle(color: Colors.white, fontSize: 13),
                                      ),
                                      subtitle: Text(
                                        '${tk['status'] ?? ''} · ${tk['updated_at'] ?? ''}',
                                        style: const TextStyle(color: Colors.white38, fontSize: 11),
                                      ),
                                      trailing: const Icon(Icons.chevron_left, color: Colors.white38),
                                      onTap: () {
                                        final id = int.tryParse('${tk['id']}') ?? 0;
                                        if (id > 0) _openTicketThread(id);
                                      },
                                    );
                                  },
                                )),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }



  Future<void> _syncAppServicesFromApi(String loginUser, String password) async {
    try {
      final res = await http
          .post(
            Uri.parse('https://majid6064.ir/api.php'),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: {
              'action': 'list_services',
              'username': loginUser,
              'password': password,
            },
          )
          .timeout(const Duration(seconds: 12));
      final data = json.decode(res.body);
      if (data is! Map || data['ok'] != true) return;
      final list = (data['services'] as List? ?? []);
      for (final raw in list) {
        if (raw is! Map) continue;
        final cn = '${raw['config_username'] ?? ''}'.trim();
        if (cn.isEmpty) continue;
        if (raw['is_test'] == true) continue;
        final label = '${raw['label'] ?? cn}';
        await _upsertProfile(cn, password, label: label);
      }
      if (mounted) setState(() {});
    } catch (_) {}
  }

  Future<void> _registerAppAccount(String username, String password, {String? email}) async {
    if (mounted) {
      setState(() => isLoading = true);
    }
    try {
      final uri = Uri.parse('https://majid6064.ir/api.php');
      final res = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: {
              'action': 'register',
              'username': username,
              'password': password,
              if (email != null && email.isNotEmpty) 'email': email,
            },
          )
          .timeout(const Duration(seconds: 15));
      Map<String, dynamic> data = {};
      try {
        data = Map<String, dynamic>.from(json.decode(res.body) as Map);
      } catch (_) {}
      if (res.statusCode >= 200 && res.statusCode < 300 && data['ok'] == true) {
        await _upsertProfile(username, password);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('saved_username', username);
        await prefs.setString('saved_password', password);
        if (mounted) {
          setState(() {
            userData = data;
            savedUser = username;
            savedPass = password;
            serverList = [];
            selectedServerIndex = 0;
          });
        }
        _showToast(data['msg']?.toString() ?? 'حساب ساخته شد', isError: false);
      } else {
        _showToast(data['msg']?.toString() ?? 'ثبت‌نام ناموفق بود', isError: true);
      }
    } catch (e) {
      _showToast('خطا در ارتباط با سرور', isError: true);
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  bool _hasActiveSubscription([Map? data]) {
    final d = data ?? userData;
    if (d == null) return false;
    if (d['has_subscription'] == false) return false;
    final st = '${d['status'] ?? d['panel_status'] ?? ''}'.trim().toLowerCase();
    // وضعیت‌های منفی باید قبل از بررسی فهرست سرورها رد شوند؛
    // inactive نباید به‌خاطر داشتن زیررشته active فعال تشخیص داده شود.
    if (const {
      'no_subscription',
      'inactive',
      'disabled',
      'expired',
      'deleted',
      'off',
      'offline',
    }.contains(st)) {
      return false;
    }
    // فهرست سرورها فقط وقتی وضعیت صریحاً غیرفعال نیست نشانه اشتراک قابل استفاده است.
    if (serverList.isNotEmpty) return true;
    // فقط وضعیت‌های مثبتِ شناخته‌شده پذیرفته می‌شوند.
    if (const {'active', 'enabled', 'enable', 'on', 'online'}.contains(st)) {
      return true;
    }
    if (d['has_subscription'] == true) return true;
    final rem = d['remaining_gb'];
    final total = d['total_gb'];
    // حجم نامحدود (total<=0) با remaining null/0 هم می‌تواند فعال باشد
    if (total is num && total <= 0 && st != 'no_subscription') {
      // اگر صریحاً منقضی زمانی نباشد
      final exp = '${d['expire_days'] ?? ''}'.trim();
      if (exp.contains('منقضی') || exp.contains('پایان')) return false;
      return true;
    }
    if (rem is num && rem > 0) return true;
    if (total is num && total > 0) return true;
    final exp = '${d['expire_days'] ?? ''}';
    if (exp.contains('بدون اشتراک')) return false;
    if (exp.contains('نامحدود') || exp.contains('بدون انقضا') || exp.trim() == '∞') {
      return true;
    }
    return false;
  }

  

  /// برچسب اشتراک حساب JET فعال (پروفایل ذخیره‌شده).
  /// اگر برچسب با نام کاربری فرق داشته باشد: «برچسب · نام‌کاربری»
  String _activeSubscriptionLabel() {
    final username = (savedUser ?? '').trim();
    if (username.isEmpty) return 'اشتراک انتخاب‌شده';
    try {
      for (final profile in profiles) {
        final cu = '${profile['username'] ?? ''}'.trim();
        if (cu.toLowerCase() != username.toLowerCase()) continue;
        final label = '${profile['label'] ?? ''}'.trim();
        if (label.isNotEmpty && label.toLowerCase() != username.toLowerCase()) {
          return '$label · $username';
        }
        if (label.isNotEmpty) return label;
        break;
      }
    } catch (_) {}
    return username;
  }

  Future<void> _restorePendingPayToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final t = prefs.getString('pending_pay_token');
      if (t != null && t.length >= 16 && mounted) {
        setState(() => _pendingPayToken = t);
      }
    } catch (_) {}
  }

  Future<void> _savePendingPayToken(String? token) async {
    _pendingPayToken = (token != null && token.length >= 16) ? token : null;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_pendingPayToken != null) {
        await prefs.setString('pending_pay_token', _pendingPayToken!);
      } else {
        await prefs.remove('pending_pay_token');
      }
    } catch (_) {}
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    _appLifecycleState = state;
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      // بک / سوئیچ اپ — VPN سیستم را قطع نکن؛ فقط grace بگذار
      _backgroundGraceUntilMs =
          DateTime.now().millisecondsSinceEpoch + 45000;
      _connLog('lifecycle ${state.name} — bg grace');
      return;
    }
    if (state == AppLifecycleState.resumed) {
      _reconcileVpnStateOnResume();
      // برگشت از صفحه پرداخت مرورگر → بررسی فاکتور و رفرش اشتراک
      if (_pendingPayToken != null && _pendingPayToken!.length >= 16) {
        Future.microtask(() {
          if (mounted && _pendingPayToken != null) {
            _watchPaymentStatus(auto: true);
          }
        });
      }
    }
  }

  /// برگشت به اپ: اگر هسته واقعاً وصل است UI را خراب نکن و stop نزن.

  /// بعد از لود پروفایل: اگر کاربر قبلاً وصل کرده و قطع صریح نکرده، intent را برگردان
  Future<void> _restoreWantConnectedAfterLoad() async {
    try {
      final p = await SharedPreferences.getInstance();
      final want = p.getBool(_kWantConnectedPref) == true;
      if (!want) return;
      if (!mounted) return;
      _userWantsConnected = true;
      _weInitiatedStop = false;
      _uiForceDisconnected = false;
      _connLog('restored wantConnected from prefs');
      await Future.delayed(const Duration(milliseconds: 800));
      if (!mounted || !_userWantsConnected) return;
      if (_statusMeansConnected(v2rayStatus.state)) {
        if (mounted) {
          setState(() {
            // نمایش وصل پایدار؛ verify بی‌صدا فقط پینگ را تازه می‌کند
            isConnecting = false;
            _connectionVerified = true;
            _uiForceDisconnected = false;
          });
        }
        await _verifyLiveConnection(silent: true);
        if (!mounted || !_userWantsConnected) return;
        if (connectionModeSmart && !_connectionVerified) {
          _startHealthWatch(slow: true);
        }
        _startNativeStopPoll();
      } else if (connectionModeSmart) {
        if (mounted) {
          setState(() {
            isConnecting = true;
            _connectionVerified = false;
          });
        }
        _startNativeStopPoll();
        final netOk = await _hasDeviceNetwork();
        if (!mounted || !_userWantsConnected) return;
        if (netOk) {
          _requestSmartRecovery('cold_restore');
        } else {
          _startHealthWatch(slow: true);
        }
      } else if (_activeConfigSource == 'local_config') {
        if (mounted) {
          setState(() {
            isConnecting = true;
            _connectionVerified = false;
            _uiForceDisconnected = false;
          });
        }
        _startNativeStopPoll();
        final gen = ++_recoveryGen;
        final started = await _startCoreOnIndex(
          selectedServerIndex.clamp(0, serverList.length - 1),
          recoveryGen: gen,
        );
        if (started && await _waitUntilVerified(gen, seconds: 12)) {
          _connLog('local manual cold restore verified');
          return;
        }
        if (!mounted || gen != _recoveryGen) return;
        _userWantsConnected = false;
        await _persistWantConnected(false);
        setState(() {
          isConnecting = false;
          _connectionVerified = false;
          _uiForceDisconnected = true;
        });
        _showToast('اتصال خودکار پروفایل شخصی برقرار نشد؛ دوباره اتصال را بزنید', isError: true);
      }
    } catch (e) {
      _connLog('restore want err: $e');
    }
  }

  Future<void> _reconcileVpnStateOnResume() async {
    try {
      _connLog('resume');
      unawaited(_aiMaybeBackgroundProbe());
      _resumeGraceUntilMs =
          DateTime.now().millisecondsSinceEpoch + 90000;
      _backgroundGraceUntilMs =
          DateTime.now().millisecondsSinceEpoch + 20000;
      _healthFailCount = 0; // بعد از برگشت، شمارش fail قبلی را صفر کن

      // اگر intent از prefs true است و state حافظه از دست رفته، بازیابی کن
      if (!_userWantsConnected && !_weInitiatedStop) {
        try {
          final p = await SharedPreferences.getInstance();
          if (p.getBool(_kWantConnectedPref) == true) {
            _userWantsConnected = true;
            _connLog('resume restored intent from prefs');
          }
        } catch (_) {}
      }

      final nativeStop = await _peekNativeUserStop();
      if (nativeStop) {
        // اگر هسته هنوز CONNECTED است، پرچم را کهنه فرض کن و پاک کن
        if (_userWantsConnected && _statusMeansConnected(v2rayStatus.state)) {
          _connLog('resume: native stop flag ignored (core still CONNECTED)');
          await _clearStaleNativeStopFlags();
        } else if (_userWantsConnected) {
          // ممکن است قطع واقعی از نوتیف باشد
          await _disconnectSameAsMainButton(reason: 'resume_notif');
          return;
        } else {
          await _disconnectSameAsMainButton(reason: 'resume_notif');
          return;
        }
      }

      final st = v2rayStatus.state;

      // کاربر قطع کرده — مطمئن شو هسته هم قطع است
      if (!_userWantsConnected || _weInitiatedStop) {
        if (_statusMeansConnected(st)) {
          try { await flutterV2ray.stopV2Ray(); } catch (_) {}
        }
        if (mounted) {
          setState(() {
            isConnecting = false;
            _connectionVerified = false;
            _uiForceDisconnected = true;
            activePing = -1;
            _isRecovering = false;
          });
        }
        return;
      }

      // intent=true
      if (_statusMeansDisconnected(st)) {
        if (!connectionModeSmart) {
          if (mounted) {
            setState(() {
              isConnecting = false;
              _connectionVerified = false;
              _uiForceDisconnected = true;
              activePing = -1;
            });
          }
          return;
        }
        if (mounted) {
          setState(() {
            isConnecting = true;
            _connectionVerified = false;
            _uiForceDisconnected = false;
            activePing = -1;
          });
        }
        final netOk = await _hasDeviceNetwork();
        if (!mounted || !_userWantsConnected) return;
        if (!netOk) {
          if (mounted) {
            setState(() {
              _deviceNetworkDown = true;
              isConnecting = false;
            });
          }
          _startHealthWatch(slow: true);
          return;
        }
        _requestSmartRecovery('status_drop');
        return;
      }

      if (_statusMeansConnected(st)) {
        // هسته وصل است — دکمه را قطع/وصل نکن؛ فقط پینگ را بی‌صدا تازه کن
        if (mounted) {
          setState(() {
            _uiForceDisconnected = false;
            _connectionVerified = true;
            isConnecting = false;
          });
        }
        await _verifyLiveConnection(silent: true);
        if (!mounted || !_userWantsConnected || _weInitiatedStop) return;
        if (connectionModeSmart && _userWantsConnected) {
          _startHealthWatch(slow: false);
        }
      }
    } catch (e) {
      _connLog('resume err: $e');
    }
  }

  /// پولینگ وضعیت فاکتور — auto بعد از برگشت از مرورگر، یا دستی با دکمه
  Future<void> _watchPaymentStatus({bool auto = false}) async {
    final token = _pendingPayToken;
    final u = savedUser;
    final pw = savedPass;
    if (token == null || u == null || pw == null) {
      if (!auto) _showToast('فاکتور در انتظاری نیست');
      return;
    }
    if (_paymentWatchRunning) return;
    _paymentWatchRunning = true;
    if (!auto && mounted) {
      _showToast('در حال بررسی وضعیت پرداخت…');
    }
    try {
      final rounds = auto ? 10 : 1; // خودکار ~۳۰ثانیه؛ دستی یک‌بار
      for (var i = 0; i < rounds; i++) {
        if (!mounted) break;
        try {
          final res = await http
              .post(
                Uri.parse('https://majid6064.ir/api.php'),
                headers: {'Content-Type': 'application/x-www-form-urlencoded'},
                body: {
                  'action': 'invoice_status',
                  'username': u,
                  'password': pw,
                  'pay_token': token,
                },
              )
              .timeout(const Duration(seconds: 12));
          final data = json.decode(res.body);
          if (data is Map && data['ok'] == true) {
            final st = '${data['status'] ?? ''}'.toLowerCase();
            if (st == 'approved') {
              await _savePendingPayToken(null);
              final panelUser = '${data['panel_username'] ?? ''}';
              final isAddSvc = data['is_additional_service'] == true;
              final msg = data['msg']?.toString() ?? 'اشتراک فعال شد ✅';
              if (isAddSvc && panelUser.isNotEmpty && panelUser != u) {
                await _upsertProfile(panelUser, pw, label: 'سرویس · $panelUser');
                await _activateProfile(panelUser, pw, fetch: true);
                if (mounted) {
                  await showDialog<void>(
                    context: context,
                    builder: (ctx) => Directionality(
                      textDirection: TextDirection.rtl,
                      child: AlertDialog(
                        backgroundColor: const Color(0xFF131B2E),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        title: const Text('سرویس جدید اضافه شد', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        content: Text(
                          '$msg\n\n'
                          'نام سرویس جدید: $panelUser\n'
                          'اشتراک قبلی در لیست حساب‌ها باقی است؛ از مدیریت پروفایل می‌توانید بین سرویس‌ها جابه‌جا شوید.',
                          style: const TextStyle(color: Colors.white70, height: 1.45, fontSize: 13.5),
                        ),
                        actions: [
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF00E5FF),
                              foregroundColor: Colors.black,
                            ),
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('متوجه شدم'),
                          ),
                        ],
                      ),
                    ),
                  );
                }
              } else {
                _showToast(msg, isError: false);
                await _fetchUserData(u, pw, isManualRefresh: true, doPingOnLoad: false);
              }
              break;
            }
            if (st == 'expired' || st == 'cancelled' || st == 'rejected') {
              await _savePendingPayToken(null);
              _showToast(data['msg']?.toString() ?? 'فاکتور منقضی یا لغو شد', isError: true);
              break;
            }
            // pending
            if (!auto && i == rounds - 1) {
              _showToast(data['msg']?.toString() ?? 'هنوز در انتظار تأیید پرداخت');
            }
          } else if (!auto) {
            _showToast((data is Map ? data['msg'] : null)?.toString() ?? 'بررسی ناموفق', isError: true);
            break;
          }
        } catch (_) {
          if (!auto && i == rounds - 1) {
            _showToast('خطا در بررسی وضعیت', isError: true);
          }
        }
        if (i < rounds - 1) {
          await Future.delayed(const Duration(seconds: 3));
        }
      }
    } finally {
      _paymentWatchRunning = false;
    }
  }


  Future<void> _claimFreeTest() async {
    if (_activeConfigSource == 'local_config') {
      if (savedUser != null) {
        _showToast('برای تست رایگان، اول به سرورهای حساب jetvpn برگردید', isError: true);
      } else {
        await _promptAccountGate(message: 'تست رایگان بعد از ورود یا ثبت‌نام در دسترس است.');
      }
      return;
    }
    final u = savedUser;
    final pw = savedPass;
    if (u == null || pw == null) {
      await _promptAccountGate(message: 'تست رایگان بعد از ورود یا ثبت‌نام در دسترس است.');
      return;
    }
    if (mounted) setState(() => isLoading = true);
    try {
      // 1) لیست پیشنهادهای تست (چنددسته‌ای مثل ربات)
      final listRes = await http
          .post(
            Uri.parse('https://majid6064.ir/api.php'),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: {
              'action': 'list_test_offers',
              'username': u,
              'password': pw,
            },
          )
          .timeout(const Duration(seconds: 20));
      final listData = json.decode(listRes.body);
      if (listData is! Map || listData['ok'] != true) {
        _showToast((listData is Map ? listData['msg'] : null)?.toString() ?? 'دریافت لیست تست ناموفق', isError: true);
        return;
      }
      final rawOffers = (listData['offers'] is List) ? (listData['offers'] as List) : <dynamic>[];
      final available = <Map>[];
      for (final o in rawOffers) {
        if (o is Map && (o['used'] == 0 || o['used'] == false || o['used'] == '0')) {
          available.add(Map<String, dynamic>.from(o));
        }
      }
      if (available.isEmpty) {
        _showToast('تست رایگان قابل دریافت نداری (قبلاً استفاده شده یا غیرفعال است)', isError: true);
        return;
      }

      int offerId = 0;
      if (available.length == 1) {
        offerId = int.tryParse('${available.first['id'] ?? 0}') ?? 0;
      } else {
        if (mounted) setState(() => isLoading = false);
        final chosen = await showModalBottomSheet<Map>(
          context: context,
          backgroundColor: const Color(0xFF151A2E),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
          ),
          builder: (ctx) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'کدام نوع تست را می‌خواهی؟',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'هر تست مربوط به یک دسته پلن است تا همان کیفیت مسیر را ببینی. از هر نوع فقط یک‌بار.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white54, fontSize: 12, height: 1.5),
                    ),
                    const SizedBox(height: 12),
                    for (final o in available)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF2A3358),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: () => Navigator.pop(ctx, o),
                          child: Text(
                            '${o['emoji'] ?? '🎁'} ${o['title'] ?? 'تست'}',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('انصراف', style: TextStyle(color: Colors.redAccent)),
                    ),
                  ],
                ),
              ),
            );
          },
        );
        if (chosen == null) return;
        offerId = int.tryParse('${chosen['id'] ?? 0}') ?? 0;
        if (mounted) setState(() => isLoading = true);
      }

      final body = <String, String>{
        'action': 'claim_free_test',
        'username': u,
        'password': pw,
      };
      if (offerId > 0) body['offer_id'] = '$offerId';

      final res = await http
          .post(
            Uri.parse('https://majid6064.ir/api.php'),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 25));
      final data = json.decode(res.body);
      if (data is Map && data['ok'] == true) {
        final additional = data['is_additional_service'] == true;
        final panelUser = data['panel_username']?.toString();
        final panelPass = data['password']?.toString();
        if (additional && panelUser != null && panelUser.isNotEmpty && panelPass != null && panelPass.isNotEmpty) {
          try {
            await _upsertProfile(panelUser, panelPass);
          } catch (_) {}
          _showToast(data['msg']?.toString() ?? 'تست به‌صورت اشتراک جدا اضافه شد ✅', isError: false);
          // روی اشتراک اصلی بمان؛ لیست را تازه کن
          await _fetchUserData(u, pw, isManualRefresh: true, doPingOnLoad: false);
        } else {
          _showToast(data['msg']?.toString() ?? 'تست فعال شد ✅', isError: false);
          await _fetchUserData(u, pw, isManualRefresh: true, doPingOnLoad: false);
          if (mounted && serverList.isEmpty) {
            _showToast('تست ساخته شد؛ اگر سرور ندیدی یک‌بار «بروزرسانی» را بزن', isError: false);
          }
        }
      } else {
        _showToast((data is Map ? data['msg'] : null)?.toString() ?? 'دریافت تست ناموفق', isError: true);
      }
    } catch (_) {
      _showToast('خطا در ارتباط با سرور', isError: true);
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> _openRenewPlans() async {
    if (_activeConfigSource == 'local_config') {
      if (savedUser != null) {
        _showToast('برای تمدید، اول به سرورهای حساب jetvpn برگردید', isError: true);
      } else {
        await _promptAccountGate(message: 'برای تمدید وارد حساب شوید یا ثبت‌نام کنید.');
      }
      return;
    }
    final u = savedUser;
    final pw = savedPass;
    if (u == null || pw == null) {
      await _promptAccountGate(message: 'برای تمدید وارد حساب شوید یا ثبت‌نام کنید.');
      return;
    }
    if (!mounted) return;
    final go = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        final t = ui;
        return Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            backgroundColor: t.sheet,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text('تمدید اشتراک', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            content: Text(
              'شما در حال تمدید این اشتراک هستید:\n\n'
              '«${_activeSubscriptionLabel()}»\n'
              'نام کاربری سرویس: ${savedUser ?? "—"}\n\n'
              'بسته انتخابی فقط روی همین سرویس اعمال می‌شود و طبق قوانین سرور، حجم/زمان باقی‌مانده حفظ می‌گردد.\n\n'
              'اگر اشتراک دیگری مدنظرتان است، اول از «اشتراک‌ها» همان را فعال کنید.\n'
              'اگر نوع سرویس دیگری می‌خواهید، از «خرید اشتراک جدید» استفاده کنید.',
              style: const TextStyle(color: Colors.white70, height: 1.45, fontSize: 13.5),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('انصراف', style: TextStyle(color: Colors.grey)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00C853), foregroundColor: Colors.black),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('ادامه تمدید', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        );
      },
    );
    if (go != true) return;

    if (mounted) setState(() => isLoading = true);
    try {
      final res = await http
          .post(
            Uri.parse('https://majid6064.ir/api.php'),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: {
              'action': 'list_renew_plans',
              'username': u,
              'password': pw,
            },
          )
          .timeout(const Duration(seconds: 20));
      final data = json.decode(res.body);
      if (data is! Map || data['ok'] != true) {
        _showToast((data is Map ? data['msg'] : null)?.toString() ?? 'دریافت بسته‌های تمدید ناموفق', isError: true);
        return;
      }
      final plans = (data['plans'] as List?) ?? [];
      final hint = '${data['hint'] ?? ''}';
      if (plans.isEmpty) {
        _showToast(data['msg']?.toString() ?? 'بسته‌ای برای تمدید نیست');
        return;
      }
      if (!mounted) return;
      await showModalBottomSheet<void>(
        context: context,
        backgroundColor: const Color(0xFF131B2E),
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (ctx) {
          return Directionality(
            textDirection: TextDirection.rtl,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                child: SizedBox(
                  height: MediaQuery.of(ctx).size.height * 0.55,
                  child: Column(
                    children: [
                      Text('تمدید «${_activeSubscriptionLabel()}» — انتخاب بسته', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15.5)),
                      const SizedBox(height: 6),
                      Text(
                        hint.isNotEmpty
                            ? hint
                            : 'فقط بسته‌های هم‌نوع با «${_activeSubscriptionLabel()}» (${savedUser ?? ""}) نمایش داده می‌شوند.\nانتخاب شما فقط روی همین سرویس اعمال می‌شود.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white54, fontSize: 12, height: 1.35),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: ListView(
                          children: [
                            for (final raw in plans)
                              Builder(builder: (_) {
                                final p = raw as Map;
                                final title = '${p['title'] ?? ''}';
                                final price = '${p['price_fmt'] ?? p['price']} تومان';
                                final key = '${p['plan_key'] ?? ''}';
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Material(
                                    color: const Color(0xFF1A2338),
                                    borderRadius: BorderRadius.circular(14),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(14),
                                      onTap: () {
                                        Navigator.pop(ctx);
                                        _createInvoiceAndPay(key, actionType: 'renew');
                                      },
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                        child: Row(
                                          children: [
                                            const Icon(Icons.autorenew, color: Color(0xFF00FFA3), size: 20),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13.5)),
                                            ),
                                            Text(price, style: const TextStyle(color: Color(0xFF00FFA3), fontWeight: FontWeight.bold, fontSize: 12.5)),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      );
    } catch (_) {
      _showToast('خطا در دریافت تمدید', isError: true);
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }


  Future<void> _openShopCenter({bool preferRenew = false}) async {
    if (_activeConfigSource == 'local_config') {
      if (savedUser != null) {
        _showToast('فروشگاه در حالت کانفیگ شخصی بسته است؛ به حساب jetvpn برگردید', isError: true);
      } else {
        await _promptAccountGate(message: 'فروشگاه با حساب jetvpn در دسترس است.');
      }
      return;
    }
    if (userData == null || savedUser == null) {
      await _promptAccountGate(message: 'فروشگاه با حساب jetvpn در دسترس است.');
      return;
    }
    final t = ui;
    final hasActive = _hasActiveSubscription();
    final isTest = userData?['is_test_service'] == true || _isTestUsername(userData);
    final needRenew = hasActive && !isTest && _shouldShowRenewInBot();
    int tab = (preferRenew || needRenew) && hasActive && !isTest ? 1 : 0;
    if (!hasActive || isTest) tab = 0;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: t.sheet,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModal) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(4)),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Icon(Icons.shopping_cart_rounded, color: t.accent),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text('خرید و تمدید', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: Colors.white)),
                          ),
                          if (_needsShopAttention())
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.orangeAccent.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: Colors.orangeAccent.withOpacity(0.5)),
                              ),
                              child: Text(
                                needRenew ? 'نیاز به تمدید' : (hasActive ? 'خرید پیشنهاد می‌شود' : 'بدون اشتراک فعال'),
                                style: const TextStyle(color: Colors.orangeAccent, fontSize: 11, fontWeight: FontWeight.bold),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _shopTabChip(
                              label: 'خرید اشتراک',
                              selected: tab == 0,
                              color: const Color(0xFF00B8D4),
                              onTap: () => setModal(() => tab = 0),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _shopTabChip(
                              label: 'تمدید',
                              selected: tab == 1,
                              color: const Color(0xFF00C853),
                              onTap: () => setModal(() => tab = 1),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (tab == 0) ...[
                        Text(
                          hasActive
                              ? 'بسته یا نوع سرویس جدید برای همین حساب بخرید.'
                              : 'هنوز اشتراک فعالی ندارید. یک بسته انتخاب کنید تا فعال شود.',
                          style: TextStyle(color: t.muted, fontSize: 12.5, height: 1.35),
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF00B8D4),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            onPressed: () {
                              Navigator.pop(ctx);
                              _openPurchasePlans();
                            },
                            icon: const Icon(Icons.shopping_bag_rounded),
                            label: const Text('مشاهده پلن‌ها و خرید', style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ] else ...[
                        if (!hasActive || isTest) ...[
                          Text(
                            isTest
                                ? 'اشتراک تست قابل تمدید نیست. از تب خرید، بسته اصلی بگیرید.'
                                : 'اشتراک فعالی برای تمدید نیست. ابتدا خرید کنید.',
                            style: TextStyle(color: t.muted, fontSize: 12.5, height: 1.35),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton(
                              onPressed: () => setModal(() => tab = 0),
                              child: const Text('رفتن به خرید'),
                            ),
                          ),
                        ] else ...[
                          Text(
                            needRenew
                                ? 'حجم یا زمان «${_activeSubscriptionLabel()}» رو به اتمام است. تمدید فقط روی همین اشتراک اعمال می‌شود.'
                                : 'می‌توانید «${_activeSubscriptionLabel()}» را تمدید کنید یا از تب خرید بسته دیگری بگیرید.',
                            style: TextStyle(color: t.muted, fontSize: 12.5, height: 1.35),
                          ),
                          if (profiles.length > 1) ...[
                            const SizedBox(height: 10),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.04),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.white12),
                              ),
                              child: Text(
                                'چند اشتراک ذخیره دارید. تمدید فقط روی «${_activeSubscriptionLabel()}» اعمال می‌شود. برای تمدید دیگری اول از «اشتراک‌ها» همان را فعال کنید.',
                                style: TextStyle(color: t.muted, fontSize: 11.5, height: 1.35),
                              ),
                            ),
                          ],
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF00C853),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              ),
                              onPressed: () {
                                Navigator.pop(ctx);
                                _openRenewPlans();
                              },
                              icon: const Icon(Icons.autorenew_rounded),
                              label: Text('تمدید ${savedUser ?? "اشتراک فعلی"}', style: const TextStyle(fontWeight: FontWeight.bold)),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () {
                              Navigator.pop(ctx);
                              _openTelegram(telegramBotUrl);
                            },
                            icon: Icon(Icons.telegram, size: 16, color: t.muted),
                            label: Text('تمدید از ربات تلگرام', style: TextStyle(color: t.muted, fontSize: 12)),
                          ),
                        ],
                      ],
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _shopTabChip({
    required String label,
    required bool selected,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: selected ? color.withOpacity(0.22) : Colors.white.withOpacity(0.04),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selected ? color : Colors.white12, width: selected ? 1.4 : 1),
          ),
          child: Text(
            label,
            style: TextStyle(color: selected ? color : Colors.white70, fontWeight: FontWeight.bold, fontSize: 13),
          ),
        ),
      ),
    );
  }

  Future<void> _loadDismissedNotifs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getStringList('dismissed_notif_ids') ?? const <String>[];
      _dismissedNotifIds
        ..clear()
        ..addAll(raw);
    } catch (_) {}
  }

  Future<void> _persistDismissedNotifs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList('dismissed_notif_ids', _dismissedNotifIds.toList());
    } catch (_) {}
  }

  Future<void> _dismissNotification(String id) async {
    if (id.isEmpty) return;
    _dismissedNotifIds.add(id);
    await _persistDismissedNotifs();
    unawaited(_markNotifRead(id));
    if (!mounted) return;
    setState(() {
      _appNotifs.removeWhere((e) => '${e['id']}' == id);
      _notifUnread = _appNotifs
          .where((e) => e['read'] != true && e['read'] != 1 && e['read'] != '1')
          .length;
    });
  }

  Future<void> _dismissAllNotifications() async {
    for (final n in List<Map<String, dynamic>>.from(_appNotifs)) {
      final id = '${n['id']}';
      if (id.isNotEmpty) _dismissedNotifIds.add(id);
    }
    await _persistDismissedNotifs();
    unawaited(_markAllNotifsRead());
    if (!mounted) return;
    setState(() {
      _appNotifs.clear();
      _notifUnread = 0;
    });
  }

  /// نام و رمز برای API اعلان — از حافظه نشست یا پروفایل فعال
  (String, String)? _notifCredentials() {
    final u = (savedUser ?? userData?['username']?.toString() ?? '').trim();
    final pw = (savedPass ?? '').trim();
    if (u.isNotEmpty && pw.isNotEmpty) return (u, pw);
    // پروفایل فعال
    try {
      for (final p in profiles) {
        final cu = '${p['username'] ?? p['config_username'] ?? ''}'.trim();
        final cp = '${p['password'] ?? ''}'.trim();
        if (cu.isNotEmpty && cp.isNotEmpty) {
          if (savedUser == null || cu.toLowerCase() == (savedUser ?? '').toLowerCase()) {
            return (cu, cp);
          }
        }
      }
      for (final p in profiles) {
        final cu = '${p['username'] ?? p['config_username'] ?? ''}'.trim();
        final cp = '${p['password'] ?? ''}'.trim();
        if (cu.isNotEmpty && cp.isNotEmpty) return (cu, cp);
      }
    } catch (_) {}
    return null;
  }

  Future<void> _fetchAppNotifications({bool silent = true}) async {
    final cred = _notifCredentials();
    if (cred == null) {
      if (!silent && mounted) {
        _showToast('برای دیدن اعلان‌ها وارد حساب jetvpn شوید', isError: true);
      }
      return;
    }
    final username = cred.$1;
    final password = cred.$2;
    if (_dismissedNotifIds.isEmpty) {
      await _loadDismissedNotifs();
    }
    try {
      final res = await http.post(
        Uri.parse('https://majid6064.ir/app_notifications_api.php'),
        headers: {'Content-Type': 'application/json; charset=utf-8', 'Accept': 'application/json'},
        body: jsonEncode({'action': 'list', 'username': username, 'password': password}),
      ).timeout(const Duration(seconds: 15));
      Map<String, dynamic>? data;
      try {
        final d = jsonDecode(res.body);
        if (d is Map) data = Map<String, dynamic>.from(d);
      } catch (_) {}
      if (res.statusCode == 401 || (data != null && data['ok'] != true && '${data['msg']}' == 'auth_failed')) {
        if (!silent && mounted) {
          _showToast('احراز هویت اعلان ناموفق — دوباره وارد حساب شوید', isError: true);
        }
        return;
      }
      if (res.statusCode != 200 || data == null || data['ok'] != true) {
        if (!silent && mounted) {
          _showToast('دریافت اعلان‌ها ناموفق', isError: true);
        }
        return;
      }
      var list = (data['items'] is List)
          ? List<Map<String, dynamic>>.from(
              (data['items'] as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)),
            )
          : <Map<String, dynamic>>[];
      list = list.where((e) => !_dismissedNotifIds.contains('${e['id']}')).toList();
      final unread = list
          .where((e) => e['read'] != true && e['read'] != 1 && e['read'] != '1' && e['read'] != true)
          .length;
      // سرور ممکن است unread جدا بفرستد
      final serverUnread = data['unread'];
      final unreadCount = serverUnread is int ? serverUnread : unread;
      if (!mounted) return;
      setState(() {
        _appNotifs = list;
        _notifUnread = unreadCount;
      });
    } catch (_) {
      if (!silent && mounted) {
        _showToast('دریافت اعلان‌ها ناموفق', isError: true);
      }
    }
  }

  Future<void> _openNotificationsCenter() async {
    await _fetchAppNotifications(silent: false);
    if (!mounted) return;
    final t = ui;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: t.sheet,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: SafeArea(
            child: StatefulBuilder(
              builder: (ctx, setSheet) {
                return SizedBox(
                  height: MediaQuery.of(ctx).size.height * 0.72,
                  child: Column(
                    children: [
                      const SizedBox(height: 10),
                      Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(4))),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 12, 8, 8),
                        child: Row(
                          children: [
                            Icon(Icons.notifications_rounded, color: t.accent),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text('اعلان‌ها', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: Colors.white)),
                            ),
                            if (_appNotifs.isNotEmpty)
                              TextButton(
                                onPressed: () async {
                                  await _dismissAllNotifications();
                                  setSheet(() {});
                                },
                                child: const Text('حذف همه', style: TextStyle(fontSize: 12, color: Color(0xFFFF8A80))),
                              ),
                            TextButton(
                              onPressed: () async {
                                await _markAllNotifsRead();
                                setSheet(() {});
                              },
                              child: const Text('خواندن همه', style: TextStyle(fontSize: 12)),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: _appNotifs.isEmpty
                            ? Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Text(
                                    'فعلاً اعلانی نیست.\nبه‌روزرسانی‌ها و پیام‌های مهم اینجا می‌آیند.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: t.muted, height: 1.4),
                                  ),
                                ),
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                                itemCount: _appNotifs.length,
                                separatorBuilder: (_, __) => const SizedBox(height: 8),
                                itemBuilder: (_, i) {
                                  final n = _appNotifs[i];
                                  final id = '${n['id'] ?? ''}';
                                  final read = n['read'] == true || n['read'] == 1 || n['read'] == '1';
                                  return Material(
                                    color: read ? Colors.white.withOpacity(0.03) : t.accent.withOpacity(0.08),
                                    borderRadius: BorderRadius.circular(14),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(14),
                                      onTap: () async {
                                        await _markNotifRead(id);
                                        setSheet(() {});
                                      },
                                      child: Padding(
                                        padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
                                        child: Row(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Row(
                                                    children: [
                                                      if (!read)
                                                        Container(
                                                          width: 8,
                                                          height: 8,
                                                          margin: const EdgeInsets.only(left: 6),
                                                          decoration: const BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle),
                                                        ),
                                                      Expanded(
                                                        child: Text(
                                                          '${n['title'] ?? 'اعلان'}',
                                                          style: TextStyle(
                                                            color: Colors.white,
                                                            fontWeight: read ? FontWeight.w500 : FontWeight.bold,
                                                            fontSize: 13.5,
                                                          ),
                                                        ),
                                                      ),
                                                      Text('${n['created_at'] ?? ''}', style: TextStyle(color: t.muted, fontSize: 10)),
                                                    ],
                                                  ),
                                                  const SizedBox(height: 6),
                                                  Text('${n['body'] ?? ''}', style: TextStyle(color: t.muted, fontSize: 12.5, height: 1.35)),
                                                ],
                                              ),
                                            ),
                                            IconButton(
                                              tooltip: 'حذف',
                                              visualDensity: VisualDensity.compact,
                                              onPressed: () async {
                                                await _dismissNotification(id);
                                                setSheet(() {});
                                              },
                                              icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFFF8A80), size: 20),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Future<void> _markNotifRead(String id) async {
    if (id.isEmpty || savedUser == null) return;
    try {
      await http.post(
        Uri.parse('https://majid6064.ir/app_notifications_api.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'action': 'mark_read', 'username': savedUser, 'password': savedPass, 'id': id}),
      ).timeout(const Duration(seconds: 10));
      for (final n in _appNotifs) {
        if ('${n['id']}' == id) n['read'] = true;
      }
      _notifUnread = _appNotifs.where((e) => e['read'] != true && e['read'] != 1 && e['read'] != '1').length;
      if (mounted) setState(() {});
    } catch (_) {}
  }

  Future<void> _markAllNotifsRead() async {
    if (savedUser == null) return;
    try {
      await http.post(
        Uri.parse('https://majid6064.ir/app_notifications_api.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'action': 'mark_all_read', 'username': savedUser, 'password': savedPass}),
      ).timeout(const Duration(seconds: 10));
      for (final n in _appNotifs) {
        n['read'] = true;
      }
      _notifUnread = 0;
      if (mounted) setState(() {});
    } catch (_) {}
  }

  Future<void> _openPurchasePlans() async {
    if (_activeConfigSource == 'local_config') {
      if (savedUser != null && savedPass != null) {
        _showToast('برای خرید، اول به سرورهای حساب jetvpn برگردید', isError: true);
      } else {
        await _promptAccountGate(message: 'برای خرید اشتراک وارد حساب شوید یا ثبت‌نام کنید.');
      }
      return;
    }
    if (savedUser == null || savedPass == null) {
      await _promptAccountGate(message: 'برای خرید اشتراک وارد حساب شوید یا ثبت‌نام کنید.');
      return;
    }
    if (mounted) setState(() => isLoading = true);
    try {
      final res = await http
          .get(Uri.parse('https://majid6064.ir/api.php?action=list_plans'))
          .timeout(const Duration(seconds: 15));
      final data = json.decode(res.body);
      if (data['ok'] != true) {
        _showToast(data['msg']?.toString() ?? 'دریافت پلن‌ها ناموفق');
        return;
      }
      final groups = (data['groups'] as List?) ?? [];
      final plansFlat = (data['plans'] as List?) ?? [];
      if (groups.isEmpty && plansFlat.isEmpty) {
        _showToast('پلنی برای خرید موجود نیست');
        return;
      }
      if (!mounted) return;
      final displayGroups = groups.isNotEmpty
          ? groups
          : [
              {'title': 'پلن‌ها', 'plans': plansFlat},
            ];
      await showModalBottomSheet<void>(
        context: context,
        backgroundColor: const Color(0xFF131B2E),
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (ctx) {
          return Directionality(
            textDirection: TextDirection.rtl,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                child: SizedBox(
                  height: MediaQuery.of(ctx).size.height * 0.72,
                  child: Column(
                    children: [
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white24,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'خرید اشتراک جدید',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'این مسیر برای خرید سرویس جدید است (نه تمدید).\nپس از انتخاب، فاکتور و پرداخت امن باز می‌شود.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white54, fontSize: 12, height: 1.35),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: ListView(
                          children: [
                            for (final g in displayGroups) ...[
                              Padding(
                                padding: const EdgeInsets.fromLTRB(4, 12, 4, 6),
                                child: Text(
                                  '${(g as Map)['title'] ?? ''}',
                                  style: const TextStyle(
                                    color: Color(0xFF00E5FF),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              for (final plRaw in (((g as Map)['plans'] as List?) ?? const [])) ...[
                                _planTile(ctx, plRaw as Map),
                              ],
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      );
    } catch (e) {
      _showToast('خطا در دریافت پلن‌ها', isError: true);
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Widget _planTile(BuildContext ctx, Map pl) {
    final title = '${pl['title'] ?? pl['plan_key']}';
    final price = '${pl['price_fmt'] ?? pl['price']} تومان';
    final vol = pl['vol'];
    final days = pl['days'];
    var sub = '';
    if (vol is num && vol > 0) {
      sub = '$vol GB';
    } else if (vol is num && vol <= 0) {
      sub = 'حجم نامحدود';
    }
    if (days is num && days > 0) {
      sub = sub.isEmpty ? '$days روز' : '$sub · $days روز';
    } else if (days is num && days <= 0) {
      sub = sub.isEmpty ? 'بدون انقضا' : '$sub · بدون انقضا';
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: const Color(0xFF0A0E1A),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            Navigator.pop(ctx);
            _createInvoiceAndPay('${pl['plan_key']}');
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                const Icon(Icons.shopping_bag_outlined, color: Color(0xFF00E5FF), size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13.5)),
                      if (sub.isNotEmpty)
                        Text(sub, style: const TextStyle(color: Colors.white54, fontSize: 11.5)),
                    ],
                  ),
                ),
                Text(price, style: const TextStyle(color: Color(0xFF00FFA3), fontWeight: FontWeight.bold, fontSize: 12.5)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _createInvoiceAndPay(String planKey, {String actionType = 'new'}) async {
    // مهمان / بدون حساب / کانفیگ شخصی: ورود یا ثبت‌نام (یک شرط واحد)
    if (savedUser == null ||
        savedPass == null ||
        _guestLocalSession ||
        _activeConfigSource == 'local_config') {
      if (_activeConfigSource == 'local_config' &&
          savedUser != null &&
          savedPass != null &&
          !_guestLocalSession) {
        _showToast('برای خرید، اول به سرورهای حساب jetvpn برگردید', isError: true);
        return;
      }
      await _promptAccountGate(
        message: actionType == 'renew'
            ? 'برای تمدید وارد حساب jetvpn شوید یا ثبت‌نام کنید.'
            : 'برای خرید این پلن وارد حساب jetvpn شوید یا ثبت‌نام کنید.',
      );
      return;
    }
    final u = savedUser;
    final pw = savedPass;
    if (u == null || pw == null) return;
    // قفل روی حساب فعال — تمدید/خرید فقط برای همین نام کاربری
    final lockedUser = u.trim();
    final lockedPass = pw;
    final lockedLabel = _activeSubscriptionLabel();
    if (actionType == 'renew' && mounted) {
      _showToast('تمدید برای «$lockedLabel»');
    }
    if (mounted) setState(() => isLoading = true);
    try {
      final res = await http
          .post(
            Uri.parse('https://majid6064.ir/api.php'),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: {
              'action': 'create_invoice',
              'username': lockedUser,
              'password': lockedPass,
              'plan_key': planKey,
              'action_type': actionType,
            },
          )
          .timeout(const Duration(seconds: 20));
      final data = json.decode(res.body);
      if (data['ok'] != true) {
        _showToast(data['msg']?.toString() ?? 'ساخت فاکتور ناموفق', isError: true);
        return;
      }
      final payUrl = '${data['pay_url'] ?? ''}';
      final price = '${data['price_fmt'] ?? data['price']}';
      final discNote = '${data['discount_note'] ?? ''}';
      final addNote = '${data['additional_note'] ?? ''}';
      final isAdd = data['is_additional_service'] == true;
      final isRenew = actionType == 'renew';
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) {
          return Directionality(
            textDirection: TextDirection.rtl,
            child: AlertDialog(
              backgroundColor: const Color(0xFF131B2E),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Text(isRenew ? 'تأیید تمدید «${_activeSubscriptionLabel()}»' : (isAdd ? 'سرویس اضافه' : 'فاکتور خرید آماده است'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              content: Text(
                (isRenew
                        ? 'این فاکتور فقط برای تمدید این اشتراک است:\n«${_activeSubscriptionLabel()}»\nنام کاربری: $u\n\nحجم/زمان باقی‌مانده طبق قوانین سرور حفظ می‌شود.\n\n'
                        : 'خرید برای حساب: $u\n\n') +
                    'مبلغ قابل پرداخت: $price تومان\n'
                    '${discNote.isNotEmpty ? "$discNote\n\n" : "\n"}'
                    '${addNote.isNotEmpty ? "$addNote\n\n" : ""}'
                    'در صفحه بعد کارت و مبلغ نمایش داده می‌شود.\n'
                    'مبلغ را دقیق واریز کنید تا پرداخت به‌صورت خودکار تأیید شود.',
                style: const TextStyle(color: Colors.white70, height: 1.45, fontSize: 13.5),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('بعداً', style: TextStyle(color: Colors.grey)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00E5FF),
                    foregroundColor: Colors.black,
                  ),
                  onPressed: () async {
                    Navigator.pop(ctx);
                    final tok = '${data['pay_token'] ?? ''}';
                    if (tok.length >= 16) {
                      await _savePendingPayToken(tok);
                    }
                    if (payUrl.isNotEmpty) {
                      var payLaunch = payUrl;
                      if (!payLaunch.contains('src=app')) {
                        payLaunch += payLaunch.contains('?') ? '&src=app' : '?src=app';
                      }
                      final uri = Uri.parse(payLaunch);
                      if (await canLaunchUrl(uri)) {
                        await launchUrl(uri, mode: LaunchMode.externalApplication);
                        // بعد از برگشت از مرورگر، lifecycle پولینگ را شروع می‌کند؛
                        // اینجا هم یک دور کوتاه در پس‌زمینه می‌گذاریم.
                        Future.delayed(const Duration(seconds: 2), () {
                          if (mounted && _pendingPayToken != null) {
                            _watchPaymentStatus(auto: true);
                          }
                        });
                      } else {
                        _showToast('نتوانست صفحه پرداخت را باز کند', isError: true);
                      }
                    } else {
                      _showToast('لینک پرداخت ساخته نشد', isError: true);
                    }
                  },
                  child: Text(isRenew ? 'تأیید و پرداخت تمدید' : 'رفتن به پرداخت'),
                ),
              ],
            ),
          );
        },
      );
    } catch (e) {
      _showToast('خطا در ساخت فاکتور', isError: true);
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> _fetchUserData(
    String username,
    String password, {
    bool isManualRefresh = false,
    bool silentBackground = false,
    bool doPingOnLoad = false,
  }) async {
    if (mounted) {
      setState(() {
        if (silentBackground) {
          isRefreshingServers = true;
        } else {
          isLoading = true;
        }
      });
    }
    try {
      String installId = '';
      try {
        installId = await _getOrCreateDeviceId();
      } catch (_) {}
      final qp = <String, String>{
        'username': username,
        'password': password,
        'app_version': appVersion,
        'version_code': '$appVersionCode',
        'channel': apkChannel,
        'os_name': Platform.operatingSystem,
        'os_version': Platform.operatingSystemVersion,
      };
      if (installId.length >= 8) {
        qp['install_id'] = installId;
      }
      final uri = Uri.parse('https://majid6064.ir/api.php').replace(queryParameters: qp);
      final res = await http.get(uri).timeout(const Duration(seconds: 12));
      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        if (data['ok'] == true) {
          final prefs = await SharedPreferences.getInstance();
          final leaveLocalSource = !silentBackground &&
              (_guestLocalSession || savedUser == null || _activeConfigSource == 'local_config');
          final preserveLocalServers = silentBackground && _activeConfigSource == 'local_config';
          if (leaveLocalSource) {
            await prefs.setBool('guest_local_session', false);
            await prefs.setString('active_config_source', 'jet_account');
            await prefs.remove('active_local_config_id');
          }
          await prefs.setString('saved_username', username);
          await prefs.setString('saved_password', password);
          await _upsertProfile(username, password);

          final List<dynamic> rawServers = (data['servers'] is List) ? (data['servers'] as List) : const [];
          final List<ServerModel> parsed = [];
          for (final s in rawServers) {
            try {
              if (s is Map) {
                parsed.add(ServerModel.fromJson(Map<String, dynamic>.from(s)));
              }
            } catch (_) {}
          }
          final restoreIdx = _indexOfSavedServerFromPrefs(parsed, prefs);

          try {
            await prefs.setString('cached_user_json', json.encode(data));
            await prefs.setString('cached_servers_json', json.encode(rawServers));
            await prefs.setString('cached_for_username', username);
          } catch (_) {}

          // اول UI را وارد کن تا اگر sync بعدی کند شد کاربر گیر نکند
          if (mounted) {
            setState(() {
              userData = Map<String, dynamic>.from(data as Map);
              savedUser = username;
              savedPass = password;
              if (leaveLocalSource) {
                _guestLocalSession = false;
                _activeConfigSource = 'jet_account';
                _activeLocalConfigId = null;
              }
              if (!preserveLocalServers) {
                serverList = parsed;
                selectedServerIndex =
                    parsed.isEmpty ? 0 : restoreIdx.clamp(0, parsed.length - 1);
              }
            });
          }

          // همگام‌سازی سرویس‌های فرعی در پس‌زمینه (خطایش ورود را بلاک نکند)
          unawaited(_syncAppServicesFromApi(username, password));

          if (parsed.isNotEmpty) {
            final idx = restoreIdx.clamp(0, parsed.length - 1);
            await _saveSelectedServer(parsed[idx], index: idx);
          }

          if (data['has_subscription'] == false || '${data['status']}' == 'no_subscription') {
            if (!silentBackground) {
              _showToast(data['msg']?.toString() ?? 'اشتراک فعالی روی این حساب نیست', isError: false);
            }
          } else if (isManualRefresh) {
            _showToast('سرورها بروزرسانی شدند', isError: false);
          }

          // ثبت کلاینت فقط وقتی اشتراک/پنل واقعی وجود دارد
          if (data['has_subscription'] != false && '${data['status']}' != 'no_subscription') {
            unawaited(_registerClientOnPanel(Map<String, dynamic>.from(data as Map)));
          }

          // پیام انقضا / اخطار نزدیک اتمام (ورود یا بروزرسانی)
          try {
            await _maybeShowSubscriptionAlert(
              Map<String, dynamic>.from(data as Map),
              fromManualRefresh: isManualRefresh,
            );
          } catch (_) {}

          // مرکز اعلان‌ها (بدون اثر روی VPN)
          unawaited(_fetchAppNotifications(silent: true));
          unawaited(_reportClientPresence());

          if (parsed.isNotEmpty) {
            // پینگ: دستی، یا اگر کاربر در تنظیمات روشن کرده باشد
            final shouldPing = isManualRefresh || doPingOnLoad || (!silentBackground && autoPingOnStart);
            if (shouldPing) {
              await _pingAllServers(
                allowFallbackSwitch: isManualRefresh && !preferLastServer,
              );
            } else if (preferLastServer) {
              await _preferLastServerOrFallback(allowFallbackSwitch: false);
            }
          }
        } else {
          if (!silentBackground) {
            _showToast(data['msg']?.toString() ?? 'نام کاربری یا رمز عبور اشتباه است', isError: true);
          }
        }
      } else {
        // 403/404 و ... قبلاً ساکت می‌ماند
        if (!silentBackground) {
          String msg = 'خطا در ورود (کد ${res.statusCode})';
          try {
            final data = json.decode(res.body);
            if (data is Map && data['msg'] != null) {
              msg = data['msg'].toString();
            }
          } catch (_) {}
          _showToast(msg, isError: true);
        }
      }
    } catch (e) {
      if (!silentBackground) {
        _showToast('خطا در اتصال به سرور', isError: true);
      }
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
          isRefreshingServers = false;
        });
      }
    }
  }

  /// پینگ خام TCP — فقط باز بودن پورت (سریع؛ ممکن است روی CDN سبز دروغین باشد)
  Future<int> _testTcpPing(String host, int port) async {
    if (host.isEmpty) return -2;
    final sw = Stopwatch()..start();
    try {
      final socket = await Socket.connect(
        host,
        port,
        timeout: const Duration(milliseconds: 1400),
      );
      socket.destroy();
      sw.stop();
      return sw.elapsedMilliseconds;
    } catch (_) {
      return -2;
    }
  }

  /// پینگ واقعی از هسته Xray (مثل Happ via-proxy / v2rayNG real delay)
  /// fail یا تایم‌اوت → -2 (ناموجود)
  Future<int> _testRealDelay(ServerModel s) async {
    try {
      final cfg = _prepareConfigForCore(s.config);
      if (cfg.isEmpty) return -2;
      final delay = await flutterV2ray
          .getServerDelay(
            config: cfg,
            url: 'https://www.gstatic.com/generate_204',
          )
          .timeout(const Duration(milliseconds: 4200));
      // هسته گاهی مقدار منفی یا خیلی بزرگ برای fail برمی‌گرداند
      if (delay < 0 || delay > 12000) return -2;
      return delay;
    } catch (_) {
      return -2;
    }
  }

  /// اجرای همزمان با سقف concurrency (سریع‌تر از یکی‌یکی)
  Future<void> _mapConcurrent<T>(
    List<T> items,
    int concurrency,
    Future<void> Function(T item) fn,
  ) async {
    if (items.isEmpty) return;
    final n = concurrency < 1 ? 1 : concurrency;
    var i = 0;
    Future<void> worker() async {
      while (true) {
        final idx = i++;
        if (idx >= items.length) break;
        await fn(items[idx]);
      }
    }

    await Future.wait(List.generate(n.clamp(1, items.length), (_) => worker()));
  }

  void _sortServersByPing({bool keepSelection = true}) {
    if (serverList.isEmpty) return;
    final selected = (keepSelection && selectedServerIndex >= 0 && selectedServerIndex < serverList.length)
        ? serverList[selectedServerIndex]
        : null;

    serverList.sort((a, b) {
      if (a.ping > 0 && b.ping > 0) return a.ping.compareTo(b.ping);
      if (a.ping > 0) return -1;
      if (b.ping > 0) return 1;
      if (a.ping == -1 && b.ping == -2) return -1;
      if (a.ping == -2 && b.ping == -1) return 1;
      return 0;
    });

    if (selected != null) {
      final newIdx = serverList.indexOf(selected);
      if (newIdx != -1) {
        selectedServerIndex = newIdx;
      }
      // اگر پیدا نشد ایندکس را عوض نکن به «بهترین پینگ» — بعداً _preferLastServerOrFallback تصمیم می‌گیرد
    }
  }

  /// روی آخرین سرور بمان.
  /// اگر [allowFallbackSwitch] true باشد و آخرین سرور تایم‌اوت بدهد، کم‌پینگ‌ترین زنده انتخاب می‌شود.
  Future<void> _preferLastServerOrFallback({bool allowFallbackSwitch = true}) async {
    if (serverList.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    var idx = _indexOfSavedServerFromPrefs(serverList, prefs);
    if (idx < 0 || idx >= serverList.length) {
      idx = selectedServerIndex.clamp(0, serverList.length - 1);
    }

    final preferred = serverList[idx];
    // همیشه ترجیح با آخرین سرور؛ مگر صریحاً مجاز به تعویض باشیم و تایم‌اوت باشد
    if (!allowFallbackSwitch || preferred.ping != -2) {
      if (mounted) {
        setState(() => selectedServerIndex = idx);
      }
      await _saveSelectedServer(preferred, index: idx);
      return;
    }

    int bestIdx = -1;
    int bestPing = 1 << 30;
    for (int i = 0; i < serverList.length; i++) {
      final p = serverList[i].ping;
      if (p > 0 && p < bestPing) {
        bestPing = p;
        bestIdx = i;
      }
    }
    if (bestIdx >= 0) {
      if (mounted) {
        setState(() => selectedServerIndex = bestIdx);
      }
      await _saveSelectedServer(serverList[bestIdx], index: bestIdx);
    } else {
      if (mounted) {
        setState(() => selectedServerIndex = idx);
      }
      await _saveSelectedServer(preferred, index: idx);
    }
  }

  Future<void> _pingAllServers({bool allowFallbackSwitch = true}) async {
    if (serverList.isEmpty || isPingingAll) return;
    final targets = List<ServerModel>.from(serverList);
    _connLog('ping started servers=${targets.length} mode=${connectionModeSmart ? 'smart' : 'manual'}');
    if (mounted) setState(() => isPingingAll = true);

    try {
      // مرحله ۱: TCP موازی سریع — قطع‌های واضح فوراً ناموجود می‌شوند.
      await Future.wait(targets.map((server) async {
        final value = await _testTcpPing(server.host, server.port);
        server.ping = value;
        if (mounted) setState(() {});
      }));
      if (!mounted) return;

      final tcpAlive = targets.where((server) => server.ping > 0).toList();
      _connLog('ping TCP complete alive=${tcpAlive.length}/${targets.length}');

      // مرحله ۲: سنجش تأخیر واقعی از هسته Xray برای سرورهای دارای TCP.
      if (tcpAlive.isNotEmpty) {
        await _mapConcurrent(tcpAlive, 4, (server) async {
          final value = await _testRealDelay(server);
          server.ping = value;
          if (mounted) setState(() {});
        });
      }
      if (!mounted) return;

      _sortServersByPing(keepSelection: true);
      try {
        await _preferLastServerOrFallback(allowFallbackSwitch: allowFallbackSwitch);
      } catch (e) {
        _connLog('ping selection persistence failed: $e');
      }

      final alive = serverList.where((server) => server.ping > 0).toList();
      final best = alive.isEmpty
          ? 'none'
          : '${alive.reduce((a, b) => a.ping <= b.ping ? a : b).name}';
      _connLog('ping finished alive=${alive.length}/${serverList.length} best=$best');
    } catch (e) {
      _connLog('ping failed: ${e.runtimeType}: $e');
      if (mounted) {
        _showToast('آزمون پینگ با خطا روبه‌رو شد؛ گزارش فنی را برای پشتیبانی ارسال کن', isError: true);
      }
    } finally {
      // حتی در صورت خطا، دکمه تست مجدد دوباره فعال شود.
      if (mounted) setState(() => isPingingAll = false);
      try {
        final tops = <Map<String, dynamic>>[];
        for (var i = 0; i < serverList.length && tops.length < 5; i++) {
          final s = serverList[i];
          if (s.ping > 0) {
            tops.add({'name': s.name, 'ping': s.ping});
          }
        }
        tops.sort((a, b) => (a['ping'] as int).compareTo(b['ping'] as int));
        unawaited(_aiLogEvent('ping_sample', extra: {
          'tops': tops.take(3).toList(),
          'count': serverList.length,
        }));
      } catch (_) {}
    }
  }

  Future<void> _checkActivePing() async {
    try {
      final delay = await flutterV2ray.getConnectedServerDelay();
      if (mounted) {
        setState(() {
          activePing = delay;
        });
      }
    } catch (_) {}
  }


  /// انتخاب بهترین سرور برای مود هوشمند (بعد از پینگ سریع+واقعی)
  Future<void> _selectSmartBestServer({int? excludeIndex}) async {
    if (serverList.isEmpty) return;
    int bestIdx = -1;
    int bestPing = 1 << 30;

    for (int i = 0; i < serverList.length; i++) {
      if (excludeIndex != null && i == excludeIndex) continue;
      final p = serverList[i].ping;
      if (p <= 0) continue;
      if (preferStability && p < 30) continue;
      if (p < bestPing) {
        bestPing = p;
        bestIdx = i;
      }
    }
    if (bestIdx < 0) {
      bestPing = 1 << 30;
      for (int i = 0; i < serverList.length; i++) {
        if (excludeIndex != null && i == excludeIndex) continue;
        final p = serverList[i].ping;
        if (p <= 0) continue;
        if (p < bestPing) {
          bestPing = p;
          bestIdx = i;
        }
      }
    }
    if (bestIdx < 0) {
      bestIdx = selectedServerIndex.clamp(0, serverList.length - 1);
    }
    if (mounted) {
      setState(() => selectedServerIndex = bestIdx);
    }
    await _saveSelectedServer(serverList[bestIdx], index: bestIdx);
  }


  void _stopHealthWatch() {
    _healthTimer?.cancel();
    _healthTimer = null;
    _healthFailCount = 0;
  }

  void _startHealthWatch({bool? slow}) {
    _healthTimer?.cancel();
    _healthTimer = null;
    _healthFailCount = 0;
    if (!connectionModeSmart || !_userWantsConnected) return;
    if (slow != null) _healthSlowMode = slow;
    // عادی ۸ث — بعد از شکست بازیابی ۳۰ث (فاز B)
    final period = _healthSlowMode ? 30 : 8;
    final firstDelay = _healthSlowMode ? 8 : 3;
    _healthTimer = Timer.periodic(Duration(seconds: period), (_) {
      _healthTick();
    });
    Future.delayed(Duration(seconds: firstDelay), () {
      if (mounted && _userWantsConnected && connectionModeSmart) _healthTick();
    });
  }

  /// آیا اینترنت خود گوشی (نه لزوماً تونل) زنده است؟
  Future<bool> _hasDeviceNetwork() async {
    for (final host in <String>['1.1.1.1', '8.8.8.8']) {
      try {
        final socket = await Socket.connect(
          host,
          host == '8.8.8.8' ? 53 : 443,
          timeout: const Duration(seconds: 2),
        );
        socket.destroy();
        return true;
      } catch (_) {}
    }
    return false;
  }

  bool _canAttemptRecovery() {
    final now = DateTime.now();
    if (_recoveryWindowStart == null ||
        now.difference(_recoveryWindowStart!).inMinutes >= _recoveryWindowMinutes) {
      _recoveryWindowStart = now;
      _recoveryAttemptsInWindow = 0;
    }
    return _recoveryAttemptsInWindow < _recoveryMaxPerWindow;
  }

  void _noteRecoveryAttempt() {
    final now = DateTime.now();
    if (_recoveryWindowStart == null ||
        now.difference(_recoveryWindowStart!).inMinutes >= _recoveryWindowMinutes) {
      _recoveryWindowStart = now;
      _recoveryAttemptsInWindow = 0;
    }
    _recoveryAttemptsInWindow++;
  }

  Future<void> _healthTick() async {
    if (!mounted || !connectionModeSmart || !_userWantsConnected) return;
    if (_isRecovering || isConnecting) return;
    if (_healthTickRunning) return;
    _healthTickRunning = true;
    try {
      // هسته قطع
      if (!_statusMeansConnected(v2rayStatus.state)) {
        final nativeStop = await _peekNativeUserStop();
        if (nativeStop) {
          await _disconnectSameAsMainButton(reason: 'health_notif');
          return;
        }
        if (!_userWantsConnected || _weInitiatedStop) return;

        if (_deviceNetworkDown) {
          final netOk = await _hasDeviceNetwork();
          if (netOk) {
            _deviceNetworkDown = false;
            _connLog('health network restored');
            _requestSmartRecovery('network_restored');
          }
          return;
        }

        final netOk = await _hasDeviceNetwork();
        if (!mounted || !_userWantsConnected) return;
        if (!netOk) {
          if (mounted) {
            setState(() {
              _deviceNetworkDown = true;
              _connectionVerified = false;
              isConnecting = false;
              activePing = -1;
            });
          }
          _connLog('health network down');
          if (!_healthSlowMode) _startHealthWatch(slow: true);
          return;
        }
        _connLog('health core down → recovery');
        _requestSmartRecovery('status_drop');
        return;
      }

      int delay = -1;
      try {
        delay = await flutterV2ray
            .getConnectedServerDelay()
            .timeout(const Duration(seconds: 4));
      } catch (_) {
        delay = -1;
      }
      if (!mounted || !_userWantsConnected || _isRecovering || _weInitiatedStop) return;

      if (delay >= 0 && delay <= 15000) {
        _healthFailCount = 0;
        _coreDeadCount = 0;
        if (mounted) {
          setState(() {
            activePing = delay;
            _deviceNetworkDown = false;
            if (!_connectionVerified) _connectionVerified = true;
          });
        }
        if (_healthSlowMode) {
          _healthSlowMode = false;
          _startHealthWatch(slow: false);
        }
        return;
      }

      // پینگ بد/منفی — اول نوتیف را چک کن (با reload)
      final nativeStop = await _peekNativeUserStop();
      if (nativeStop) {
        await _disconnectSameAsMainButton(reason: 'health_notif_flag');
        return;
      }

      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final coreStillUp = _statusMeansConnected(v2rayStatus.state);
      // اگر هسته هنوز CONNECTED است و فقط getConnectedServerDelay=-1 است (رایج بعد از resume)،
      // این را قطع واقعی حساب نکن — فقط در grace یا با آستانه بالاتر بازیابی کن.
      if (delay < 0 && coreStillUp) {
        if (nowMs < _resumeGraceUntilMs || nowMs < _backgroundGraceUntilMs) {
          _connLog('health d=-1 but CONNECTED — resume/bg grace');
          return;
        }
        // خارج از grace: خیلی محافظه‌کار — فقط هر چند تیک یک‌بار بشمار
        _healthFailCount++;
        _connLog('health soft-fail CONNECTED d=-1 $_healthFailCount/${_healthFailThreshold + 3}');
        if (_healthFailCount < _healthFailThreshold + 3) {
          return;
        }
      } else {
        _healthFailCount++;
        _connLog('health delay fail $_healthFailCount/$_healthFailThreshold d=$delay coreUp=$coreStillUp');
        if (mounted) setState(() => activePing = -1);

        if (delay < 0 && nowMs < _resumeGraceUntilMs) {
          _connLog('health grace after resume — skip recovery');
          if (_healthFailCount >= _healthFailThreshold) {
            _healthFailCount = _healthFailThreshold - 1;
          }
          return;
        }

        if (_healthFailCount < _healthFailThreshold) return;
      }

      _healthFailCount = 0;
      // دوباره پرچم نوتیف
      if (await _peekNativeUserStop()) {
        await _disconnectSameAsMainButton(reason: 'health_notif_before_recovery');
        return;
      }
      final netOk = await _hasDeviceNetwork();
      if (!mounted || !_userWantsConnected || _isRecovering) return;
      if (!netOk) {
        if (mounted) setState(() => _deviceNetworkDown = true);
        if (!_healthSlowMode) _startHealthWatch(slow: true);
        return;
      }
      if (mounted) {
        setState(() {
          _connectionVerified = false;
        });
      }
      _requestSmartRecovery('health_delay');
    } finally {
      _healthTickRunning = false;
    }
  }

  void _scheduleSmartRecovery(String reason) {
    if (!SmartRecoveryPolicy.hasActiveConnectionIntent(
      smartMode: connectionModeSmart,
      userWantsConnected: _userWantsConnected,
      userInitiatedStop: _weInitiatedStop,
    )) return;
    if (_isRecovering) return;
    // بازیابی فقط برای دلایل صریح و شناخته‌شده مجاز است.
    if (!SmartRecoveryPolicy.isReasonAllowed(reason)) {
      debugPrint('scheduleSmartRecovery blocked reason=$reason');
      return;
    }
    final now = DateTime.now();
    final minGap = SmartRecoveryPolicy.minimumGapSeconds(reason);
    if (_lastRecoveryAt != null &&
        now.difference(_lastRecoveryAt!).inSeconds < minGap) {
      return;
    }
    if (!_canAttemptRecovery()) {
      debugPrint('scheduleSmartRecovery blocked by window cap: $reason');
      // قصد کاربر را خاموش نکن؛ فقط پایش آهسته
      if (!_healthSlowMode) {
        _startHealthWatch(slow: true);
      }
      return;
    }
    debugPrint('scheduleSmartRecovery: $reason');
    _lastRecoveryAt = now;
    _noteRecoveryAttempt();
    _aiRecoveryStartedMs = DateTime.now().millisecondsSinceEpoch;
    _aiRecoveryReason = reason;
    unawaited(_aiLogEvent('link_drop', extra: {
      'reason': reason,
      'hour': DateTime.now().hour,
      'weekday': DateTime.now().weekday,
    }));
    Future.microtask(() => _runSmartRecovery(reason));
  }

  Future<void> _runSmartRecovery(String reason) async {
    if (!mounted || !connectionModeSmart || !_userWantsConnected || _weInitiatedStop) return;
    if (_isRecovering) return;
    final gen = ++_recoveryGen;
    _isRecovering = true;
    // ۳ ثانیه قطع‌های ناشی از stop خودمان را نادیده بگیر
    _recoveryOwnsStopUntilMs = DateTime.now().millisecondsSinceEpoch + 4000;
    _stopHealthWatch();
    if (mounted) {
      setState(() {
        isConnecting = true;
        _connectionVerified = false;
        _uiForceDisconnected = false;
      });
    }
    debugPrint('runSmartRecovery start: $reason');

    try {
      // اگر خود اینترنت گوشی قطع است بازیابی بی‌فایده است
      if (!await _hasDeviceNetwork()) {
        if (!mounted || gen != _recoveryGen) return;
        if (mounted) {
          setState(() {
            _isRecovering = false;
            isConnecting = false;
            _connectionVerified = false;
            _deviceNetworkDown = true;
            activePing = -1;
          });
        }
        // health watch را برگردان تا با برگشت شبکه دوباره تلاش کند
        _startHealthWatch(slow: true);
        return;
      }
      if (mounted) setState(() => _deviceNetworkDown = false);

      // ۱) تلاش مجدد همان سرور
      try {
        _recoveryOwnsStopUntilMs = DateTime.now().millisecondsSinceEpoch + 4000;
      await flutterV2ray.stopV2Ray();
      } catch (_) {}
      await Future.delayed(const Duration(milliseconds: 400));
      if (!mounted || gen != _recoveryGen || !_userWantsConnected) return;

      var ok = await _startCoreOnIndex(
        selectedServerIndex.clamp(0, serverList.length - 1),
        recoveryGen: gen,
      );
      if (ok && await _waitUntilVerified(gen, seconds: 10)) {
        debugPrint('recovery: same server ok');
        return;
      }

      // ۲) پینگ و سوییچ به سرور بعدی
      if (!mounted || gen != _recoveryGen || !_userWantsConnected) return;
      final prevIdx = selectedServerIndex;
      await _pingAllServers(allowFallbackSwitch: true);
      if (!mounted || gen != _recoveryGen || !_userWantsConnected) return;
      await _selectSmartBestServer();
      // اگر همان قبلی بود، دومین بهترین
      if (selectedServerIndex == prevIdx && serverList.length > 1) {
        await _selectSmartBestServer(excludeIndex: prevIdx);
      }
      try {
        _recoveryOwnsStopUntilMs = DateTime.now().millisecondsSinceEpoch + 4000;
      await flutterV2ray.stopV2Ray();
      } catch (_) {}
      await Future.delayed(const Duration(milliseconds: 300));
      ok = await _startCoreOnIndex(
        selectedServerIndex.clamp(0, serverList.length - 1),
        recoveryGen: gen,
      );
      if (ok && await _waitUntilVerified(gen, seconds: 10)) {
        debugPrint('recovery: failover ok');
        return;
      }

      // ۳) رفرش اشتراک فقط برای منبع حساب JET
      if (!mounted || gen != _recoveryGen || !_userWantsConnected) return;
      if (_activeConfigSource != 'local_config' && savedUser != null && savedPass != null) {
        await _fetchUserData(
          savedUser!,
          savedPass!,
          silentBackground: true,
          doPingOnLoad: false,
        );
        if (!mounted || gen != _recoveryGen || !_userWantsConnected) return;
        await _pingAllServers(allowFallbackSwitch: true);
        await _selectSmartBestServer();
        try {
          _recoveryOwnsStopUntilMs = DateTime.now().millisecondsSinceEpoch + 4000;
      await flutterV2ray.stopV2Ray();
        } catch (_) {}
        await Future.delayed(const Duration(milliseconds: 300));
        ok = await _startCoreOnIndex(
          selectedServerIndex.clamp(0, serverList.length - 1),
          recoveryGen: gen,
        );
        if (ok && await _waitUntilVerified(gen, seconds: 12)) {
          debugPrint('recovery: after refresh ok');
          return;
        }
      }

      // فاز B: قصد کاربر را خاموش نکن — پایش آهسته و تلاش بعدی در سقف پنجره
      if (!mounted || gen != _recoveryGen) return;
      if (mounted) {
        setState(() {
          _isRecovering = false;
          isConnecting = false;
          _connectionVerified = false;
          _uiForceDisconnected = true;
          activePing = -1;
        });
      }
      try {
        final started = _aiRecoveryStartedMs;
        final ms = (started != null)
            ? (DateTime.now().millisecondsSinceEpoch - started)
            : null;
        unawaited(_aiLogEvent('recovery_fail', extra: {
          'reason': _aiRecoveryReason ?? '',
          if (ms != null) 'down_ms': ms,
          'hour': DateTime.now().hour,
          'weekday': DateTime.now().weekday,
        }));
        _aiRecoveryStartedMs = null;
        _aiRecoveryReason = null;
      } catch (_) {}
      if (_userWantsConnected) {
        _startHealthWatch(slow: true);
        if (_canAttemptRecovery()) {
          _showToast('در حال تلاش مجدد برای اتصال پایدار…');
        } else {
          _showToast('اتصال پایدار نشد — کمی بعد دوباره خودکار تلاش می‌شود');
        }
      }
    } catch (e) {
      debugPrint('recovery error: $e');
      if (mounted && gen == _recoveryGen) {
        setState(() {
          _isRecovering = false;
          isConnecting = false;
        });
        if (_userWantsConnected && connectionModeSmart) {
          _startHealthWatch(slow: true);
        }
      }
    } finally {
      if (gen == _recoveryGen && mounted && !_connectionVerified) {
        // اگر وسط verify هستیم isRecovering را verify تمام می‌کند
      }
    }
  }

  Future<bool> _waitUntilVerified(int gen, {int seconds = 10}) async {
    final steps = seconds * 2;
    for (var i = 0; i < steps; i++) {
      if (!mounted || gen != _recoveryGen || !_userWantsConnected) return false;
      if (_connectionVerified && _statusMeansConnected(v2rayStatus.state)) {
        if (mounted) {
          setState(() => _isRecovering = false);
        }
        try {
          final started = _aiRecoveryStartedMs;
          final ms = (started != null)
              ? (DateTime.now().millisecondsSinceEpoch - started)
              : null;
          unawaited(_aiLogEvent('recovery_ok', extra: {
            'reason': _aiRecoveryReason ?? '',
            if (ms != null) 'down_ms': ms,
            'hour': DateTime.now().hour,
            'weekday': DateTime.now().weekday,
          }));
          _aiRecoveryStartedMs = null;
          _aiRecoveryReason = null;
        } catch (_) {}
        // بازیابی موفق → پایش سلامت عادی دوباره روشن
        if (connectionModeSmart && _userWantsConnected) {
          _startHealthWatch(slow: false);
        }
        return true;
      }
      await Future.delayed(const Duration(milliseconds: 500));
    }
    return false;
  }

  /// فقط استارت هسته روی ایندکس (بدون پینگ مجدد)
  Future<bool> _startCoreOnIndex(int index, {required int recoveryGen}) async {
    if (serverList.isEmpty || index < 0 || index >= serverList.length) return false;
    if (!mounted || recoveryGen != _recoveryGen || !_userWantsConnected) return false;
    if (tunnelMode == 'selected' && selectedVpnPackages.isEmpty) {
      if (mounted) _showToast('در حالت «انتخاب من» حداقل یک اپ را تیک بزن');
      return false;
    }
    final target = serverList[index];
    try {
      final bool permissionGranted = await flutterV2ray.requestPermission();
      if (!permissionGranted) return false;
      final configString = _prepareConfigForCore(target.config);
      if (configString.isEmpty) return false;
      if (mounted) {
        setState(() {
          selectedServerIndex = index;
          isConnecting = true;
          _uiForceDisconnected = false;
          _connectionVerified = false;
        });
      }
      if (recoveryGen != _recoveryGen || !_userWantsConnected || _weInitiatedStop) {
        return false;
      }
      await flutterV2ray.startV2Ray(
        remark: target.name,
        config: configString,
        blockedApps: await _blockedAppsForConnect(),
        proxyOnly: false,
        notificationDisconnectButtonName: 'قطع اتصال',
      );
      // اگر وسط استارت کاربر از نوتیف قطع کرد
      if (recoveryGen != _recoveryGen || !_userWantsConnected || _weInitiatedStop) {
        try {
          _recoveryOwnsStopUntilMs = DateTime.now().millisecondsSinceEpoch + 4000;
      await flutterV2ray.stopV2Ray();
        } catch (_) {}
        return false;
      }
      final nativeAfter = await _peekNativeUserStop();
      if (nativeAfter || !_userWantsConnected) {
        _applyUserDisconnect(reason: 'start_core_native');
        try {
          _recoveryOwnsStopUntilMs = DateTime.now().millisecondsSinceEpoch + 4000;
      await flutterV2ray.stopV2Ray();
        } catch (_) {}
        return false;
      }
      await _saveSelectedServer(target, index: index);
      return true;
    } catch (e) {
      debugPrint('startCoreOnIndex error: $e');
      return false;
    }
  }

  Future<void> _toggleConnect() async {
    // اگر UI وصل است یا هسته هنوز CONNECTED / در حال اتصال است → قطع کن
    final coreStillUp = _statusMeansConnected(v2rayStatus.state);
    if (_isVpnConnected || coreStillUp || isConnecting || _isRecovering) {
      // مسیر واحد — با نوتیفیکیشن یکی است
      await _disconnectSameAsMainButton(reason: 'toggle_button');
      return;
    }

    final myConnectGen = ++_connectGen;
    _userWantsConnected = true;
    // ignore: unawaited_futures
    _persistWantConnected(true);
      _connLog('intent=true');
    _weInitiatedStop = false;
    _isRecovering = false;
    _startNativeStopPoll();
    // پرچم نوتیف قدیمی را پاک کن تا اتصال جدید را خراب نکند
    try {
      final p = await SharedPreferences.getInstance();
      await p.remove('v2ray_user_stop');
      await p.remove('flutter.v2ray_user_stop');
    } catch (_) {}
    _stopHealthWatch();

    // مود هوشمند: پینگ → اگر زنده نبود رفرش اشتراک → پینگ دوباره → اتصال
    if (connectionModeSmart) {
      if (mounted) {
        setState(() {
          isConnecting = true;
          _uiForceDisconnected = false;
          _connectionVerified = false;
        });
      }
      try {
        // اگر لیست خالی است اول رفرش کن
        if (serverList.isEmpty && _activeConfigSource != 'local_config' && savedUser != null && savedPass != null) {
          await _fetchUserData(
            savedUser!,
            savedPass!,
            silentBackground: true,
            doPingOnLoad: false,
          );
        }
        // کاربر وسط پینگ/رفرش قطع زده؟
        if (!mounted || !_userWantsConnected || myConnectGen != _connectGen) {
          return;
        }

        if (serverList.isNotEmpty) {
          await _pingAllServers(allowFallbackSwitch: true);
          if (!mounted || !_userWantsConnected || myConnectGen != _connectGen) {
            return;
          }
          await _selectSmartBestServer();
        }

        if (!mounted || !_userWantsConnected || myConnectGen != _connectGen) {
          return;
        }
        var hasAlive = serverList.any((s) => s.ping > 0);

        // هیچ سرور زنده‌ای نیست → یک‌بار بروزرسانی اشتراک و تلاش مجدد
        if (!hasAlive && _activeConfigSource != 'local_config' && savedUser != null && savedPass != null) {
          debugPrint('smart connect: no alive servers → refresh subscription');
          await _fetchUserData(
            savedUser!,
            savedPass!,
            silentBackground: true,
            doPingOnLoad: false,
          );
          if (!mounted || !_userWantsConnected || myConnectGen != _connectGen) {
            return;
          }
          if (serverList.isNotEmpty) {
            await _pingAllServers(allowFallbackSwitch: true);
            if (!mounted || !_userWantsConnected || myConnectGen != _connectGen) {
              return;
            }
            await _selectSmartBestServer();
          }
          hasAlive = serverList.any((s) => s.ping > 0);
        }

        if (!hasAlive) {
          if (!_userWantsConnected || myConnectGen != _connectGen) return;
          _showToast(
            serverList.isEmpty
                ? 'لیست سرور خالی است — از ربات وارد شو یا پشتیبانی'
                : 'بعد از بروزرسانی هم سرور زنده‌ای پیدا نشد',
          );
          if (mounted) {
            setState(() {
              isConnecting = false;
              _connectionVerified = false;
              _uiForceDisconnected = true;
            });
          }
          _userWantsConnected = false;
          return;
        }
      } catch (e) {
        debugPrint('smart pre-connect error: $e');
        if (!_userWantsConnected || myConnectGen != _connectGen) return;
      }
    } else if (serverList.isEmpty) {
      _showToast('هیچ سروری در لیست وجود ندارد — یک‌بار بروزرسانی کن');
      _userWantsConnected = false;
      return;
    }

    // قبل از استارت هسته دوباره چک لغو
    if (!mounted || !_userWantsConnected || myConnectGen != _connectGen) {
      return;
    }
    if (serverList.isEmpty) {
      _userWantsConnected = false;
      if (mounted) {
        setState(() {
          isConnecting = false;
          _uiForceDisconnected = true;
        });
      }
      return;
    }

    final target = serverList[selectedServerIndex.clamp(0, serverList.length - 1)];
    if (target.ping == -2) {
      _showToast('این سرور ناموجود است — در حال تلاش…');
    }

    if (mounted) {
      setState(() {
        isConnecting = true;
        _uiForceDisconnected = false;
        _connectionVerified = false;
      });
    }

    try {
      final bool permissionGranted = await flutterV2ray.requestPermission();
      if (!mounted || !_userWantsConnected || myConnectGen != _connectGen) {
        return;
      }
      if (!permissionGranted) {
        _showToast('مجوز اتصال VPN تایید نشد');
        _userWantsConnected = false;
        if (mounted) {
          setState(() {
            isConnecting = false;
            _connectionVerified = false;
            _uiForceDisconnected = true;
          });
        }
        return;
      }

      final configString = _prepareConfigForCore(target.config);

      if (configString.isEmpty) {
        _showToast('کانفیگ سرور خالی است — بروزرسانی کن');
        _userWantsConnected = false;
        if (mounted) {
          setState(() {
            isConnecting = false;
            _connectionVerified = false;
            _uiForceDisconnected = true;
          });
        }
        return;
      }

      if (!_userWantsConnected || myConnectGen != _connectGen) return;

      final blocked = await _blockedAppsForConnect();
      if (!mounted || !_userWantsConnected || myConnectGen != _connectGen) {
        return;
      }

      await flutterV2ray.startV2Ray(
        remark: target.name,
        config: configString,
        blockedApps: blocked,
        proxyOnly: false,
        notificationDisconnectButtonName: 'قطع اتصال',
      );
      if (!_userWantsConnected || myConnectGen != _connectGen) {
        // کاربر وسط استارت قطع کرده — هسته را خاموش کن
        try {
          await flutterV2ray.stopV2Ray();
        } catch (_) {}
        return;
      }
      await _saveSelectedServer(target);
      // تأیید واقعی در onStatusChanged → _verifyLiveConnection
      // اگر هسته اصلاً CONNECTED نداد، بعد از چند ثانیه قطع کن
      Future.delayed(const Duration(seconds: 8), () {
        if (!mounted) return;
        if (myConnectGen != _connectGen) return;
        if (_isRecovering) return; // بازیابی خودش مدیریت می‌کند
        if (isConnecting && !_connectionVerified && !_uiForceDisconnected && _userWantsConnected) {
          _verifyGen++;
          if (connectionModeSmart) {
            _scheduleSmartRecovery('connect_timeout');
          } else {
            flutterV2ray.stopV2Ray().catchError((_) {});
            setState(() {
              isConnecting = false;
              _connectionVerified = false;
              _uiForceDisconnected = true;
            });
            _userWantsConnected = false;
            _showToast('زمان اتصال تمام شد — سرور دیگری را امتحان کن');
            unawaited(_aiLogEvent('connect_timeout'));
          }
        }
      });
    } catch (e) {
      debugPrint('startV2Ray error: $e');
      if (!_userWantsConnected || myConnectGen != _connectGen) return;
      _showToast('خطا در اتصال — هسته یا کانفیگ');
      unawaited(_aiLogEvent('connect_fail', extra: {'reason': 'core'}));
      try {
        await flutterV2ray.stopV2Ray();
      } catch (_) {}
      if (mounted) {
        setState(() {
          isConnecting = false;
          _connectionVerified = false;
          _uiForceDisconnected = true;
        });
      }
      _userWantsConnected = false;
    }
  }

  void _openServerPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF131B2E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('سرورهای هوشمند', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Colors.white)),
                        Row(
                          children: [
                            TextButton.icon(
                              onPressed: () {
                                _sortServersByPing();
                                setSheetState(() {});
                              },
                              icon: const Icon(Icons.flash_on_rounded, size: 16, color: Colors.amberAccent),
                              label: const Text('مرتب‌سازی پینگ', style: TextStyle(color: Colors.amberAccent, fontSize: 11.5, fontWeight: FontWeight.bold)),
                            ),
                            TextButton.icon(
                              onPressed: isPingingAll
                                  ? null
                                  : () async {
                                      await _pingAllServers();
                                      setSheetState(() {});
                                    },
                              icon: isPingingAll
                                  ? const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.cyanAccent))
                                  : const Icon(Icons.refresh, size: 16, color: Colors.cyanAccent),
                              label: const Text('تست مجدد', style: TextStyle(color: Colors.cyanAccent, fontSize: 11.5)),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const Divider(color: Colors.white10),
                    Expanded(
                      child: ListView.separated(
                        itemCount: serverList.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (ctx, i) {
                          final s = serverList[i];
                          final isSel = i == selectedServerIndex;

                          Color pingColor = Colors.grey;
                          String pingText = '---';
                          if (s.ping > 0) {
                            if (s.ping <= 800) {
                              pingColor = const Color(0xFF00FFA3);
                            } else {
                              pingColor = Colors.orangeAccent;
                            }
                            pingText = '${s.ping} ms';
                          } else if (s.ping == -2) {
                            // مثل Happ: سرور در دسترس نیست / قطع
                            pingColor = Colors.redAccent;
                            pingText = 'ناموجود';
                          }

                          return InkWell(
                            onTap: () {
                              setState(() {
                                selectedServerIndex = i;
                              });
                              _saveSelectedServer(serverList[i]);
                              Navigator.pop(ctx);
                              if (_isVpnConnected) {
                                _toggleConnect().then((_) => _toggleConnect());
                              }
                            },
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: isSel ? const Color(0xFF00E5FF).withOpacity(0.12) : const Color(0xFF0A0E1A),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isSel ? const Color(0xFF00E5FF) : Colors.white.withOpacity(0.05),
                                  width: 1.5,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.dns_rounded, size: 20, color: isSel ? const Color(0xFF00E5FF) : Colors.grey),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(s.name, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: isSel ? const Color(0xFF00E5FF) : Colors.white)),
                                        Text('${s.protocol} | پورت ${s.port}', style: const TextStyle(fontSize: 10.5, color: Colors.grey)),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: pingColor.withOpacity(0.15),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(pingText, style: TextStyle(color: pingColor, fontSize: 11, fontWeight: FontWeight.bold)),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildNeonIpPill() {
    final isConnected = _isVpnConnected;
    final t = ui;
    final glowColor = isConnected ? t.success : t.accent;
    final statusText = isConnecting
        ? 'در حال اتصال'
        : (isConnected ? 'محافظت‌شده' : 'قطع');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: isJetTheme
          ? _dashCardDeco(borderColor: glowColor, radius: 16)
          : BoxDecoration(
              color: t.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: glowColor.withOpacity(0.38), width: 1.15),
              boxShadow: [
                BoxShadow(
                  color: glowColor.withOpacity(isConnected ? 0.22 : 0.10),
                  blurRadius: 10,
                  spreadRadius: 0.5,
                ),
              ],
            ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: glowColor.withOpacity(0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              isConnected ? Icons.shield_rounded : Icons.shield_outlined,
              size: 16,
              color: glowColor,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'وضعیت VPN · $statusText',
                  style: TextStyle(
                    color: glowColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isConnected ? 'IP خروجی: $currentIpAddress' : 'IP فعلی: $currentIpAddress',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontWeight: FontWeight.w700,
                    fontSize: 11.5,
                    letterSpacing: 0.3,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// کارت وضعیت اشتراک + نوار مصرف (ترافیک جلسه کنار دکمه اتصال است)
  Widget _buildSubscriptionOverviewCard() {
    final t = ui;
    if (_activeConfigSource == 'local_config') {
      String profileName = 'کانفیگ شخصی';
      for (final item in _localConfigs) {
        if ('${item['id']}' == _activeLocalConfigId) {
          final name = '${item['name'] ?? ''}'.trim();
          if (name.isNotEmpty) profileName = name;
          break;
        }
      }
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: t.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFA78BFA).withOpacity(0.35)),
        ),
        child: Row(
          children: [
            const Icon(Icons.folder_shared_rounded, color: Color(0xFFA78BFA), size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(profileName, style: TextStyle(color: t.text, fontWeight: FontWeight.w800, fontSize: 13)),
                  const SizedBox(height: 3),
                  Text(
                    'پروفایل محلی · ${serverList.length} سرور آماده اتصال',
                    style: TextStyle(color: t.muted, fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }
    final jet = isJetTheme;
    final data = userData;
    final remainingRaw = data?['remaining_gb'];
    final displayRaw = data?['display_total_gb'];
    final cycleRaw = data?['volume_cycle_gb'];
    final planRaw = data?['plan_volume_gb'] ?? data?['last_renew_gb'];
    final usedPctRaw = data?['used_cycle_percent'];
    final cycleKnownFlag = data?['cycle_known'] == true ||
        data?['cycle_known'] == 1 ||
        data?['cycle_known'] == '1';
    final remaining = remainingRaw is num ? remainingRaw.toDouble() : double.tryParse('$remainingRaw');
    final displayVol = displayRaw is num ? displayRaw.toDouble() : double.tryParse('$displayRaw');
    final cycleVol = cycleRaw is num ? cycleRaw.toDouble() : double.tryParse('$cycleRaw');
    final planVol = planRaw is num ? planRaw.toDouble() : double.tryParse('$planRaw');
    final usedPctServer = usedPctRaw is num
        ? usedPctRaw.toDouble()
        : double.tryParse('$usedPctRaw');
    // فقط با تأیید صریح سرور (cycle_known) — بدون حدس کلاینت و بدون total پنل
    double? denom;
    if (cycleKnownFlag) {
      if (displayVol != null && displayVol > 0) {
        denom = displayVol;
      } else if (cycleVol != null && cycleVol > 0) {
        denom = cycleVol;
      }
    }
    final hasServerPct = cycleKnownFlag && usedPctServer != null;
    final canShowProgress = _hasActiveSubscription() &&
        (hasServerPct || (denom != null && remaining != null && denom > 0));
    double progress = 0.0;
    if (hasServerPct) {
      progress = (1.0 - (usedPctServer! / 100.0)).clamp(0.0, 1.0);
    } else if (denom != null && remaining != null && denom > 0) {
      progress = (remaining / denom).clamp(0.0, 1.0);
    }

    Widget detail(String label, String value, IconData icon, Color color) {
      // فقط مقدار ∞ می‌شود؛ آیکون و برچسب (باقی‌مانده/کل حجم/اعتبار) ثابت می‌مانند
      final isInf = value.trim() == '∞' || value.contains('نامحدود');
      final shown = isInf ? '∞' : value;
      return Expanded(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: isInf ? const Color(0xFFA78BFA) : color, size: 16),
            const SizedBox(height: 3),
            Text(
              shown,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: isInf ? const Color(0xFFC4B5FD) : Colors.white,
                fontSize: isInf ? 16 : 11.5,
                fontWeight: FontWeight.w900,
                height: 1.0,
                shadows: isInf
                    ? const [Shadow(color: Color(0xAA8B5CF6), blurRadius: 8)]
                    : null,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: t.muted, fontSize: 9),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: jet ? 10 : 11),
      decoration: jet
          ? _dashCardDeco(borderColor: t.accent, radius: 18)
          : BoxDecoration(
              color: t.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: t.accent.withOpacity(0.2)),
            ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(Icons.shield_outlined, size: 15, color: t.accent),
              const SizedBox(width: 6),
              Text('وضعیت اشتراک', style: TextStyle(color: t.text, fontSize: 11.5, fontWeight: FontWeight.bold)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: (_hasActiveSubscription() ? t.success : Colors.orangeAccent).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _hasActiveSubscription() ? 'فعال' : 'نیازمند تمدید',
                  style: TextStyle(
                    color: _hasActiveSubscription() ? t.success : Colors.orangeAccent,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              detail('باقی‌مانده', _getDisplayRemaining(), Icons.pie_chart_outline_rounded, t.success),
              Container(width: 1, height: 32, color: Colors.white12),
              detail(
                (cycleKnownFlag ? 'حجم دوره' : 'کل حجم'),
                _getDisplayTotal(),
                Icons.data_usage_rounded,
                t.accent,
              ),
              Container(width: 1, height: 32, color: Colors.white12),
              detail('اعتبار', _getDisplayExpire(), Icons.schedule_rounded, Colors.amberAccent),
            ],
          ),
          if (canShowProgress) ...[
            const SizedBox(height: 9),
            Row(
              children: [
                Text('مصرف‌شده', style: TextStyle(color: t.muted, fontSize: 9)),
                const Spacer(),
                Text(
                  '${((1 - progress) * 100).round()}٪',
                  style: TextStyle(color: t.accent, fontSize: 9.5, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: LinearProgressIndicator(
                value: (1 - progress).clamp(0.0, 1.0),
                minHeight: 5,
                backgroundColor: Colors.white.withOpacity(0.08),
                valueColor: AlwaysStoppedAnimation<Color>(t.accent),
              ),
            ),
          ],
          // ترافیک جلسه کنار دکمه اتصال نمایش داده می‌شود
        ],
      ),
    );
  }

  /// کاشی CTA برجسته — گرادیان توپر برای دیده شدن بدون شلوغی
  Widget _buildDashboardActionTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    VoidCallback? onTap,
    bool filled = true,
  }) {
    final t = ui;
    final Color fg = filled ? const Color(0xFF0A0E1A) : color;
    // فاز B: ظاهر شیشه‌ای ملایم بدون تغییر منطق
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: filled
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color.lerp(color, Colors.white, 0.18)!,
                      color.withOpacity(0.90),
                      Color.lerp(color, const Color(0xFF0B1020), 0.35)!,
                    ],
                    stops: const [0.0, 0.48, 1.0],
                  )
                : LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withOpacity(0.12),
                      const Color(0xFF121A32).withOpacity(0.75),
                      Colors.white.withOpacity(0.04),
                    ],
                  ),
            border: Border.all(
              color: color.withOpacity(filled ? 0.70 : 0.45),
              width: 1.25,
            ),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(filled ? 0.38 : 0.16),
                blurRadius: filled ? 20 : 12,
                offset: const Offset(0, 6),
              ),
              BoxShadow(
                color: const Color(0xFF8B5CF6).withOpacity(0.10),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: filled ? Colors.black.withOpacity(0.18) : color.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(icon, color: filled ? Colors.white : color, size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: filled ? Colors.white : t.text,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: filled ? Colors.white.withOpacity(0.82) : t.muted,
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 12,
                  color: filled ? Colors.white70 : color.withOpacity(0.7),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }


  Future<void> _showAddProfileDialog() async {
    final uCtrl = TextEditingController();
    final pCtrl = TextEditingController();
    var obscure = true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: StatefulBuilder(
            builder: (ctx, setLocal) {
              return AlertDialog(
                backgroundColor: const Color(0xFF1A2332),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                title: const Text('افزودن اشتراک', style: TextStyle(color: Colors.white, fontSize: 16)),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: uCtrl,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'نام کاربری',
                        labelStyle: TextStyle(color: Colors.white54),
                      ),
                    ),
                    TextField(
                      controller: pCtrl,
                      obscureText: obscure,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: 'رمز عبور',
                        labelStyle: const TextStyle(color: Colors.white54),
                        suffixIcon: IconButton(
                          icon: Icon(obscure ? Icons.visibility_off : Icons.visibility, color: Colors.grey),
                          onPressed: () => setLocal(() => obscure = !obscure),
                        ),
                      ),
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('انصراف', style: TextStyle(color: Colors.redAccent)),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('افزودن', style: TextStyle(color: Color(0xFF00E5FF))),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
    if (ok != true) return;
    final u = uCtrl.text.trim();
    final pw = pCtrl.text.trim();
    if (u.isEmpty || pw.isEmpty) {
      _showToast('نام کاربری و رمز را وارد کن');
      return;
    }
    await _activateProfile(u, pw, fetch: true);
    if (mounted && userData != null) {
      _showToast('اشتراک اضافه شد', isError: false);
    }
  }

  Future<void> _showProfilesSheet() async {
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF131B2E),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const Text(
                    'اشتراک‌های من',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'برای تعویض، روی هر اشتراک بزن',
                    style: TextStyle(color: Colors.white38, fontSize: 11),
                  ),
                  const SizedBox(height: 12),
                  if (profiles.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Text('هنوز اشتراکی ذخیره نشده', style: TextStyle(color: Colors.white54)),
                    )
                  else
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.of(ctx).size.height * 0.45,
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: profiles.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          final pr = profiles[i];
                          final u = pr['username'] ?? '';
                          final label = pr['label'] ?? u;
                          final active = u == savedUser;
                          return Material(
                            color: active
                                ? const Color(0xFF00E5FF).withOpacity(0.12)
                                : const Color(0xFF0D1424),
                            borderRadius: BorderRadius.circular(14),
                            child: ListTile(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                                side: BorderSide(
                                  color: active ? const Color(0xFF00E5FF) : Colors.white10,
                                ),
                              ),
                              leading: Icon(
                                active
                                    ? Icons.check_circle_rounded
                                    : Icons.person_outline_rounded,
                                color: active ? const Color(0xFF00E5FF) : Colors.white54,
                              ),
                              title: Text(
                                label,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                              subtitle: Text(
                                u,
                                style: const TextStyle(color: Colors.white38, fontSize: 11),
                              ),
                              trailing: IconButton(
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: Colors.redAccent,
                                  size: 20,
                                ),
                                onPressed: () async {
                                  Navigator.pop(ctx);
                                  await _deleteProfile(u);
                                  if (mounted) {
                                    _showToast('اشتراک از این دستگاه حذف شد', isError: false);
                                  }
                                },
                              ),
                              onTap: () async {
                                Navigator.pop(ctx);
                                if (active) return;
                                await _activateProfile(
                                  u,
                                  pr['password'] ?? '',
                                  fetch: true,
                                );
                                if (mounted) {
                                  if (userData != null && savedUser == u) {
                                    _showToast('اشتراک فعال شد', isError: false);
                                  } else {
                                    _showToast('ورود این اشتراک ناموفق بود — رمز یا ارتباط را بررسی کنید', isError: true);
                                  }
                                }
                              },
                            ),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF00E5FF),
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _showAddProfileDialog();
                      },
                      icon: const Icon(Icons.add_rounded),
                      label: const Text(
                        'افزودن اشتراک',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _sectionLabel(String text) {
    return Padding(
      padding: EdgeInsets.only(right: 4, bottom: isJetTheme ? 3 : 6, top: isJetTheme ? 0 : 2),
      child: Align(
        alignment: Alignment.centerRight,
        child: Text(
          text,
          style: TextStyle(
            color: Colors.white54,
            fontSize: isJetTheme ? 10.5 : 11.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildConnectionModeSwitch() {
    Widget side({
      required String label,
      required IconData icon,
      required bool selected,
      required Color color,
      required VoidCallback onTap,
    }) {
      return Expanded(
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: EdgeInsets.symmetric(vertical: isJetTheme ? 7 : 9),
            decoration: BoxDecoration(
              gradient: selected && isJetTheme
                  ? LinearGradient(colors: [color.withOpacity(0.6), color.withOpacity(0.22)])
                  : null,
              color: selected
                  ? (isJetTheme ? null : color.withOpacity(0.22))
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? color : Colors.transparent,
                width: selected && isJetTheme ? 1.6 : 1.2,
              ),
              // بدون سایه نئون — چشم‌نوازتر
            ),
            child: Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 15, color: selected ? color : Colors.grey),
                  const SizedBox(width: 5),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: selected ? Colors.white : Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionLabel('نحوه اتصال'),
        Container(
          padding: const EdgeInsets.all(3),
          decoration: _dashCardDeco(borderColor: ui.accent, radius: 14),
          child: Row(
            children: [
              side(
                label: 'هوشمند',
                icon: Icons.auto_awesome_rounded,
                selected: connectionModeSmart,
                color: ui.accent,
                onTap: () async {
                  if (connectionModeSmart) return;
                  await _saveConnectionMode(smart: true);
                  if (mounted) {
                    _showToast('نحوه اتصال: هوشمند', isError: false);
                  }
                },
              ),
              const SizedBox(width: 4),
              side(
                label: 'دستی',
                icon: Icons.tune_rounded,
                selected: !connectionModeSmart,
                color: const Color(0xFFFFD54F),
                onTap: () async {
                  if (!connectionModeSmart) return;
                  if (_isRecovering) {
                    _recoveryGen++;
                    _isRecovering = false;
                  }
                  if (!_isVpnConnected) {
                    _userWantsConnected = false;
                    _stopHealthWatch();
                  }
                  await _saveConnectionMode(smart: false);
                  if (mounted) {
                    _showToast('نحوه اتصال: دستی', isError: false);
                  }
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTunnelModeSwitch() {
    Widget chip({
      required String mode,
      required String label,
      required IconData icon,
      required Color color,
    }) {
      final on = tunnelMode == mode;
      return Expanded(
        child: GestureDetector(
          onTap: () => _saveTunnelMode(mode),
          onLongPress: mode == 'selected' ? () => _showSelectedAppsSheet() : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: EdgeInsets.symmetric(vertical: isJetTheme ? 6 : 8, horizontal: 2),
            decoration: BoxDecoration(
              gradient: on && isJetTheme
                  ? LinearGradient(colors: [color.withOpacity(0.55), color.withOpacity(0.2)])
                  : null,
              color: on ? (isJetTheme ? null : color.withOpacity(0.2)) : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: on ? color : Colors.transparent, width: on && isJetTheme ? 1.6 : 1.2),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 15, color: on ? color : Colors.grey),
                const SizedBox(height: 3),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                    height: 1.15,
                    color: on ? Colors.white : Colors.grey,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionLabel('تونل'),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: _dashCardDeco(borderColor: ui.success, radius: 16),
          child: Row(
            children: [
              chip(mode: 'full', label: 'کل گوشی', icon: Icons.public, color: ui.accent),
              const SizedBox(width: 3),
              chip(mode: 'bypass_local', label: 'هوشمند', icon: Icons.home_work_outlined, color: ui.success),
              const SizedBox(width: 3),
              chip(mode: 'selected', label: 'انتخاب من', icon: Icons.checklist_rtl, color: const Color(0xFFFFD54F)),
            ],
          ),
        ),
        if (tunnelMode == 'selected')
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'لمس طولانی «انتخاب من» = لیست اپ‌ها  ·  ${selectedVpnPackages.length} اپ',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white38, fontSize: 10),
            ),
          ),
      ],
    );
  }

  /// ترافیک فشرده کنار دکمه اتصال (چپ=آپلود، راست=دانلود)
  Widget _buildSideTrafficChip({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withOpacity(0.16),
            Colors.white.withOpacity(0.04),
            Colors.black.withOpacity(0.18),
          ],
        ),
        border: Border.all(color: color.withOpacity(0.35)),
        boxShadow: [
          BoxShadow(color: color.withOpacity(0.12), blurRadius: 10, offset: const Offset(0, 3)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color.withOpacity(0.95)),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 11.5,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            label,
            style: TextStyle(color: Colors.white54, fontSize: 9, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildConnectWithTraffic() {
    final isConnected = _isVpnConnected;
    final downloadBytes = isConnected ? v2rayStatus.download : 0;
    final uploadBytes = isConnected ? v2rayStatus.upload : 0;
    final t = ui;
    // LTR ثابت تا در RTL هم آپلود چپ و دانلود راست بماند
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 18),
              child: Align(
                alignment: Alignment.center,
                child: _buildSideTrafficChip(
                  label: 'آپلود',
                  value: _formatBytes(uploadBytes),
                  icon: Icons.arrow_upward_rounded,
                  color: t.accent,
                ),
              ),
            ),
          ),
          _build3DAnimatedButton(),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: 18),
              child: Align(
                alignment: Alignment.center,
                child: _buildSideTrafficChip(
                  label: 'دانلود',
                  value: _formatBytes(downloadBytes),
                  icon: Icons.arrow_downward_rounded,
                  color: t.success,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _build3DAnimatedButton() {
    final isConnected = _isVpnConnected;
    final t = ui;
    final jet = isJetTheme;

    // تم جت: ۴ استایل انیمیشن — لمس طولانی برای تعویض مدل (بدون تغییر هسته VPN)
    if (jet) {
      return GestureDetector(
        // حتی وسط CONNECTING باید بشود قطع کرد (انصراف از اتصال)
        onTap: _toggleConnect,
        onLongPress: () {
          setState(() => _jetAnimStyle = (_jetAnimStyle + 1) % 4);
          const names = ['مدار نئون اصلی', 'تنفس نئون', 'جرقه مداری', 'جریان انرژی'];
          _showToast('انیمیشن: ${names[_jetAnimStyle]}');
        },
        child: AnimatedBuilder(
          animation: Listenable.merge([_pulseAnimation, _rotateController]),
          builder: (context, _) {
            final neon = isConnected
                ? t.success
                : (isConnecting ? t.accentSoft : t.accent);
            final neon2 = isConnected
                ? const Color(0xFF7CFFB2)
                : const Color(0xFF5B8CFF);
            final coreA = isConnected
                ? t.success
                : (isConnecting ? t.accentSoft : t.connectIdleA);
            final coreB = isConnected
                ? t.successDeep
                : (isConnecting ? t.connectIdleB : const Color(0xFF151B2E));
            // سرعت: اتصال سریع | وصل آهسته (همان حس پسندیده‌شده) | قطع ملایم
            final speed = isConnecting ? 1.15 : (isConnected ? 0.22 : 0.07);
            final angle = _rotateController.value * 2 * math.pi * speed;
            final angleRev = -_rotateController.value * 2 * math.pi * (speed * 0.9);
            final pulse = isConnecting
                ? (0.96 + (_pulseAnimation.value - 0.96) * 1.55)
                : (isConnected ? _pulseAnimation.value : 1.0);
            final glowOp = isConnecting
                ? 0.68
                : (isConnected ? 0.42 + (_pulseAnimation.value - 0.96) * 1.25 : 0.26);

            const double outer = 156;
            final String stateLabel = isConnecting
                ? 'CONNECTING'
                : (isConnected ? 'PROTECTED' : 'READY');
            final style = _jetAnimStyle;

            final List<Widget> fx = [];
            // هاله مشترک
            fx.add(Container(
              width: outer,
              height: outer,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    neon.withOpacity(glowOp * 0.55),
                    neon2.withOpacity(glowOp * 0.18),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.42, 1.0],
                ),
              ),
            ));

            if (style == 0) {
              // مدل ۰: مدار نئون + قوس مخالف — همان انیمیشنی که پسندیده بودی
              fx.add(Transform.rotate(
                angle: angle,
                child: CustomPaint(
                  size: const Size(outer, outer),
                  painter: _OrbitDotsPainter(
                    color: neon.withOpacity(0.98),
                    color2: neon2.withOpacity(0.85),
                  ),
                ),
              ));
              fx.add(Transform.rotate(
                angle: angleRev,
                child: CustomPaint(
                  size: Size(outer - 10, outer - 10),
                  painter: _NeonArcsPainter(
                    color: neon,
                    color2: neon2,
                    active: isConnecting || isConnected,
                  ),
                ),
              ));
            } else if (style == 1) {
              // مدل ۱: تنفس نئون — یک حلقه نرم با تغییر آرام نور و اندازه
              final breath = ((_pulseAnimation.value - 0.96) / 0.11).clamp(0.0, 1.0).toDouble();
              final ringScale = 0.96 + breath * 0.035;
              fx.add(Container(
                width: outer * ringScale,
                height: outer * ringScale,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: neon.withOpacity((isConnecting ? 0.58 : 0.22) + breath * 0.16),
                    width: isConnecting ? 2.2 : 1.6,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: neon.withOpacity((isConnecting ? 0.24 : 0.10) + breath * 0.10),
                      blurRadius: 18 + breath * 10,
                      spreadRadius: 1,
                    ),
                  ],
                ),
              ));
            } else if (style == 2) {
              // مدل ۲: جرقه مداری — حرکت نقطه‌های نورانی روی یک مدار باریک
              fx.add(Container(
                width: outer - 10,
                height: outer - 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: neon.withOpacity(0.20), width: 1.1),
                ),
              ));
              fx.add(Transform.rotate(
                angle: angle * 1.35,
                child: CustomPaint(
                  size: const Size(outer, outer),
                  painter: _OrbitDotsPainter(
                    color: neon.withOpacity(isConnecting ? 1.0 : 0.82),
                    color2: neon2.withOpacity(isConnecting ? 0.82 : 0.62),
                  ),
                ),
              ));
            } else {
              // مدل ۳: جریان انرژی — جاروب رنگی آرام روی حلقه بیرونی
              fx.add(Transform.rotate(
                angle: angle * 0.72,
                child: Container(
                  width: outer - 8,
                  height: outer - 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: SweepGradient(
                      colors: [
                        Colors.transparent,
                        neon.withOpacity(isConnecting ? 0.50 : 0.25),
                        neon2.withOpacity(isConnecting ? 0.38 : 0.18),
                        Colors.transparent,
                      ],
                      stops: const [0.0, 0.24, 0.48, 1.0],
                    ),
                    border: Border.all(color: neon.withOpacity(0.18), width: 1.0),
                  ),
                ),
              ));
              fx.add(Container(
                width: outer - 18,
                height: outer - 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: neon2.withOpacity(0.24), width: 1.0),
                ),
              ));
            }

            fx.add(Container(
              width: 122,
              height: 122,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: neon.withOpacity(0.32), width: 1.3),
              ),
            ));
            fx.add(Container(
              width: 104,
              height: 104,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [coreA.withOpacity(0.98), coreB, neon2.withOpacity(0.85)],
                  stops: const [0.0, 0.55, 1.0],
                ),
                border: Border.all(
                  color: Colors.white.withOpacity(isConnecting ? 0.55 : 0.28),
                  width: isConnecting ? 2.2 : 1.4,
                ),
                boxShadow: [
                  BoxShadow(
                    color: neon.withOpacity(isConnecting ? 0.58 : 0.34),
                    blurRadius: isConnecting ? 28 : 16,
                    spreadRadius: isConnecting ? 2 : 0,
                  ),
                ],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [Colors.white.withOpacity(0.28), Colors.transparent],
                        center: const Alignment(-0.4, -0.5),
                        radius: 0.9,
                      ),
                    ),
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        child: Icon(
                          isConnecting ? Icons.bolt_rounded : Icons.power_settings_new_rounded,
                          key: ValueKey<String>(stateLabel),
                          size: isConnecting ? 40 : 44,
                          color: Colors.white.withOpacity(0.96),
                          shadows: [Shadow(color: neon.withOpacity(0.85), blurRadius: 16)],
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        stateLabel,
                        style: TextStyle(
                          fontSize: 8,
                          letterSpacing: 1.1,
                          fontWeight: FontWeight.w900,
                          color: Colors.white.withOpacity(0.88),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ));

            return Transform.scale(
              scale: pulse.clamp(0.92, 1.12),
              child: SizedBox(
                width: outer,
                height: outer,
                child: Stack(alignment: Alignment.center, children: fx),
              ),
            );
          },
        ),
      );
    }


    // تم کلاسیک — همان دکمه قبلی
    return GestureDetector(
      // حتی وسط CONNECTING باید بشود قطع کرد (انصراف از اتصال)
      onTap: _toggleConnect,
      child: AnimatedBuilder(
        animation: Listenable.merge([_pulseAnimation, _rotateController]),
        builder: (context, child) {
          final scale = isConnected ? _pulseAnimation.value : 1.0;
          final primaryColor = isConnected ? t.success : t.connectIdleA;
          final secondaryColor = isConnected ? t.successDeep : t.connectIdleB;

          return Transform.scale(
            scale: scale,
            child: SizedBox(
              width: 148,
              height: 148,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (isConnected || isConnecting)
                    Transform.rotate(
                      angle: _rotateController.value * 2 * math.pi,
                      child: Container(
                        width: 160,
                        height: 160,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: primaryColor.withOpacity(0.35),
                            width: 2,
                          ),
                          gradient: SweepGradient(
                            colors: [
                              Colors.transparent,
                              primaryColor.withOpacity(0.55),
                              Colors.transparent,
                              secondaryColor.withOpacity(0.35),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                  Container(
                    width: 135,
                    height: 135,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: primaryColor.withOpacity(isConnected ? 0.4 : 0.25),
                          blurRadius: isConnected ? 28 : 18,
                          spreadRadius: isConnected ? 4 : 1,
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 105,
                    height: 105,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: isConnected
                            ? [t.success, t.successDeep]
                            : [t.connectIdleA, t.connectIdleB],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.white.withOpacity(0.35),
                          offset: const Offset(-2, -2),
                          blurRadius: 5,
                        ),
                        BoxShadow(
                          color: Colors.black.withOpacity(0.5),
                          offset: const Offset(3, 4),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                    child: Center(
                      child: isConnecting
                          ? const SizedBox(
                              width: 34,
                              height: 34,
                              child: CircularProgressIndicator(
                                strokeWidth: 3.2,
                                color: Colors.white,
                              ),
                            )
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.power_settings_new_rounded,
                                  size: 40,
                                  color: isConnected ? Colors.black87 : Colors.white,
                                  shadows: [
                                    Shadow(
                                      color: Colors.black.withOpacity(0.3),
                                      offset: const Offset(0, 2),
                                      blurRadius: 4,
                                    )
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  isConnected ? 'PROTECTED' : 'READY',
                                  style: TextStyle(
                                    fontSize: 8,
                                    letterSpacing: 1.2,
                                    fontWeight: FontWeight.w900,
                                    color: isConnected ? Colors.black87 : Colors.white70,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// فاصله افقی ایده‌آل نسبت به عرض گوشی (بدون شلوغی / بدون حاشیه زیاد)
  double _idealHPad(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    if (w < 340) return 10;
    if (w < 380) return 12;
    if (w > 430) return 18;
    return 14;
  }

  /// اندازه هدف برای کارت‌های داشبورد روی موبایل
  double _idealContentMaxWidth(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    // بیشتر گوشی‌ها؛ از عرض بیش‌ازحد تبلت جلوگیری می‌کند
    return w >= 500 ? 460 : w;
  }

  Widget _buildMainBody(BuildContext context) {
    final t = ui;
    if (isLoading) {
      return Center(child: CircularProgressIndicator(color: t.accent));
    }
    // حساب jetvpn یا کانفیگ شخصی (مهمان)
    final inShell = (savedUser != null && userData != null) || _guestLocalSession;
    if (!inShell) {
      return _buildLoginView();
    }
    // ترمیم اضطراری: مهمان بدون userData → صفحه خاکستری/سفید
    if (_guestLocalSession && userData == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || userData != null || !_guestLocalSession) return;
        setState(() {
          userData = {
            'ok': true,
            'has_subscription': serverList.isNotEmpty,
            'username': 'local',
            'status': 'local_profile',
            'is_local_profile': true,
            'can_claim_test': false,
            'can_renew': false,
            'total_gb': 0,
            'remaining_gb': 0,
            'expire_days': 0,
          };
        });
      });
      return Center(child: CircularProgressIndicator(color: t.accent));
    }
    switch (_mainTabIndex) {
      case 1:
        return _buildShopTab(context);
      case 2:
        return _buildSupportTab(context);
      case 3:
        return _buildMyConfigsTab(context);
      case 0:
      default:
        return _buildDashboardView();
    }
  }

  void _cycleShopBanner() {
    if (_shopBannerPool.isEmpty) {
      _shopBannerPool = const [
        {'emoji': '🎬', 'title': 'یوتیوب روان', 'body': 'سرورهای بهینه برای تماشا بدون قطعی'},
        {'emoji': '🌍', 'title': 'مولتی‌لوکیشن', 'body': 'آمریکا، اروپا و آسیا با بهترین پینگ'},
        {'emoji': '🤖', 'title': 'ربات هوشمند جت', 'body': 'خرید، تمدید و پشتیبانی در تلگرام'},
        {'emoji': '∞', 'title': 'پلن‌های نامحدود', 'body': 'مناسب استریم و استفاده سنگین'},
        {'emoji': '💬', 'title': 'پشتیبانی داخل اپ', 'body': 'تیکت بزن؛ جواب همان‌جا می‌آید'},
      ];
    }
    _shopBannerIndex = (_shopBannerIndex + 1) % _shopBannerPool.length;
    _shopBanner = Map<String, String>.from(_shopBannerPool[_shopBannerIndex]);
    if (mounted) setState(() {});
  }

  /// فقط فیلدهای واقعی سرور — بدون داده ساختگی
  String _planBadgeFromServer(Map p) {
    for (final k in ['badge', 'tag', 'label', 'ribbon']) {
      final v = '${p[k] ?? ''}'.trim();
      if (v.isNotEmpty) return v;
    }
    if (p['is_popular'] == true || p['popular'] == true) return 'پرفروش';
    if (p['is_featured'] == true || p['featured'] == true) return 'پیشنهادی';
    if (p['is_economy'] == true || p['economy'] == true) return 'اقتصادی';
    return '';
  }

  int? _planPriceInt(Map p) {
    final raw = p['price'];
    if (raw is num) return raw.toInt();
    return int.tryParse('${raw ?? ''}'.replaceAll(RegExp(r'[^0-9]'), ''));
  }

  int? _planOldPriceInt(Map p) {
    for (final k in ['price_old', 'original_price', 'price_before', 'old_price', 'list_price']) {
      final raw = p[k];
      if (raw == null) continue;
      if (raw is num) return raw.toInt();
      final v = int.tryParse('$raw'.replaceAll(RegExp(r'[^0-9]'), ''));
      if (v != null && v > 0) return v;
    }
    return null;
  }

  String _planVolText(Map p) {
    final vol = p['vol'] ?? p['volume_gb'];
    if (vol is num) {
      if (vol <= 0) return '∞';
      if (vol == vol.roundToDouble()) return '${vol.toInt()} گیگ';
      return '$vol گیگ';
    }
    final s = '${vol ?? ''}'.trim();
    return s.isEmpty ? '—' : s;
  }

  String _planDaysText(Map p) {
    final days = p['days'];
    final d = days is num ? days.toInt() : int.tryParse('${days ?? ''}');
    if (d == null) return '';
    if (d <= 0) return 'بدون انقضا';
    return '$d روز';
  }

  String _planDescFromServer(Map p) {
    for (final k in ['description', 'desc', 'note', 'subtitle', 'feature', 'features']) {
      final v = '${p[k] ?? ''}'.trim();
      if (v.isNotEmpty) return v;
    }
    return '';
  }

  /// موقعیت/سرور فقط اگر سرور واقعاً فرستاده باشد
  String _planLocationFromServer(Map p) {
    for (final k in ['location', 'loc', 'region', 'country', 'server', 'server_name', 'city']) {
      final v = '${p[k] ?? ''}'.trim();
      if (v.isNotEmpty && v.toLowerCase() != 'null') return v;
    }
    return '';
  }

  Future<void> _ensureShopData() async {
    if (_activeConfigSource == 'local_config') return;
    if (_shopPlansLoaded || _shopPlansLoading) return;
    _shopPlansLoading = true;
    try {
      try {
        final br = await http.get(Uri.parse(appBannersUrl)).timeout(const Duration(seconds: 6));
        if (br.statusCode == 200) {
          final j = json.decode(br.body);
          final list = (j is Map ? j['banners'] : null);
          if (list is List && list.isNotEmpty) {
            final pool = <Map<String, String>>[];
            for (final pick in list) {
              if (pick is Map) {
                pool.add({
                  'emoji': '${pick['emoji'] ?? '✨'}',
                  'title': '${pick['title'] ?? ''}',
                  'body': '${pick['body'] ?? ''}',
                  'plan_key': '${pick['plan_key'] ?? ''}',
                  'cat': '${pick['cat'] ?? ''}',
                });
              }
            }
            if (pool.isNotEmpty) _shopBannerPool = pool;
          }
        }
      } catch (_) {}
      if (_shopBannerPool.isEmpty) {
        _shopBannerPool = const [
          {'emoji': '🎬', 'title': 'یوتیوب روان', 'body': 'سرورهای بهینه برای تماشا بدون قطعی'},
          {'emoji': '🌍', 'title': 'مولتی‌لوکیشن', 'body': 'آمریکا، اروپا و آسیا با بهترین پینگ'},
          {'emoji': '🤖', 'title': 'ربات هوشمند جت', 'body': 'خرید، تمدید و پشتیبانی در تلگرام'},
          {'emoji': '∞', 'title': 'پلن‌های نامحدود', 'body': 'مناسب استریم و استفاده سنگین'},
          {'emoji': '💬', 'title': 'پشتیبانی داخل اپ', 'body': 'تیکت بزن؛ جواب همان‌جا می‌آید'},
        ];
      }
      _shopBannerIndex = DateTime.now().millisecondsSinceEpoch % _shopBannerPool.length;
      _shopBanner = Map<String, String>.from(_shopBannerPool[_shopBannerIndex]);

      final res = await http
          .get(Uri.parse('https://majid6064.ir/api.php?action=list_plans'))
          .timeout(const Duration(seconds: 12));
      final data = json.decode(res.body);
      if (data is! Map || data['ok'] != true) return;

      final groupsOut = <Map<String, dynamic>>[];
      final groups = (data['groups'] as List?) ?? const [];
      for (final g in groups) {
        if (g is! Map) continue;
        final plans = <Map<String, dynamic>>[];
        for (final p in ((g['plans'] as List?) ?? const [])) {
          if (p is Map) plans.add(Map<String, dynamic>.from(p));
        }
        if (plans.isEmpty) continue;
        groupsOut.add({
          'title': '${g['title'] ?? g['cat'] ?? 'پلن‌ها'}',
          'cat': '${g['cat'] ?? g['title'] ?? ''}',
          'description': '${g['description'] ?? g['desc'] ?? ''}',
          'emoji': '${g['emoji'] ?? '📦'}',
          'plans': plans,
        });
      }
      // flat fallback
      if (groupsOut.isEmpty) {
        final flat = (data['plans'] as List?) ?? const [];
        final plans = <Map<String, dynamic>>[];
        for (final p in flat) {
          if (p is Map) plans.add(Map<String, dynamic>.from(p));
        }
        if (plans.isNotEmpty) {
          groupsOut.add({'title': 'پلن‌ها', 'cat': 'all', 'plans': plans});
        }
      }

      // featured: اول از لیست صریح سرور (وب‌پنل)، بعد badge/is_featured
      final featured = <Map<String, dynamic>>[];
      final serverFeatured = (data['featured'] as List?) ?? const [];
      if (serverFeatured.isNotEmpty) {
        for (final raw in serverFeatured) {
          if (raw is! Map) continue;
          final m = Map<String, dynamic>.from(raw);
          if ('${m['plan_key'] ?? ''}'.trim().isEmpty) continue;
          featured.add(m);
        }
      }
      if (featured.isEmpty) {
        for (final g in groupsOut) {
          for (final p in (g['plans'] as List)) {
            if (p is! Map) continue;
            final b = _planBadgeFromServer(p);
            final isF = p['is_featured'] == true || p['featured'] == true;
            if (b.isNotEmpty || isF) {
              final m = Map<String, dynamic>.from(p);
              m['_group'] = '${g['title']}';
              featured.add(m);
            }
          }
        }
      }
      // اگر وب‌پنل هیچ پیشنهادی نگذاشته: لیست پیشنهاد خالی بماند (شلوغ نشود)

      if (mounted) {
        setState(() {
          _shopGroups = groupsOut;
          _shopFeaturedPlans = featured.take(4).toList();
          _shopPlansLoaded = true;
          if (_shopSelectedCat != 'all' &&
              !groupsOut.any((g) => '${g['cat']}' == _shopSelectedCat || '${g['title']}' == _shopSelectedCat)) {
            _shopSelectedCat = 'all';
          }
        });
      } else {
        _shopGroups = groupsOut;
        _shopFeaturedPlans = featured.take(4).toList();
        _shopPlansLoaded = true;
      }
    } catch (_) {
    } finally {
      _shopPlansLoading = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> _buyFeaturedPlan(Map<String, dynamic> p) async {
    final key = '${p['plan_key'] ?? p['key'] ?? ''}'.trim();
    if (key.isEmpty) {
      _openPurchasePlans();
      return;
    }
    await _createInvoiceAndPay(key, actionType: 'new');
  }

  Future<void> _shopRenewTap() async {
    if (_activeConfigSource == 'local_config') {
      _showToast('برای تمدید، ابتدا به سرورهای حساب JET برگردید', isError: true);
      return;
    }
    if (!_hasActiveSubscription()) {
      _showToast('اشتراک فعالی برای تمدید نیست؛ ابتدا یک پلن بخرید', isError: true);
      return;
    }
    if (userData?['is_test_service'] == true) {
      _showToast('سرویس تست تمدید نمی‌شود؛ لطفاً خرید اشتراک جدید انجام دهید', isError: true);
      return;
    }
    await _openRenewPlans();
  }

  Widget _buildShopPlanCard(Map p, {required bool renewMode}) {
    final t = ui;
    final title = '${p['title'] ?? p['name'] ?? 'پلن'}';
    final price = _planPriceInt(p);
    final oldP = _planOldPriceInt(p);
    final priceTxt = price != null
        ? '${price.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')} تومان'
        : '${p['price_fmt'] ?? p['price'] ?? ''}';
    final volTxt = _planVolText(p);
    final dayTxt = _planDaysText(p);
    final badge = _planBadgeFromServer(p);
    final desc = _planDescFromServer(p);
    final loc = _planLocationFromServer(p);
    final key = '${p['plan_key'] ?? p['key'] ?? ''}';
    int? discPct;
    if (oldP != null && price != null && oldP > price && oldP > 0) {
      discPct = (((oldP - price) / oldP) * 100).round();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: isLoading
              ? null
              : () {
                  if (key.isEmpty) return;
                  _createInvoiceAndPay(key, actionType: renewMode ? 'renew' : 'new');
                },
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [
                  t.card,
                  (renewMode ? const Color(0xFF00C853) : t.accent).withOpacity(0.08),
                ],
              ),
              border: Border.all(
                color: (renewMode ? const Color(0xFF00C853) : t.accent).withOpacity(0.35),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(title,
                            style: TextStyle(color: t.text, fontWeight: FontWeight.w800, fontSize: 14)),
                      ),
                      if (badge.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: (renewMode ? const Color(0xFF00C853) : t.accent).withOpacity(0.18),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(badge,
                              style: TextStyle(
                                  color: renewMode ? const Color(0xFF00C853) : t.accent,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _shopMetaChip(Icons.sd_storage_rounded, volTxt, t),
                      if (dayTxt.isNotEmpty) _shopMetaChip(Icons.schedule_rounded, dayTxt, t),
                      if (loc.isNotEmpty) _shopMetaChip(Icons.public_rounded, loc, t),
                    ],
                  ),
                  if (desc.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(desc, maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: t.muted, fontSize: 11.5, height: 1.3)),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (oldP != null && discPct != null && discPct > 0)
                              Text(
                                '${oldP.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')} تومان',
                                style: TextStyle(
                                  color: t.muted,
                                  fontSize: 11,
                                  decoration: TextDecoration.lineThrough,
                                ),
                              ),
                            Text(priceTxt,
                                style: TextStyle(
                                  color: renewMode ? const Color(0xFF00C853) : t.success,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 15,
                                )),
                            if (discPct != null && discPct > 0)
                              Text('$discPct٪ تخفیف',
                                  style: const TextStyle(color: Color(0xFFFFC107), fontSize: 11, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: renewMode ? const Color(0xFF00C853) : t.accent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          renewMode ? 'تمدید این بسته' : 'خرید این پلن',
                          style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 12.5),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _shopMetaChip(IconData icon, String text, JetUiTheme t) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: t.accent),
          const SizedBox(width: 4),
          Text(text, style: TextStyle(color: t.text, fontSize: 11.5, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _buildShopTab(BuildContext context) {
    final t = ui;
    final pad = _idealHPad(context);
    if (_activeConfigSource == 'local_config') {
      return SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(pad),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: t.card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: t.accent.withOpacity(0.3)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.folder_shared_rounded, color: t.accent, size: 34),
                  const SizedBox(height: 10),
                  Text('کانفیگ شخصی فعال است', style: TextStyle(color: t.text, fontSize: 16, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Text(
                    'خرید، تمدید و دریافت تست رایگان فقط با منبع حساب JET انجام می‌شود. برای استفاده از فروشگاه، ابتدا به سرورهای حساب خود برگردید.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: t.muted, fontSize: 12.5, height: 1.5),
                  ),
                  const SizedBox(height: 14),
                  if (savedUser != null && savedPass != null)
                    ElevatedButton.icon(
                      onPressed: _switchBackToJetAccountServers,
                      icon: const Icon(Icons.swap_horiz_rounded),
                      label: const Text('بازگشت به حساب JET'),
                    )
                  else
                    OutlinedButton(
                      onPressed: _returnToLoginScreen,
                      child: const Text('ورود به حساب JET'),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    final canShop = savedUser != null && savedPass != null;
    final hasActive = canShop && _hasActiveSubscription();
    final needRenew = hasActive && userData?['is_test_service'] != true && _shouldShowRenewInBot();
    final canTest = canShop && userData?['can_claim_test'] == true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _ensureShopData();
    });
    final banner = _shopBanner;

    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: _idealContentMaxWidth(context)),
          child: ListView(
            padding: EdgeInsets.fromLTRB(pad, 10, pad, 24),
            children: [
              Text('فروشگاه', textAlign: TextAlign.center,
                  style: TextStyle(color: t.text, fontSize: 18, fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Text(
                'پیشنهادها · دسته‌ها · خرید و تمدید شفاف',
                textAlign: TextAlign.center,
                style: TextStyle(color: t.muted, fontSize: 12, height: 1.35),
              ),
              const SizedBox(height: 12),

              if (needRenew) ...[
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: isLoading ? null : _shopRenewTap,
                    child: Ink(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        gradient: const LinearGradient(
                          colors: [Color(0xFF00C853), Color(0xFF00BFA5)],
                        ),
                        boxShadow: [
                          BoxShadow(color: const Color(0xFF00C853).withOpacity(0.35), blurRadius: 14, offset: const Offset(0, 5)),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                        child: Row(
                          children: [
                            Icon(Icons.autorenew_rounded, color: Colors.white, size: 28),
                            SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('تمدید ${_activeSubscriptionLabel()}',
                                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15.5)),
                                  SizedBox(height: 3),
                                  Text('حجم یا زمان رو به اتمام است — همین سرویس را تمدید کنید',
                                      style: TextStyle(color: Colors.white70, fontSize: 11.5)),
                                ],
                              ),
                            ),
                            Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white70, size: 16),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],

              if (banner != null) ...[
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () {
                      final pk = banner['plan_key'] ?? '';
                      final cat = banner['cat'] ?? '';
                      if (pk.isNotEmpty) {
                        _createInvoiceAndPay(pk, actionType: 'new');
                      } else if (cat.isNotEmpty) {
                        setState(() {
                          _shopOpenCat = cat;
                        });
                      } else {
                        _cycleShopBanner();
                      }
                    },
                    onLongPress: _cycleShopBanner,
                    child: Ink(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        gradient: LinearGradient(
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                          colors: [
                            t.accent.withOpacity(0.95),
                            const Color(0xFF7C3AED).withOpacity(0.88),
                            t.success.withOpacity(0.75),
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(color: t.accent.withOpacity(0.28), blurRadius: 18, offset: const Offset(0, 6)),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                        child: Row(
                          children: [
                            Text(banner['emoji'] ?? '✨', style: const TextStyle(fontSize: 28)),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(banner['title'] ?? '',
                                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14.5)),
                                  const SizedBox(height: 3),
                                  Text(banner['body'] ?? '',
                                      style: const TextStyle(color: Colors.white70, fontSize: 11.5, height: 1.35)),
                                  const SizedBox(height: 4),
                                  const Text('لمس: اقدام · نگه‌داشتن: بنر بعدی',
                                      style: TextStyle(color: Colors.white54, fontSize: 10)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],

              if (_shopPlansLoading && !_shopPlansLoaded)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                )
              else if (_shopGroups.isEmpty && _shopPlansLoaded)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Text('پلنی از سرور دریافت نشد',
                      textAlign: TextAlign.center, style: TextStyle(color: t.muted)),
                )
              else ...[
                // پیشنهادهای انتخاب‌شده از وب‌پنل
                if (_shopFeaturedPlans.isNotEmpty) ...[
                  Text('پیشنهادها', style: TextStyle(color: t.text, fontWeight: FontWeight.w800, fontSize: 13.5)),
                  const SizedBox(height: 8),
                  ..._shopFeaturedPlans.map((p) => _buildShopPlanCard(p, renewMode: false)),
                  const SizedBox(height: 10),
                ],

                Text('دسته‌بندی پلن‌ها', style: TextStyle(color: t.text, fontWeight: FontWeight.w800, fontSize: 13.5)),
                const SizedBox(height: 4),
                Text('روی هر دسته بزنید تا پلن‌ها باز شوند — فقط یک دسته همزمان باز است',
                    style: TextStyle(color: t.muted, fontSize: 11.5)),
                const SizedBox(height: 10),

                // آکاردئون دسته‌ها
                ..._shopGroups.map((g) {
                  final catId = '${g['cat'] ?? g['title']}';
                  final title = '${g['title'] ?? catId}';
                  final emoji = '${g['emoji'] ?? '📦'}';
                  final desc = '${g['description'] ?? ''}'.trim();
                  final plans = ((g['plans'] as List?) ?? const [])
                      .whereType<Map>()
                      .map((e) => Map<String, dynamic>.from(e))
                      .toList();
                  final open = _shopOpenCat == catId;
                  final count = plans.length;
                  // خلاصه ویژگی دسته از روی پلن‌ها
                  String summary = desc;
                  if (summary.isEmpty && plans.isNotEmpty) {
                    final vols = <String>{};
                    final days = <String>{};
                    for (final p in plans.take(6)) {
                      final v = _planVolText(p);
                      final d = _planDaysText(p);
                      if (v.isNotEmpty && v != '—') vols.add(v);
                      if (d.isNotEmpty) days.add(d);
                    }
                    final bits = <String>[];
                    if (vols.isNotEmpty) bits.add(vols.take(3).join('، '));
                    if (days.isNotEmpty) bits.add(days.take(3).join('، '));
                    summary = bits.isEmpty ? '$count پلن در این دسته' : bits.join(' · ');
                  }
                  if (summary.isEmpty) summary = '$count پلن';

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Material(
                      color: Colors.transparent,
                      child: Ink(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          color: t.card,
                          border: Border.all(
                            color: open ? t.accent.withOpacity(0.55) : t.cardBorder,
                            width: open ? 1.4 : 1,
                          ),
                        ),
                        child: Column(
                          children: [
                            InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: () {
                                setState(() {
                                  _shopOpenCat = open ? null : catId;
                                });
                              },
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
                                child: Row(
                                  children: [
                                    Text(emoji, style: const TextStyle(fontSize: 22)),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(title,
                                              style: TextStyle(
                                                  color: t.text,
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 14.5)),
                                          const SizedBox(height: 3),
                                          Text(summary,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(color: t.muted, fontSize: 11.5, height: 1.35)),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: t.accent.withOpacity(0.12),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text('$count',
                                          style: TextStyle(
                                              color: t.accent,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 12)),
                                    ),
                                    const SizedBox(width: 6),
                                    Icon(
                                      open ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                                      color: t.muted,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (open) ...[
                              Divider(height: 1, color: t.cardBorder),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
                                child: Column(
                                  children: [
                                    for (final p in plans)
                                      _buildShopPlanCard(p, renewMode: false),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ],

              const SizedBox(height: 8),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: isLoading ? null : _openPurchasePlans,
                  child: Ink(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: LinearGradient(
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                        colors: [
                          const Color(0xFF00B8D4),
                          t.accent.withOpacity(0.9),
                          const Color(0xFF7C3AED).withOpacity(0.85),
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(color: t.accent.withOpacity(0.3), blurRadius: 16, offset: const Offset(0, 6)),
                      ],
                    ),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                      child: Row(
                        children: [
                          Icon(Icons.storefront_rounded, color: Colors.white, size: 28),
                          SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('خرید اشتراک جدید',
                                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
                                SizedBox(height: 3),
                                Text('مشاهده دسته‌بندی کامل و فعال‌سازی',
                                    style: TextStyle(color: Colors.white70, fontSize: 12)),
                              ],
                            ),
                          ),
                          Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white70, size: 16),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              if (canShop && hasActive && userData?['is_test_service'] != true) ...[
                const SizedBox(height: 12),
                _buildDashboardActionTile(
                  title: 'تمدید اشتراک',
                  subtitle: needRenew
                      ? '«${_activeSubscriptionLabel()}» رو به اتمام — تمدید همین اشتراک'
                      : 'تمدید «${_activeSubscriptionLabel()}» · جدا از خرید جدید',
                  icon: Icons.autorenew_rounded,
                  color: const Color(0xFF00C853),
                  onTap: isLoading ? null : _shopRenewTap,
                ),
              ],

              if (canTest) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFFFC107),
                    side: const BorderSide(color: Color(0xFFFFC107), width: 1.3),
                    minimumSize: const Size(double.infinity, 46),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: isLoading ? null : _claimFreeTest,
                  icon: const Icon(Icons.card_giftcard_rounded),
                  label: const Text('دریافت تست رایگان', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _shopCatChip(String id, String label, JetUiTheme t) {
    final sel = _shopSelectedCat == id;
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: ChoiceChip(
        label: Text(label, style: TextStyle(fontSize: 12, color: sel ? Colors.black : t.text)),
        selected: sel,
        selectedColor: t.accent,
        backgroundColor: t.card,
        onSelected: (_) => setState(() => _shopSelectedCat = id),
      ),
    );
  }

  Widget _buildSupportTab(BuildContext context) {
    final t = ui;
    final pad = _idealHPad(context);
    final faqs = const [
      ('چطور وصل شوم؟', 'نحوه اتصال را روی «هوشمند» بگذارید و فقط دکمه اتصال را بزنید. اپ بهترین سرور را انتخاب می‌کند.'),
      ('پینگ سبز است ولی وصل نمی‌شود؟', 'یک‌بار «بروزرسانی اشتراک» (آیکون چرخش بالای صفحه) را بزنید، بعد دوباره اتصال.'),
      ('بعد از زدن اتصال می‌گوید سرور زنده یافت نشد', 'ابتدا اینترنت گوشی را چک کنید. اگر ادامه داشت، چند ثانیه حالت هواپیما را روشن و بعد خاموش کنید و دوباره اتصال بزنید. در صورت نیاز یک‌بار بروزرسانی اشتراک هم بزنید.'),
      ('رمز ورود اپ را فراموش کردم', 'از همین تب «ثبت تیکت» بزنید یا در ربات به پشتیبانی پیام دهید تا رمز بازنشانی شود.'),
      ('خرید کردم ولی در اپ نیست', 'چند ثانیه صبر کنید یا بروزرسانی اشتراک بزنید. اگر نیامد تیکت بگذارید و رسید را ضمیمه کنید.'),
      ('تفاوت مود هوشمند و دستی؟', 'هوشمند: انتخاب خودکار سرور. دستی: خودتان سرور و پینگ را می‌بینید و انتخاب می‌کنید.'),
      ('تونل هوشمند چیست؟', 'در تونل «هوشمند»، ترافیک برنامه‌های فیلترشده از VPN می‌رود و سرویس‌های داخلی/بانکی معمولاً مستقیم می‌مانند تا قطع نشوند. «کل گوشی» همه‌چیز را از تونل می‌فرستد و «انتخاب من» فقط برنامه‌هایی است که خودتان تیک زده‌اید.'),
      ('کانفیگ شخصی چیست؟', 'اگر لینک یا متن کانفیگ از جای دیگری دارید، بدون ساخت حساب jetvpn می‌توانید از صفحه ورود گزینه «ورود با کانفیگ شخصی» را بزنید و در تب «کانفیگ من» آن را ذخیره کنید.'),
      ('چطور کانفیگ شخصی اضافه کنم؟', 'تب کانفیگ من ← افزودن کانفیگ شخصی. می‌توانید متن/لینک را بچسبانید، QR اسکن کنید، از گالری بخوانید یا فایل txt انتخاب کنید. بعد «بررسی و ذخیره» و سپس «اعمال».'),
      ('تفاوت حساب jetvpn و کانفیگ شخصی؟', 'حساب jetvpn: خرید و تمدید از فروشگاه، سرورهای اشتراک شما. کانفیگ شخصی: فقط روی همین گوشی، برای لینک‌هایی که خودتان دارید. حذف کانفیگ شخصی اشتراک خریداری‌شده را پاک نمی‌کند.'),
      ('فروشگاه با کانفیگ شخصی', 'فروشگاه را می‌بینید؛ برای خرید یا تمدید باید وارد حساب jetvpn شوید یا ثبت‌نام کنید. اتصال با کانفیگ شخصی بدون حساب ممکن است.'),
      ('دستیار Gemini چیست؟', 'اختیاری است. با کلید شخصی Google AI Studio می‌توانید سؤال بپرسید. بدون کلید هم پیشنهاد اتصال داخلی کار می‌کند. کلید فقط روی گوشی می‌ماند و به سرور JET ارسال نمی‌شود.'),
      ('چرا Gemini با VPN جت خطا می‌دهد؟', 'اندروید معمولاً ترافیک خودِ اپ VPN را از تونل خارج می‌کند. اپ سعی می‌کند درخواست Gemini را از پروکسی محلی تونل بفرستد. اگر باز خطا دیدید یک‌بار سرور را عوض کنید یا موقتاً VPN دیگری امتحان کنید.'),
      ('کلید Gemini از کجا؟', 'در هوش مصنوعی JET دکمه «دریافت کلید از گوگل» را بزنید یا به aistudio.google.com/apikey بروید، کلید را بسازید و در کادر بچسبانید تا خودکار بررسی شود.'),
    ];
    final guides = const [
      ('ورود و چند اشتراک', 'از بالا روی نام کاربری بزنید تا بین اشتراک‌ها جابه‌جا شوید یا اشتراک جدید اضافه کنید.'),
      ('خرید و تمدید', 'تب فروشگاه: تمدید سرویس فعلی یا خرید پلن جدید. پرداخت کارت‌به‌کارت با تأیید خودکار پیامک.'),
      ('تونل و برنامه‌ها', 'سه حالت: کل گوشی، هوشمند، انتخاب من. برای بانک و اپ‌های ایرانی معمولاً «هوشمند» مناسب‌تر است.'),
      ('بروزرسانی سرورها', 'آیکون چرخش بالا: اگر اشتراک jetvpn فعال باشد از سرور جت، اگر کانفیگ شخصی فعال باشد فقط همان لینک اشتراک شخصی را تازه می‌کند. در تب کانفیگ من هم کنار هر لینک اشتراک دکمه بروزرسانی هست.'),
      ('کانفیگ من', 'اینجا اشتراک‌های حساب jetvpn و پروفایل‌های شخصی جدا نمایش داده می‌شوند. اعمال، کپی و بازگشت بین آن‌ها از همین تب است.'),
      ('دستیار Gemini', 'آیکون جرقه بالا → دستیار. کلید را بچسبانید تا خودکار تأیید شود. از تنظیمات هم می‌توانید به «کلیدهای Gemini» بروید.'),
    ];

    Widget expandCard(String title, String body, {Color? color}) {
      final c = color ?? t.accent;
      return Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: t.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: c.withOpacity(0.25)),
        ),
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
            childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
            iconColor: c,
            collapsedIconColor: t.muted,
            title: Text(title, style: TextStyle(color: t.text, fontWeight: FontWeight.w700, fontSize: 13)),
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: Text(body, style: TextStyle(color: t.muted, fontSize: 12, height: 1.45)),
              ),
            ],
          ),
        ),
      );
    }

    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: _idealContentMaxWidth(context)),
          child: ListView(
            padding: EdgeInsets.fromLTRB(pad, 12, pad, 20),
            children: [
              Text('پشتیبانی', textAlign: TextAlign.center,
                  style: TextStyle(color: t.text, fontSize: 18, fontWeight: FontWeight.w900)),
              const SizedBox(height: 6),
              Text(
                'سریع‌ترین راه ارتباط با ما داخل خود اپ است',
                textAlign: TextAlign.center,
                style: TextStyle(color: t.muted, fontSize: 12, height: 1.35),
              ),
              const SizedBox(height: 16),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: _openSupportTicketsSheet,
                  borderRadius: BorderRadius.circular(22),
                  child: Ink(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      gradient: LinearGradient(
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                        colors: [
                          t.success.withOpacity(0.95),
                          const Color(0xFF00BFA5),
                          t.accent.withOpacity(0.85),
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: t.success.withOpacity(0.35),
                          blurRadius: 22,
                          offset: const Offset(0, 8),
                        ),
                      ],
                      border: Border.all(color: Colors.white.withOpacity(0.22), width: 1.2),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
                      child: Row(
                        children: [
                          Container(
                            width: 54,
                            height: 54,
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.18),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.white24),
                            ),
                            child: const Icon(Icons.support_agent_rounded, color: Colors.white, size: 30),
                          ),
                          const SizedBox(width: 14),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'ثبت تیکت / پیام‌ها',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'مشکل اتصال، خرید، رمز یا تمدید را همین‌جا بفرست — پاسخ ادمین داخل اپ می‌آید',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 11.5,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.arrow_back_ios_new_rounded, size: 14, color: Colors.white70),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text('آموزش و سوالات متداول',
                  style: TextStyle(color: t.text, fontWeight: FontWeight.w900, fontSize: 14)),
              const SizedBox(height: 8),
              Text('آموزش بخش‌ها', style: TextStyle(color: t.muted, fontSize: 11.5, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              ...guides.map((g) => expandCard(g.$1, g.$2, color: t.accent)),
              const SizedBox(height: 8),
              Text('سوالات متداول', style: TextStyle(color: t.muted, fontSize: 11.5, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              ...faqs.map((g) => expandCard(g.$1, g.$2, color: t.success)),
              const SizedBox(height: 14),
              Text('راه‌های دیگر', textAlign: TextAlign.center,
                  style: TextStyle(color: t.muted, fontSize: 11, fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              _buildDashboardActionTile(
                title: 'ربات تلگرام',
                subtitle: 'JetConfig1bot',
                icon: Icons.telegram,
                color: const Color(0xFF29B6F6),
                onTap: () => _openTelegram(telegramBotUrl),
              ),
              const SizedBox(height: 10),
              _buildDashboardActionTile(
                title: 'کانال اطلاع‌رسانی',
                subtitle: 'اخبار و آموزش',
                icon: Icons.campaign_rounded,
                color: t.accent,
                onTap: () => _openTelegram(telegramChannelUrl),
              ),
            ],
          ),
        ),
      ),
    );
  }



  // ─── پروفایل‌های شخصی (محلی) — ذخیره امن + پارس/اعمال ───
  Future<void> _enterGuestLocalSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('guest_local_session', true);
    if (!mounted) return;
    setState(() {
      _guestLocalSession = true;
      _mainTabIndex = 3;
      _authGate = 'choose';
      userData ??= {
        'ok': true,
        'has_subscription': false,
        'username': 'local',
        'status': 'local_profile',
        'is_local_profile': true,
        'can_claim_test': false,
        'can_renew': false,
        'total_gb': 0,
        'remaining_gb': 0,
        'expire_days': 0,
      };
    });
    _showToast('از اینجا کانفیگ خودتان را اضافه کنید', isError: false);
  }

  /// خروج کامل از نشست فعلی و برگشت به صفحه ورود
  Future<void> _returnToLoginScreen() async {
    final prefs = await SharedPreferences.getInstance();
    await _clearActiveSession(prefs, stopVpn: true);
    await prefs.setBool('guest_local_session', false);
    if (mounted) {
      setState(() {
        _guestLocalSession = false;
        _authGate = 'choose';
        _mainTabIndex = 0;
      });
    }
  }

  /// برای خرید/فروشگاه وقتی حساب نیست: منوی ورود یا ثبت‌نام (نه فقط toast)
  Future<void> _promptAccountGate({String? message}) async {
    if (!mounted) return;
    final t = ui;
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: t.sheet,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40, height: 4,
                    decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(4)),
                  ),
                ),
                const SizedBox(height: 14),
                Text('برای ادامه، حساب jetvpn لازم است',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: t.text, fontWeight: FontWeight.w900, fontSize: 16)),
                const SizedBox(height: 8),
                Text(
                  message ?? 'خرید و تمدید فقط با حساب انجام می‌شود. اگر حساب ندارید، چند ثانیه ثبت‌نام کافی است.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: t.muted, fontSize: 12.5, height: 1.4),
                ),
                const SizedBox(height: 18),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: t.accent,
                    foregroundColor: Colors.black,
                    minimumSize: const Size(double.infinity, 48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () => Navigator.pop(ctx, 'login'),
                  child: const Text('نام کاربری و رمز دارم — ورود', style: TextStyle(fontWeight: FontWeight.w800)),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: t.accent,
                    minimumSize: const Size(double.infinity, 48),
                    side: BorderSide(color: t.accent.withOpacity(0.55)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () => Navigator.pop(ctx, 'register'),
                  child: const Text('حساب ندارم — ثبت‌نام', style: TextStyle(fontWeight: FontWeight.w800)),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text('الان نه', style: TextStyle(color: t.muted)),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (choice == 'login' || choice == 'register') {
      await _returnToLoginScreen();
      if (!mounted) return;
      setState(() => _authGate = choice!);
    }
  }

  /// برگشت از کانفیگ شخصی به سرورهای حساب jetvpn (اگر وارد حساب شده باشد)
  Future<void> _switchBackToJetAccountServers() async {
    if (savedUser == null || savedPass == null) {
      _showToast('ابتدا وارد حساب jetvpn شوید', isError: true);
      return;
    }
    _showToast('در حال بارگذاری سرورهای حساب…', isError: false);
    setState(() {
      _activeConfigSource = 'jet_account';
      _activeLocalConfigId = null;
    });
    await _persistLocalConfigsMeta();
    await _fetchUserData(savedUser!, savedPass!, isManualRefresh: true, doPingOnLoad: false);
    _showToast('سرورهای حساب jetvpn فعال شد', isError: false);
  }

  Future<void> _clearGuestLocalSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('guest_local_session', false);
    if (mounted) {
      setState(() => _guestLocalSession = false);
    } else {
      _guestLocalSession = false;
    }
  }

  Future<void> _loadLocalConfigsFromPrefs(SharedPreferences prefs) async {
    try {
      final rawMeta = prefs.getString('local_configs_v1') ?? '';
      final list = <Map<String, dynamic>>[];
      if (rawMeta.isNotEmpty) {
        final dec = json.decode(rawMeta);
        if (dec is List) {
          for (final e in dec) {
            if (e is! Map) continue;
            final m = Map<String, dynamic>.from(e);
            final id = '${m['id'] ?? ''}'.trim();
            if (id.isEmpty) continue;
            // مهاجرت: raw داخل prefs → Secure Storage
            final legacyRaw = '${m['raw'] ?? ''}';
            if (legacyRaw.isNotEmpty) {
              var migrated = false;
              try {
                await _secureStore.write(key: 'lc_raw_$id', value: legacyRaw);
                migrated = true;
              } catch (err) {
                debugPrint('secure migrate: $err');
              }
              if (migrated) m.remove('raw');
            }
            list.add(m);
          }
        }
      }
      final src = prefs.getString('active_config_source') ?? 'jet_account';
      final aid = prefs.getString('active_local_config_id');
      final cleaned = list.take(_kMaxLocalConfigs).toList();
      // ذخیرهٔ متای بدون raw
      await prefs.setString('local_configs_v1', json.encode(cleaned));
      if (mounted) {
        setState(() {
          _localConfigs = cleaned;
          _activeConfigSource = (src == 'local_config') ? 'local_config' : 'jet_account';
          _activeLocalConfigId = (aid != null && aid.isNotEmpty) ? aid : null;
        });
      } else {
        _localConfigs = cleaned;
        _activeConfigSource = (src == 'local_config') ? 'local_config' : 'jet_account';
        _activeLocalConfigId = (aid != null && aid.isNotEmpty) ? aid : null;
      }
    } catch (e) {
      debugPrint('loadLocalConfigs: $e');
    }
  }

  Future<void> _persistLocalConfigsMeta() async {
    final prefs = await SharedPreferences.getInstance();
    // فقط متا — بدون raw
    final meta = _localConfigs.map((e) {
      final m = Map<String, dynamic>.from(e);
      m.remove('raw');
      return m;
    }).toList();
    await prefs.setString('local_configs_v1', json.encode(meta));
    await prefs.setString('active_config_source', _activeConfigSource);
    if (_activeLocalConfigId != null && _activeLocalConfigId!.isNotEmpty) {
      await prefs.setString('active_local_config_id', _activeLocalConfigId!);
    } else {
      await prefs.remove('active_local_config_id');
    }
  }

  Future<String> _readLocalRaw(String id) async {
    try {
      return (await _secureStore.read(key: 'lc_raw_$id')) ?? '';
    } catch (e) {
      debugPrint('readLocalRaw: $e');
      return '';
    }
  }

  Future<void> _writeLocalRaw(String id, String raw) async {
    await _secureStore.write(key: 'lc_raw_$id', value: raw);
  }

  Future<void> _deleteLocalRaw(String id) async {
    try {
      await _secureStore.delete(key: 'lc_raw_$id');
    } catch (_) {}
  }

  String _detectLocalConfigType(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return 'empty';
    final lines = s
        .split(RegExp(r'\r?\n'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final hasShare = lines.any((l) {
      final x = l.toLowerCase();
      return x.startsWith('vless://') ||
          x.startsWith('vmess://') ||
          x.startsWith('trojan://') ||
          x.startsWith('ss://');
    });
    if (hasShare) return 'share_links';
    final onlyHttp = lines.isNotEmpty &&
        lines.every((l) {
          final x = l.toLowerCase();
          return x.startsWith('http://') || x.startsWith('https://');
        });
    if (onlyHttp) {
      // فقط HTTPS پذیرفته می‌شود
      final allHttps = lines.every((l) => l.toLowerCase().startsWith('https://'));
      return allHttps ? 'subscription_url' : 'insecure_http';
    }
    final lower = s.toLowerCase();
    if (lower.startsWith('http://')) return 'insecure_http';
    if (lower.startsWith('https://')) return 'subscription_url';
    return 'unknown';
  }

  int _countShareLinksInRaw(String raw) {
    return RegExp(
      r'(?:vless|vmess|trojan|ss)://[^\s]+',
      caseSensitive: false,
    ).allMatches(raw).length;
  }

  String _defaultNameForLocalRaw(String raw, String type) {
    if (type == 'subscription_url') {
      try {
        final u = Uri.parse(raw.trim().split(RegExp(r'\r?\n')).first.trim());
        final host = u.host;
        if (host.isNotEmpty) return 'ساب · $host';
      } catch (_) {}
      return 'لینک اشتراک';
    }
    final m = RegExp(r'#(.*)').firstMatch(raw);
    if (m != null) {
      final frag = Uri.decodeComponent(m.group(1)!.trim());
      if (frag.isNotEmpty && frag.length <= 40) return frag;
    }
    final n = _countShareLinksInRaw(raw);
    if (n > 1) return 'چند سرور ($n)';
    return 'کانفیگ شخصی';
  }

  Future<void> _addLocalConfig({required String name, required String raw}) async {
    final cleaned = raw.trim();
    if (cleaned.isEmpty) {
      _showToast('متن کانفیگ خالی است', isError: true);
      return;
    }
    if (_localConfigs.length >= _kMaxLocalConfigs) {
      _showToast('حداکثر $_kMaxLocalConfigs پروفایل شخصی مجاز است', isError: true);
      return;
    }
    final type = _detectLocalConfigType(cleaned);
    if (type == 'insecure_http') {
      _showToast('فقط لینک اشتراک HTTPS مجاز است (HTTP پذیرفته نمی‌شود)', isError: true);
      return;
    }
    if (type == 'empty' || type == 'unknown') {
      _showToast(
        'فرمت پشتیبانی‌شده نیست.\nلینک اشتراک HTTPS یا لینک‌های vless/vmess/trojan/ss را وارد کنید.',
        isError: true,
      );
      return;
    }
    final id = 'lc_${DateTime.now().millisecondsSinceEpoch}_${_localConfigs.length}';
    final displayName = name.trim().isEmpty ? _defaultNameForLocalRaw(cleaned, type) : name.trim();
    try {
      await _writeLocalRaw(id, cleaned);
    } catch (e) {
      _showToast('خطا در ذخیره امن کانفیگ', isError: true);
      debugPrint('writeLocalRaw: $e');
      return;
    }
    final entry = <String, dynamic>{
      'id': id,
      'name': displayName,
      'type': type,
      'created_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
      'link_count': type == 'share_links' ? _countShareLinksInRaw(cleaned) : 1,
    };
    setState(() {
      _localConfigs = [..._localConfigs, entry];
    });
    await _persistLocalConfigsMeta();
    _showToast('پروفایل «$displayName» ذخیره شد');
  }

  Future<void> _renameLocalConfig(String id, String newName) async {
    final n = newName.trim();
    if (n.isEmpty) {
      _showToast('نام نمی‌تواند خالی باشد', isError: true);
      return;
    }
    final idx = _localConfigs.indexWhere((e) => '${e['id']}' == id);
    if (idx < 0) return;
    setState(() {
      final m = Map<String, dynamic>.from(_localConfigs[idx]);
      m['name'] = n;
      m['updated_at'] = DateTime.now().toIso8601String();
      _localConfigs = [..._localConfigs]..[idx] = m;
    });
    await _persistLocalConfigsMeta();
  }

  Future<void> _deleteLocalConfig(String id) async {
    await _deleteLocalRaw(id);
    setState(() {
      _localConfigs = _localConfigs.where((e) => '${e['id']}' != id).toList();
      if (_activeLocalConfigId == id) {
        _activeLocalConfigId = null;
        if (_activeConfigSource == 'local_config') {
          _activeConfigSource = 'jet_account';
        }
      }
    });
    await _persistLocalConfigsMeta();
    _showToast('پروفایل شخصی حذف شد');
  }

  /// تبدیل لینک‌های share به ServerModel (همان مدل فعلی اپ)
  List<ServerModel> _serverModelsFromShareRaw(String raw) {
    final out = <ServerModel>[];
    final re = RegExp(r'(?:vless|vmess|trojan|ss)://[^\s]+', caseSensitive: false);
    for (final m in re.allMatches(raw)) {
      final url = m.group(0)!.trim();
      if (url.isEmpty) continue;
      String name = 'سرور';
      String host = '';
      int port = 443;
      String protocol = 'VPN';
      try {
        final lower = url.toLowerCase();
        if (lower.startsWith('vmess://')) {
          protocol = 'VMESS';
          final b64 = url.substring(8);
          var pad = b64;
          while (pad.length % 4 != 0) {
            pad += '=';
          }
          final dec = utf8.decode(base64Decode(pad.replaceAll('-', '+').replaceAll('_', '/')));
          final j = jsonDecode(dec);
          if (j is Map) {
            name = '${j['ps'] ?? j['name'] ?? 'سرور VMess'}';
            host = '${j['add'] ?? ''}';
            port = int.tryParse('${j['port'] ?? 443}') ?? 443;
          }
        } else {
          final parsed = Uri.parse(url);
          protocol = (parsed.scheme).toUpperCase();
          host = parsed.host;
          port = parsed.hasPort ? parsed.port : 443;
          if (parsed.fragment.isNotEmpty) {
            name = Uri.decodeComponent(parsed.fragment);
          }
        }
      } catch (_) {}
      if (name.trim().isEmpty) name = host.isNotEmpty ? host : 'سرور';
      try {
        final parsedConfig = V2ray.parseFromURL(url).getFullConfiguration();
        if (parsedConfig.trim().isEmpty) continue;
      } catch (_) {
        continue;
      }
      out.add(ServerModel(
        name: name,
        host: host,
        port: port <= 0 ? 443 : port,
        protocol: protocol,
        config: url,
      ));
    }
    return out;
  }

  Future<List<ServerModel>> _serverModelsFromSubscriptionUrl(String url) async {
    final u = url.trim();
    if (!u.toLowerCase().startsWith('https://')) {
      throw Exception('فقط HTTPS');
    }
    final uri = Uri.parse(u);
    if (uri.host.isEmpty || uri.userInfo.isNotEmpty) {
      throw Exception('آدرس اشتراک معتبر نیست');
    }
    final client = http.Client();
    try {
      var currentUri = uri;
      http.StreamedResponse? response;
      for (var redirect = 0; redirect <= 5; redirect++) {
        if (currentUri.scheme.toLowerCase() != 'https' || currentUri.host.isEmpty) {
          throw Exception('تغییر مسیر به آدرس غیر HTTPS مجاز نیست');
        }
        final req = http.Request('GET', currentUri)..followRedirects = false;
        req.headers['User-Agent'] = _clientUserAgent();
        req.headers['Accept'] = '*/*';
        final streamed = await client.send(req).timeout(const Duration(seconds: 20));
        if (streamed.statusCode >= 300 && streamed.statusCode < 400) {
          final location = streamed.headers['location'];
          await streamed.stream.drain<void>();
          if (location == null || redirect == 5) {
            throw Exception('تغییر مسیر اشتراک نامعتبر یا بیش از حد مجاز است');
          }
          currentUri = currentUri.resolve(location);
          if (currentUri.scheme.toLowerCase() != 'https' || currentUri.host.isEmpty) {
            throw Exception('تغییر مسیر به آدرس غیر HTTPS مجاز نیست');
          }
          continue;
        }
        response = streamed;
        break;
      }
      if (response == null) throw Exception('دریافت اشتراک ناموفق بود');
      final body = await response.stream.bytesToString().timeout(const Duration(seconds: 20));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('HTTP ${response.statusCode}');
      }
      var text = body.trim();
      // ساب اغلب base64 است
      if (!RegExp(r'(?:vless|vmess|trojan|ss)://', caseSensitive: false).hasMatch(text)) {
        try {
          var b64 = text.replaceAll(RegExp(r'\s'), '');
          b64 = b64.replaceAll('-', '+').replaceAll('_', '/');
          while (b64.length % 4 != 0) {
            b64 += '=';
          }
          final dec = utf8.decode(base64Decode(b64));
          if (dec.trim().isNotEmpty) text = dec;
        } catch (_) {}
      }
      final servers = _serverModelsFromShareRaw(text);
      if (servers.isEmpty) {
        throw Exception('در پاسخ اشتراک لینک معتبری نبود');
      }
      return servers;
    } finally {
      client.close();
    }
  }

  Future<List<ServerModel>> _resolveLocalConfigServers(Map<String, dynamic> item) async {
    final id = '${item['id']}';
    final type = '${item['type'] ?? ''}';
    final raw = await _readLocalRaw(id);
    if (raw.trim().isEmpty) {
      throw Exception('متن کانفیگ یافت نشد');
    }
    if (type == 'subscription_url' || raw.trim().toLowerCase().startsWith('https://')) {
      final firstLine = raw.trim().split(RegExp(r'\r?\n')).first.trim();
      return _serverModelsFromSubscriptionUrl(firstLine);
    }
    return _serverModelsFromShareRaw(raw);
  }

  /// بروزرسانی فقط یک پروفایل شخصی (لینک اشتراک HTTPS) — بدون تماس با API جت
  Future<void> _refreshLocalConfigProfile(Map<String, dynamic> item, {bool silent = false}) async {
    final id = '${item['id']}';
    final name = '${item['name'] ?? 'پروفایل'}';
    final type = '${item['type'] ?? ''}';
    final rawProbe = await _readLocalRaw(id);
    final isSub = type == 'subscription_url' ||
        rawProbe.trim().toLowerCase().startsWith('https://');
    if (!isSub) {
      if (!silent) {
        _showToast('این پروفایل لینک اشتراک نیست؛ بروزرسانی آنلاین ندارد', isError: false);
      }
      return;
    }
    if (!silent) {
      _showToast('بروزرسانی «$name»…', isError: false);
    }
    if (mounted) {
      setState(() {
        isRefreshingServers = true;
      });
    }
    try {
      final servers = await _resolveLocalConfigServers(item);
      if (servers.isEmpty) {
        _showToast('بعد از بروزرسانی سروری پیدا نشد', isError: true);
        return;
      }
      // اگر همین پروفایل الان فعال است، فقط لیست سرور شخصی را عوض کن — نه اشتراک جت
      if (_activeConfigSource == 'local_config' && _activeLocalConfigId == id) {
        if (!mounted) return;
        setState(() {
          serverList = servers;
          if (selectedServerIndex >= servers.length) {
            selectedServerIndex = 0;
          }
          if (userData != null && userData!['is_local_profile'] == true) {
            userData = Map<String, dynamic>.from(userData!)
              ..['servers_count'] = servers.length;
          }
        });
        _showToast('«$name» بروزرسانی شد · ${servers.length} سرور');
      } else {
        _showToast('«$name» آماده است · ${servers.length} سرور — برای استفاده «اعمال» را بزنید');
      }
    } catch (e) {
      debugPrint('refreshLocalConfig: $e');
      _showToast('بروزرسانی کانفیگ شخصی ناموفق بود', isError: true);
    } finally {
      if (mounted) {
        setState(() {
          isRefreshingServers = false;
        });
      }
    }
  }

  Widget _buildSourceSwitchRow(JetUiTheme t) {
    final hasJet = savedUser != null && savedPass != null && !_guestLocalSession;
    final hasLocal = _localConfigs.isNotEmpty;
    final showSwitch = hasJet && hasLocal;

    if (!showSwitch) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            _activeConfigSource == 'local_config' ? Icons.folder_shared_rounded : Icons.verified_user_rounded,
            size: 14,
            color: _activeConfigSource == 'local_config' ? const Color(0xFFA78BFA) : t.accent,
          ),
          const SizedBox(width: 6),
          Text(
            _activeConfigSource == 'local_config' ? 'منبع اتصال: کانفیگ شخصی' : 'منبع اتصال: حساب jetvpn',
            style: TextStyle(
              color: _activeConfigSource == 'local_config' ? const Color(0xFFC4B5FD) : t.accent,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      );
    }

    Widget chip(String label, bool selected, VoidCallback onTap, Color color) {
      return Expanded(
        child: InkWell(
          onTap: selected ? null : onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: selected ? color.withOpacity(0.18) : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: selected ? color.withOpacity(0.55) : Colors.white12),
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: selected ? color : Colors.white54,
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        Text(
          'منبع اتصال',
          style: TextStyle(color: t.muted, fontSize: 10.5, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            chip(
              'حساب jetvpn',
              _activeConfigSource != 'local_config',
              () => _switchToJetSource(),
              t.accent,
            ),
            const SizedBox(width: 8),
            chip(
              'کانفیگ شخصی',
              _activeConfigSource == 'local_config',
              () => _switchToLastLocalSource(),
              const Color(0xFFA78BFA),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _switchToJetSource() async {
    if (savedUser == null || savedPass == null) {
      await _promptAccountGate(message: 'برای منبع jetvpn وارد حساب شوید.');
      return;
    }
    if (_activeConfigSource != 'local_config') return;
    try {
      await _activateProfile(savedUser!, savedPass!, fetch: true);
      if (!mounted) return;
      setState(() {
        _activeConfigSource = 'jet_account';
        _activeLocalConfigId = null;
        _guestLocalSession = false;
      });
      await _persistLocalConfigsMeta();
      _showToast('منبع: حساب jetvpn');
    } catch (e) {
      _showToast('بازگشت به jetvpn ناموفق بود', isError: true);
    }
  }

  Future<void> _switchToLastLocalSource() async {
    if (_localConfigs.isEmpty) {
      _showToast('کانفیگ شخصی ذخیره نشده', isError: true);
      return;
    }
    Map<String, dynamic>? item;
    if (_activeLocalConfigId != null) {
      for (final e in _localConfigs) {
        if ('${e['id']}' == _activeLocalConfigId) {
          item = e;
          break;
        }
      }
    }
    item ??= _localConfigs.last;
    await _applyLocalConfigProfile(item);
  }

  /// دکمه خانه: جت → API جت؛ کانفیگ شخصی فعال → فقط همان پروفایل محلی
  Future<void> _onHomeRefreshTap() async {
    if (isLoading || isRefreshingServers) return;
    if (_activeConfigSource == 'local_config' &&
        _activeLocalConfigId != null &&
        _activeLocalConfigId!.isNotEmpty) {
      Map<String, dynamic>? item;
      for (final e in _localConfigs) {
        if ('${e['id']}' == _activeLocalConfigId) {
          item = e;
          break;
        }
      }
      if (item == null) {
        _showToast('پروفایل شخصی فعال پیدا نشد', isError: true);
        return;
      }
      await _refreshLocalConfigProfile(item);
      return;
    }
    if (savedUser != null && savedPass != null && !_guestLocalSession) {
      await _fetchUserData(savedUser!, savedPass!, isManualRefresh: true);
      return;
    }
    _showToast('اشتراک فعالی برای بروزرسانی نیست', isError: false);
  }

  /// اعمال پروفایل شخصی روی serverList — بدون تغییر منطق startV2Ray
  Future<void> _applyLocalConfigProfile(Map<String, dynamic> item) async {
    final id = '${item['id']}';
    final name = '${item['name'] ?? ''}';
    _showToast('در حال آماده‌سازی سرورها…', isError: false);
    try {
      final servers = await _resolveLocalConfigServers(item);
      if (servers.isEmpty) {
        _showToast('سروری از این پروفایل استخراج نشد', isError: true);
        return;
      }
      // قطع اتصال قبلی قبل از سوئیچ منبع (مثل تعویض پروفایل JET)
      _verifyGen++;
      _recoveryGen++;
      _userWantsConnected = false;
      _weInitiatedStop = true;
      _stopHealthWatch();
      try {
        await flutterV2ray.stopV2Ray();
      } catch (_) {}

      if (!mounted) return;
      setState(() {
        _activeConfigSource = 'local_config';
        _activeLocalConfigId = id;
        serverList = servers;
        selectedServerIndex = 0;
        activePing = -1;
        _connectionVerified = false;
        _uiForceDisconnected = true;
        isConnecting = false;
        // برای مهمان: userData محلی نگه دار
        if (savedUser == null) {
          userData = {
            'ok': true,
            'has_subscription': true,
            'username': name.isNotEmpty ? name : 'local',
            'status': 'local_profile',
            'is_local_profile': true,
            'can_claim_test': false,
            'can_renew': false,
            'total_gb': 0,
            'remaining_gb': 0,
            'expire_days': 0,
            'servers_count': servers.length,
          };
          _guestLocalSession = true;
        }
      });
      await _persistLocalConfigsMeta();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('guest_local_session', savedUser == null);
      _showToast('«$name» اعمال شد · ${servers.length} سرور — از خانه وصل شوید');
    } catch (e) {
      debugPrint('applyLocalConfig: $e');
      _showToast('اعمال ناموفق: $e', isError: true);
    }
  }


  /// استخراج متن کانفیگ از خروجی QR / فایل
  String? _extractConfigPayload(String? raw) {
    if (raw == null) return null;
    final s = raw.trim();
    if (s.isEmpty) return null;
    // چند خط یا یک لینک
    final type = _detectLocalConfigType(s);
    if (type == 'share_links' || type == 'subscription_url') return s;
    // شاید QR فقط یک قطعه باشد
    if (RegExp(r'(?:vless|vmess|trojan|ss)://', caseSensitive: false).hasMatch(s)) {
      return s;
    }
    if (s.toLowerCase().startsWith('https://')) return s;
    return null;
  }

  Future<String?> _scanQrWithCamera() async {
    if (!mounted) return null;
    final result = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => const _JetQrScanPage(),
      ),
    );
    return _extractConfigPayload(result);
  }

  Future<String?> _pickQrFromGallery() async {
    try {
      final picker = ImagePicker();
      final file = await picker.pickImage(source: ImageSource.gallery, imageQuality: 95);
      if (file == null) return null;
      final controller = MobileScannerController();
      try {
        final capture = await controller.analyzeImage(file.path);
        if (capture == null || capture.barcodes.isEmpty) {
          _showToast('در این تصویر کد QR معتبری پیدا نشد', isError: true);
          return null;
        }
        for (final b in capture.barcodes) {
          final raw = b.rawValue ?? b.displayValue;
          final ok = _extractConfigPayload(raw);
          if (ok != null) return ok;
        }
        _showToast('QR پیدا شد ولی کانفیگ/لینک پشتیبانی‌شده نبود', isError: true);
        return null;
      } finally {
        await controller.dispose();
      }
    } catch (e) {
      debugPrint('pickQrGallery: $e');
      _showToast('خواندن تصویر ناموفق بود', isError: true);
      return null;
    }
  }

  Future<String?> _pickConfigFromFile() async {
    try {
      final res = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['txt', 'conf', 'json', 'sub', 'yaml', 'yml'],
        withData: true,
      );
      if (res == null || res.files.isEmpty) return null;
      final f = res.files.first;
      String? text;
      if (f.bytes != null && f.bytes!.isNotEmpty) {
        text = utf8.decode(f.bytes!, allowMalformed: true);
      } else if (f.path != null && f.path!.isNotEmpty) {
        text = await File(f.path!).readAsString();
      }
      final ok = _extractConfigPayload(text);
      if (ok == null) {
        _showToast('محتوای فایل به‌عنوان کانفیگ شناخته نشد', isError: true);
      }
      return ok;
    } catch (e) {
      debugPrint('pickConfigFile: $e');
      _showToast('باز کردن فایل ناموفق بود', isError: true);
      return null;
    }
  }

  void _showAddLocalConfigSheet() {
    final t = ui;
    final nameCtrl = TextEditingController();
    final rawCtrl = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: t.sheet,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: StatefulBuilder(
            builder: (ctx, setSheet) {
              Future<void> fillFrom(Future<String?> Function() source) async {
                final payload = await source();
                if (payload == null || payload.isEmpty) return;
                setSheet(() {
                  rawCtrl.text = payload;
                });
                _showToast('متن کانفیگ در کادر قرار گرفت — ذخیره را بزنید');
              }

              return Padding(
                padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + MediaQuery.of(ctx).viewInsets.bottom),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 40, height: 4,
                          decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(4)),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text('افزودن کانفیگ شخصی', textAlign: TextAlign.center,
                          style: TextStyle(color: t.text, fontWeight: FontWeight.w900, fontSize: 16)),
                      const SizedBox(height: 6),
                      Text(
                        'لینک اشتراک HTTPS یا لینک‌های vless · vmess · trojan · ss\nچند لینک در یک پروفایل = چند سرور',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: t.muted, fontSize: 12, height: 1.4),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => fillFrom(_scanQrWithCamera),
                              icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
                              label: const Text('اسکن QR', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: t.accent,
                                side: BorderSide(color: t.accent.withOpacity(0.5)),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => fillFrom(_pickQrFromGallery),
                              icon: const Icon(Icons.photo_library_outlined, size: 18),
                              label: const Text('گالری', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFFA78BFA),
                                side: const BorderSide(color: Color(0xFFA78BFA)),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => fillFrom(_pickConfigFromFile),
                              icon: const Icon(Icons.insert_drive_file_outlined, size: 18),
                              label: const Text('فایل', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: t.success,
                                side: BorderSide(color: t.success.withOpacity(0.55)),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: nameCtrl,
                        style: TextStyle(color: t.text),
                        decoration: InputDecoration(
                          labelText: 'نام نمایشی (اختیاری)',
                          labelStyle: TextStyle(color: t.muted),
                          filled: true,
                          fillColor: t.card,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: rawCtrl,
                        style: TextStyle(color: t.text, fontSize: 12.5),
                        minLines: 5,
                        maxLines: 10,
                        decoration: InputDecoration(
                          labelText: 'متن کانفیگ یا لینک',
                          alignLabelWithHint: true,
                          labelStyle: TextStyle(color: t.muted),
                          filled: true,
                          fillColor: t.card,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                      const SizedBox(height: 14),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: t.accent,
                          foregroundColor: Colors.black,
                          minimumSize: const Size(double.infinity, 48),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: () async {
                          Navigator.pop(ctx);
                          await _addLocalConfig(name: nameCtrl.text, raw: rawCtrl.text);
                        },
                        child: const Text('بررسی و ذخیره', style: TextStyle(fontWeight: FontWeight.w900)),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'اسکن / گالری / فایل فقط کادر را پر می‌کنند؛ بعد از بررسی، ذخیره را بزنید.\nذخیره در حافظه امن · فقط لینک اشتراک HTTPS',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: t.muted, fontSize: 11, height: 1.35),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  void _showRenameLocalConfigDialog(Map<String, dynamic> item) {
    final t = ui;
    final ctrl = TextEditingController(text: '${item['name'] ?? ''}');
    showDialog<void>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: t.sheet,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: const Text('تغییر نام پروفایل', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          content: TextField(
            controller: ctrl,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(hintText: 'نام جدید', hintStyle: TextStyle(color: Colors.white38)),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف', style: TextStyle(color: Colors.grey))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: t.accent, foregroundColor: Colors.black),
              onPressed: () async {
                Navigator.pop(ctx);
                await _renameLocalConfig('${item['id']}', ctrl.text);
              },
              child: const Text('ذخیره'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMyConfigsTab(BuildContext context) {
    final t = ui;
    final pad = _idealHPad(context);
    final hasJet = savedUser != null && savedPass != null;

    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: _idealContentMaxWidth(context)),
          child: ListView(
            padding: EdgeInsets.fromLTRB(pad, 14, pad, 24),
            children: [
              Text('مدیریت کانفیگ', textAlign: TextAlign.center,
                  style: TextStyle(color: t.text, fontSize: 18, fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Text(
                'حساب jetvpn و کانفیگ‌های شخصی جدا از هم مدیریت می‌شوند',
                textAlign: TextAlign.center,
                style: TextStyle(color: t.muted, fontSize: 12, height: 1.35),
              ),
              const SizedBox(height: 16),

              // ── بخش حساب JET ──
              Row(
                children: [
                  Icon(Icons.verified_user_rounded, color: t.accent, size: 18),
                  const SizedBox(width: 8),
                  Text('حساب jetvpn', style: TextStyle(color: t.text, fontWeight: FontWeight.w800, fontSize: 14)),
                ],
              ),
              const SizedBox(height: 8),
              if (hasJet)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: t.card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: t.accent.withOpacity(0.35)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              savedUser ?? '',
                              style: TextStyle(color: t.text, fontWeight: FontWeight.w800, fontSize: 14),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: t.success.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text('حساب فعال', style: TextStyle(color: t.success, fontSize: 10, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'سرورهای این حساب بعد از ورود از اینترنت دریافت می‌شوند. حذف نام کاربری ذخیره‌شده روی گوشی، اشتراک شما را از بین نمی‌برد.',
                        style: TextStyle(color: t.muted, fontSize: 11.5, height: 1.35),
                      ),
                      if (_activeConfigSource == 'local_config') ...[
                        const SizedBox(height: 10),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: t.accent,
                            foregroundColor: Colors.black,
                            minimumSize: const Size(double.infinity, 42),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: _switchBackToJetAccountServers,
                          icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                          label: const Text('بازگشت به سرورهای حساب jetvpn', style: TextStyle(fontWeight: FontWeight.w800)),
                        ),
                      ],
                      // اشتراک‌های ذخیره‌شده روی گوشی — اعمال / کپی
                      if (profiles.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(
                          'اشتراک‌های ذخیره‌شده (${profiles.length})',
                          style: TextStyle(color: t.text, fontWeight: FontWeight.w700, fontSize: 12.5),
                        ),
                        const SizedBox(height: 6),
                        ...profiles.map((pr) {
                          final u = pr['username'] ?? '';
                          final label = (pr['label'] ?? u).toString();
                          final isActive = savedUser != null && savedUser == u && _activeConfigSource == 'jet_account';
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Container(
                              padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                              decoration: BoxDecoration(
                                color: t.card.withOpacity(0.9),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isActive ? t.accent.withOpacity(0.55) : t.cardBorder,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    isActive ? Icons.check_circle_rounded : Icons.person_outline_rounded,
                                    size: 20,
                                    color: isActive ? t.success : t.muted,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(label, style: TextStyle(color: t.text, fontWeight: FontWeight.w800, fontSize: 13)),
                                        Text(u, style: TextStyle(color: t.muted, fontSize: 11)),
                                      ],
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: isActive
                                        ? null
                                        : () async {
                                            final pw = pr['password'] ?? '';
                                            if (u.isEmpty || pw.isEmpty) return;
                                            await _activateProfile(u, pw, fetch: true);
                                            if (mounted) {
                                              setState(() {
                                                _activeConfigSource = 'jet_account';
                                                _activeLocalConfigId = null;
                                              });
                                            }
                                            await _persistLocalConfigsMeta();
                                            _showToast('اشتراک «$label» فعال شد');
                                          },
                                    child: Text(
                                      isActive ? 'فعال' : 'اعمال',
                                      style: TextStyle(
                                        color: isActive ? t.success : t.accent,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'کپی نام کاربری',
                                    onPressed: () async {
                                      await Clipboard.setData(ClipboardData(text: u));
                                      _showToast('نام کاربری کپی شد');
                                    },
                                    icon: Icon(Icons.copy_rounded, size: 18, color: t.muted),
                                  ),
                                  if (isActive)
                                    IconButton(
                                      tooltip: 'کپی لینک اشتراک',
                                      onPressed: () async {
                                        final sub = '${userData?['subscription_url'] ?? userData?['sub_link'] ?? ''}'.trim();
                                        if (sub.isEmpty) {
                                          _showToast('لینک اشتراک در دسترس نیست', isError: true);
                                          return;
                                        }
                                        await Clipboard.setData(ClipboardData(text: sub));
                                        _showToast('لینک اشتراک کپی شد');
                                      },
                                      icon: Icon(Icons.share_rounded, size: 18, color: t.accent),
                                    ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ],
                      // فهرست سرورهای حساب فعال — کشویی
                      if (serverList.isNotEmpty && _activeConfigSource == 'jet_account') ...[
                        const SizedBox(height: 8),
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => setState(() => _jetServersExpanded = !_jetServersExpanded),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                              child: Row(
                                children: [
                                  Icon(
                                    _jetServersExpanded ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                                    color: t.accent,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      'سرورهای این اشتراک (${serverList.length})',
                                      style: TextStyle(color: t.text, fontWeight: FontWeight.w700, fontSize: 12.5),
                                    ),
                                  ),
                                  Text(
                                    _jetServersExpanded ? 'بستن' : 'نمایش',
                                    style: TextStyle(color: t.muted, fontSize: 11.5),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        if (_jetServersExpanded)
                          ...serverList.map((s) => Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: t.card.withOpacity(0.85),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: t.cardBorder),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(Icons.dns_rounded, size: 18, color: t.accent),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          s.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(color: t.text, fontSize: 12.5, fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                      Text(s.protocol, style: TextStyle(color: t.muted, fontSize: 10.5)),
                                    ],
                                  ),
                                ),
                              )),
                      ] else if (_activeConfigSource == 'jet_account' && savedUser != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          'برای دیدن سرورها از خانه بروزرسانی را بزنید.',
                          style: TextStyle(color: t.muted, fontSize: 11.5, height: 1.35),
                        ),
                      ],
                      if (profiles.length > 1) ...[
                        const SizedBox(height: 10),
                        Text('پروفایل‌های ذخیره‌شده روی این گوشی: ${profiles.length}',
                            style: TextStyle(color: t.muted, fontSize: 11)),
                      ],
                    ],
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: t.card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: t.cardBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('وارد حساب jetvpn نشده‌اید',
                          style: TextStyle(color: t.text, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      Text(
                        'برای خرید و تمدید باید وارد حساب شوید. با کانفیگ شخصی می‌توانید بدون حساب وصل شوید.',
                        style: TextStyle(color: t.muted, fontSize: 11.5, height: 1.35),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton(
                        onPressed: _returnToLoginScreen,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: t.accent,
                          side: BorderSide(color: t.accent.withOpacity(0.5)),
                          minimumSize: const Size(double.infinity, 42),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text('رفتن به صفحه ورود / ثبت‌نام'),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 20),

              // ── بخش شخصی ──
              Row(
                children: [
                  Icon(Icons.folder_shared_rounded, color: const Color(0xFFA78BFA), size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('کانفیگ‌های شخصی',
                        style: TextStyle(color: t.text, fontWeight: FontWeight.w800, fontSize: 14)),
                  ),
                  Text('${_localConfigs.length}/$_kMaxLocalConfigs',
                      style: TextStyle(color: t.muted, fontSize: 12)),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'چند لینک را در یک پروفایل بگذارید تا همه با هم ذخیره شوند. با زدن «اعمال»، همان‌ها در خانه برای اتصال آماده می‌شوند.',
                style: TextStyle(color: t.muted, fontSize: 11.5, height: 1.35),
              ),
              const SizedBox(height: 10),

              Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: _localConfigs.length >= _kMaxLocalConfigs
                      ? () => _showToast('سقف $_kMaxLocalConfigs پروفایل پر است', isError: true)
                      : _showAddLocalConfigSheet,
                  child: Ink(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: LinearGradient(
                        colors: [t.accent.withOpacity(0.9), const Color(0xFF7C3AED).withOpacity(0.85)],
                      ),
                    ),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 14, horizontal: 14),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_circle_outline, color: Colors.white),
                          SizedBox(width: 8),
                          Text('افزودن کانفیگ شخصی',
                              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              if (_localConfigs.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    'هنوز چیزی اضافه نکرده‌اید.\nلینک اشتراک (https) یا لینک‌های vless / vmess / trojan / ss را وارد کنید.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: t.muted, fontSize: 12.5, height: 1.45),
                  ),
                )
              else
                ..._localConfigs.map((item) {
                  final id = '${item['id']}';
                  final name = '${item['name'] ?? 'بدون نام'}';
                  final type = '${item['type'] ?? ''}';
                  final linkCount = item['link_count'] is int
                      ? item['link_count'] as int
                      : int.tryParse('${item['link_count'] ?? 1}') ?? 1;
                  final typeLabel = type == 'subscription_url'
                      ? 'لینک اشتراک'
                      : (type == 'share_links' ? 'لینک سرور' : type);
                  final meta = type == 'share_links'
                      ? '$typeLabel · $linkCount سرور'
                      : typeLabel;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                      decoration: BoxDecoration(
                        color: t.card,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: t.cardBorder),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            type == 'subscription_url' ? Icons.link_rounded : Icons.dns_rounded,
                            color: const Color(0xFFA78BFA),
                            size: 22,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(name,
                                    style: TextStyle(color: t.text, fontWeight: FontWeight.w800, fontSize: 13.5)),
                                const SizedBox(height: 3),
                                Text(meta, style: TextStyle(color: t.muted, fontSize: 11.5)),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () => _applyLocalConfigProfile(item),
                            child: Text(
                              (_activeLocalConfigId == id && _activeConfigSource == 'local_config')
                                  ? 'اعمال‌شده'
                                  : 'اعمال',
                              style: TextStyle(
                                color: (_activeLocalConfigId == id && _activeConfigSource == 'local_config')
                                    ? t.success
                                    : t.accent,
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          if (type == 'subscription_url')
                            IconButton(
                              tooltip: 'بروزرسانی این اشتراک شخصی',
                              onPressed: (isLoading || isRefreshingServers)
                                  ? null
                                  : () => _refreshLocalConfigProfile(item),
                              icon: Icon(Icons.sync_rounded, color: t.success, size: 20),
                            ),
                          IconButton(
                            tooltip: 'کپی / اشتراک کانفیگ',
                            onPressed: () async {
                              final raw = await _readLocalRaw(id);
                              if (raw.trim().isEmpty) {
                                _showToast('متن کانفیگ پیدا نشد', isError: true);
                                return;
                              }
                              await Clipboard.setData(ClipboardData(text: raw));
                              _showToast('کانفیگ کپی شد — می‌توانید هرجا بچسبانید');
                            },
                            icon: Icon(Icons.ios_share_rounded, size: 18, color: t.accent),
                          ),
                          IconButton(
                            tooltip: 'تغییر نام',
                            onPressed: () => _showRenameLocalConfigDialog(item),
                            icon: Icon(Icons.edit_outlined, color: t.muted, size: 20),
                          ),
                          IconButton(
                            tooltip: 'حذف',
                            onPressed: () async {
                              final ok = await showDialog<bool>(
                                context: context,
                                builder: (ctx) => Directionality(
                                  textDirection: TextDirection.rtl,
                                  child: AlertDialog(
                                    backgroundColor: t.sheet,
                                    title: const Text('حذف پروفایل شخصی؟', style: TextStyle(color: Colors.white)),
                                    content: Text(
                                      '«$name» فقط از این گوشی حذف می‌شود و به حساب JET ربطی ندارد.',
                                      style: const TextStyle(color: Colors.white70, height: 1.4),
                                    ),
                                    actions: [
                                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
                                        onPressed: () => Navigator.pop(ctx, true),
                                        child: const Text('حذف'),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                              if (ok == true) await _deleteLocalConfig(id);
                            },
                            icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              const SizedBox(height: 18),
              if (_guestLocalSession || savedUser == null)
                TextButton.icon(
                  onPressed: _returnToLoginScreen,
                  icon: Icon(Icons.logout_rounded, color: t.muted, size: 18),
                  label: Text('خروج و بازگشت به صفحه ورود', style: TextStyle(color: t.muted, fontSize: 12.5)),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPhaseABottomBar(BuildContext context) {
    final t = ui;
    final inAppShell = (savedUser != null && userData != null) || _guestLocalSession;
    if (!inAppShell) return const SizedBox.shrink();

    Widget item({
      required int index,
      required IconData icon,
      required String label,
      bool prominent = false,
      bool badge = false,
    }) {
      final selected = _mainTabIndex == index;
      final color = selected ? t.accent : t.muted;
      return Expanded(
        child: InkWell(
          onTap: () {
            if (_mainTabIndex == index) return;
            setState(() => _mainTabIndex = index);
          },
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: prominent ? 6 : 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: EdgeInsets.all(prominent ? 8 : 4),
                      decoration: BoxDecoration(
                        color: selected && prominent ? t.accent.withOpacity(0.16) : Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                        border: selected && prominent
                            ? Border.all(color: t.accent.withOpacity(0.35))
                            : null,
                      ),
                      child: Icon(icon, size: prominent ? 26 : 22, color: color),
                    ),
                    if (badge)
                      Positioned(
                        right: -2,
                        top: -2,
                        child: Container(
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(
                            color: Colors.orangeAccent,
                            shape: BoxShape.circle,
                            border: Border.all(color: t.bg, width: 1),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: color,
                    fontSize: prominent ? 11 : 10,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Material(
      color: Colors.transparent,
      elevation: 0,
      child: SafeArea(
        top: false,
        child: Container(
          height: 64,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                const Color(0xFF0B1224).withOpacity(0.72),
                const Color(0xFF070B18).withOpacity(0.96),
              ],
            ),
            border: Border(
              top: BorderSide(color: t.accent.withOpacity(0.35), width: 1.1),
            ),
            boxShadow: [
              BoxShadow(
                color: t.accent.withOpacity(0.12),
                blurRadius: 16,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              // در RTL: ترتیب children از راست به چپ رسم می‌شود
              // می‌خواهیم از راست به چپ: خانه | فروشگاه | پشتیبانی | کانفیگ
              item(index: 0, icon: Icons.home_rounded, label: 'خانه', prominent: true),
              item(
                index: 1,
                icon: Icons.storefront_rounded,
                label: 'فروشگاه',
                badge: _needsShopAttention(),
              ),
              item(index: 2, icon: Icons.support_agent_rounded, label: 'پشتیبانی'),
              item(index: 3, icon: Icons.hub_outlined, label: 'کانفیگ من'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPhaseAAppBarTitle(BuildContext context) {
    final t = ui;
    // Row در RTL: فرزند اول سمت راست صفحه است
    return Row(
      children: [
        // راست: بروزرسانی — جت یا فقط کانفیگ شخصی فعال (قاطی نمی‌شوند)
        if ((savedUser != null && savedPass != null && !_guestLocalSession) ||
            (_activeConfigSource == 'local_config' && _activeLocalConfigId != null))
          IconButton(
            tooltip: _activeConfigSource == 'local_config'
                ? 'بروزرسانی کانفیگ شخصی فعال'
                : 'بروزرسانی اشتراک jetvpn',
            visualDensity: VisualDensity.compact,
            onPressed: (isLoading || isRefreshingServers) ? null : _onHomeRefreshTap,
            icon: (isLoading || isRefreshingServers)
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: t.success),
                  )
                : Icon(Icons.sync_rounded, color: t.success, size: 22),
          ),
        IconButton(
          tooltip: 'اعلان‌ها',
          visualDensity: VisualDensity.compact,
          onPressed: _openNotificationsCenter,
          icon: Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(Icons.notifications_none_rounded, color: t.accent, size: 22),
              if (_notifUnread > 0)
                Positioned(
                  right: -3,
                  top: -3,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(
                      color: Colors.redAccent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    constraints: const BoxConstraints(minWidth: 14),
                    child: Text(
                      _notifUnread > 9 ? '9+' : '$_notifUnread',
                      style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (savedUser != null || profiles.isNotEmpty)
          IconButton(
            tooltip: 'اشتراک‌ها',
            visualDensity: VisualDensity.compact,
            onPressed: _showProfilesSheet,
            icon: Icon(Icons.people_alt_rounded, color: t.accent, size: 21),
          ),
        // وسط: برند
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    padding: const EdgeInsets.all(2.5),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: t.accent.withOpacity(0.32), width: 1),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(7),
                      child: Image.network(
                        appLogoUrl,
                        width: 28,
                        height: 28,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) =>
                            Icon(Icons.rocket_launch_rounded, color: t.accent, size: 20),
                      ),
                    ),
                  ),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      'JET VPN',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: t.text,
                        fontWeight: FontWeight.w900,
                        fontSize: 15.5,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        // چپ: هوش مصنوعی JET + همبرگر تنظیمات
        IconButton(
          tooltip: 'هوش مصنوعی JET',
          visualDensity: VisualDensity.compact,
          onPressed: _openJetAiSpace,
          icon: Icon(Icons.auto_awesome_rounded, color: const Color(0xFFC4B5FD), size: 22),
        ),
        IconButton(
          tooltip: 'منو / تنظیمات',
          visualDensity: VisualDensity.compact,
          onPressed: _openSettings,
          icon: Icon(Icons.menu_rounded, color: t.accent, size: 24),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = ui;
    final inAppShell = (savedUser != null && userData != null) || _guestLocalSession;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: t.bg,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          titleSpacing: 4,
          title: _buildPhaseAAppBarTitle(context),
          centerTitle: false,
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
        body: Stack(
          fit: StackFit.expand,
          children: [
            if (isJetTheme) ...[
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFF151B2E),
                      Color(0xFF0B1020),
                      Color(0xFF070A14),
                    ],
                  ),
                ),
              ),
            ],
            _buildMainBody(context),
          ],
        ),
        // مهمان کانفیگ شخصی هم نوار پایین را می‌بیند (خانه / فروشگاه / …)
        bottomNavigationBar: inAppShell ? _buildPhaseABottomBar(context) : null,
      ),
    );
  }


  // ---------- بروزرسانی پایدار APK ----------
  static const String _kUpPath = 'update_apk_path';
  static const String _kUpVer = 'update_apk_version';
  static const String _kUpCode = 'update_apk_version_code';
  static const String _kUpChannel = 'update_apk_channel';
  static const String _kUpSize = 'update_apk_size';
  static const String _kUpUrl = 'update_apk_url';

  Future<Directory> _updateStorageDir() async {
    // پایدارتر از temp؛ مخصوص اپ
    final support = await getApplicationSupportDirectory();
    final dir = Directory('${support.path}/updates');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<Map<String, dynamic>?> _loadPendingUpdate() async {
    final prefs = await SharedPreferences.getInstance();
    final p = prefs.getString(_kUpPath);
    if (p == null || p.isEmpty) return null;
    final f = File(p);
    if (!await f.exists()) {
      await _clearPendingUpdatePrefs();
      return null;
    }
    final len = await f.length();
    final expected = prefs.getInt(_kUpSize) ?? 0;
    if (len < 1000 || (expected > 0 && len < expected * 0.95)) {
      // ناقص
      try {
        await f.delete();
      } catch (_) {}
      await _clearPendingUpdatePrefs();
      return null;
    }
    final code = prefs.getInt(_kUpCode) ?? 0;
    // اگر همین نسخه یا قدیمی‌تر نصب شده، فایل را پاک کن
    if (code > 0 && appVersionCode >= code) {
      try {
        await f.delete();
      } catch (_) {}
      await _clearPendingUpdatePrefs();
      return null;
    }
    return {
      'path': p,
      'version': prefs.getString(_kUpVer) ?? '',
      'version_code': code,
      'channel': prefs.getString(_kUpChannel) ?? apkChannel,
      'size': len,
      'url': prefs.getString(_kUpUrl) ?? '',
    };
  }

  Future<void> _clearPendingUpdatePrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kUpPath);
    await prefs.remove(_kUpVer);
    await prefs.remove(_kUpCode);
    await prefs.remove(_kUpChannel);
    await prefs.remove(_kUpSize);
    await prefs.remove(_kUpUrl);
  }

  Future<void> _savePendingUpdate({
    required String path,
    required String version,
    required int versionCode,
    required String channel,
    required int size,
    required String url,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kUpPath, path);
    await prefs.setString(_kUpVer, version);
    await prefs.setInt(_kUpCode, versionCode);
    await prefs.setString(_kUpChannel, channel);
    await prefs.setInt(_kUpSize, size);
    await prefs.setString(_kUpUrl, url);
  }

  Future<void> _deletePendingUpdateFile() async {
    final info = await _loadPendingUpdate();
    if (info != null) {
      try {
        final f = File(info['path'] as String);
        if (await f.exists()) await f.delete();
      } catch (_) {}
    }
    await _clearPendingUpdatePrefs();
  }

  /// پاکسازی فایل قدیمی بعد از نصب موفق (روی استارت)
  Future<void> _cleanupInstalledUpdateIfNeeded() async {
    try {
      await _loadPendingUpdate(); // داخلش اگر code <= appVersionCode پاک می‌کند
    } catch (_) {}
  }


  Future<void> _showUpToDateDialog() async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: const Color(0xFF12261A),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: const Color(0xFF00C853).withOpacity(0.45)),
          ),
          title: const Row(
            children: [
              Text('✅  ', style: TextStyle(fontSize: 22)),
              Expanded(
                child: Text(
                  'همه‌چیز به‌روز است',
                  style: TextStyle(
                    color: Color(0xFF69F0AE),
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            '🚀 نسخه $appVersion روی دستگاه شما نصب است و آخرین نسخه منتشرشده را دارید.\n\n'
            'نیازی به دانلود نیست — با خیال راحت ادامه بده.',
            style: const TextStyle(color: Colors.white70, fontSize: 13.5, height: 1.5),
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00C853),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () => Navigator.pop(ctx),
              child: const Text('باشه، عالی ✨'),
            ),
          ],
        ),
      ),
    );
  }

  /// بررسی بروزرسانی از سرور (کنترل با app_version.json → enabled)
  Future<void> _checkAppUpdate({bool silent = false}) async {
    try {
      // اول: اگر فایل محلی آماده است
      final pending = await _loadPendingUpdate();
      if (pending != null && !silent) {
        // متادیتای سرور را هم بگیر تا اگر نسخه جدیدتر آمد بگوییم
        Map<String, dynamic>? remote;
        try {
          final res = await http.get(Uri.parse(appUpdateMetaUrl)).timeout(const Duration(seconds: 12));
          if (res.statusCode == 200) {
            final data = json.decode(utf8.decode(res.bodyBytes));
            if (data is Map) remote = Map<String, dynamic>.from(data);
          }
        } catch (_) {}

        final localCode = pending['version_code'] as int;
        final remoteCode = int.tryParse('${remote?['version_code'] ?? 0}') ?? 0;
        final remoteNewer = remote != null && remote['enabled'] == true && remoteCode > localCode;

        if (!remoteNewer) {
          await _showPendingInstallDialog(pending);
          return;
        }
        // سرور جدیدتر است → ادامه می‌دهیم برای دانلود نسخه تازه (فایل قبلی بعداً جایگزین می‌شود)
      } else if (pending != null && silent) {
        // در حالت خاموش اگر فایل آماده است و نسخه بالاتر است، دیالوگ نصب نشان بده
        final localCode = pending['version_code'] as int;
        if (localCode > appVersionCode) {
          if (mounted) await _showPendingInstallDialog(pending);
          return;
        }
      }

      final res = await http
          .get(Uri.parse(appUpdateMetaUrl))
          .timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) {
        if (!silent && mounted) _showToast('بررسی بروزرسانی ناموفق بود');
        return;
      }
      final data = json.decode(utf8.decode(res.bodyBytes));
      if (data is! Map) {
        if (!silent && mounted) _showToast('پاسخ سرور نامعتبر است');
        return;
      }
      final enabled = data['enabled'] == true;
      if (!enabled) {
        if (!silent && mounted) {
          await _showUpToDateDialog();
        }
        return;
      }
      final remoteCode = int.tryParse('${data['version_code'] ?? 0}') ?? 0;
      final minCode = int.tryParse('${data['min_version_code'] ?? 0}') ?? 0;
      final force = data['force'] == true || (minCode > 0 && appVersionCode < minCode);
      // معیار اصلی فقط version_code است (همان فیلد وب‌پنل). appVersion فقط نمایش است.
      if (remoteCode <= appVersionCode && !force) {
        if (!silent && mounted) {
          await _showUpToDateDialog();
        }
        return;
      }

      // اگر همان نسخه از قبل دانلود شده
      final again = await _loadPendingUpdate();
      if (again != null && (again['version_code'] as int) == remoteCode) {
        if (mounted) await _showPendingInstallDialog(again);
        return;
      }

      if (!mounted) return;
      final urls = (data['urls'] is Map)
          ? Map<String, dynamic>.from(data['urls'] as Map)
          : <String, dynamic>{};
      String channel = apkChannel;
      String? apkUrl = urls[channel]?.toString();
      if (apkUrl == null || apkUrl.isEmpty) {
        if (channel == 'arm64') {
          apkUrl = urls['universal']?.toString() ?? urls['arm32']?.toString();
        } else if (channel == 'arm32') {
          apkUrl = urls['universal']?.toString() ?? urls['arm64']?.toString();
        } else {
          apkUrl = urls['universal']?.toString() ?? urls['arm64']?.toString();
        }
      }
      if (apkUrl == null || apkUrl.isEmpty) {
        if (!silent && mounted) _showToast('لینک دانلود نسخه جدید موجود نیست');
        return;
      }
      final title = (data['title'] ?? 'نسخه جدید آماده است').toString();
      final changelog = (data['changelog'] ?? '').toString();
      final remoteVer = (data['version'] ?? '').toString();
      final protectNote = (data['play_protect_note'] ??
              'اگر پیام منبع ناشناس یا برنامه مضر آمد، روی «جزئیات بیشتر» و سپس «نصب در هر حال» بزن. این برای نصب خارج از گوگل‌پلی طبیعی است.')
          .toString();
      await _showUpdateDialog(
        title: title,
        remoteVer: remoteVer,
        remoteCode: remoteCode,
        changelog: changelog,
        protectNote: protectNote,
        apkUrl: apkUrl,
        force: force,
      );
    } catch (e) {
      if (!silent && mounted) {
        _showToast('خطا در بررسی بروزرسانی');
      }
    }
  }

  Future<void> _showPendingInstallDialog(Map<String, dynamic> pending) async {
    if (!mounted) return;
    final ver = pending['version']?.toString() ?? '?';
    final path = pending['path'] as String;
    final sizeMb = ((pending['size'] as int) / (1024 * 1024)).toStringAsFixed(1);
    final ch = pending['channel']?.toString() ?? apkChannel;

    final action = await showDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: const Color(0xFF1A2332),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text(
            'فایل بروزرسانی آماده است',
            style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
          ),
          content: Text(
            'نسخه دانلود‌شده: v$ver\n'
            'بسته: $ch\n'
            'حجم: $sizeMb مگابایت\n\n'
            'نیازی به دانلود مجدد نیست.\n'
            'می‌توانید نصب کنید یا فایل را حذف کنید.',
            style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.45),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, 'delete'),
              child: const Text('حذف فایل', style: TextStyle(color: Colors.redAccent)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, 'later'),
              child: const Text('بعداً', style: TextStyle(color: Colors.white54)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00C853),
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(ctx, 'install'),
              child: const Text('نصب'),
            ),
          ],
        ),
      ),
    );

    if (action == 'delete') {
      await _deletePendingUpdateFile();
      if (mounted) _showToast('فایل بروزرسانی حذف شد');
    } else if (action == 'install') {
      final result = await OpenFilex.open(path, type: 'application/vnd.android.package-archive');
      debugPrint('OpenFilex pending: ${result.type} ${result.message}');
      if (result.type != ResultType.done && mounted) {
        _showToast('باز کردن نصب‌کننده ممکن نشد: ${result.message}');
      }
    }
  }

  Future<void> _showUpdateDialog({
    required String title,
    required String remoteVer,
    required int remoteCode,
    required String changelog,
    required String protectNote,
    required String apkUrl,
    required bool force,
  }) async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: !force,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1A2332),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            title,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'نسخه فعلی: $appVersion  →  جدید: v$remoteVer',
                  style: const TextStyle(color: Color(0xFF00E5FF), fontSize: 13),
                ),
                const SizedBox(height: 6),
                Text(
                  'بسته این نصب: $apkChannel',
                  style: const TextStyle(color: Colors.white54, fontSize: 11),
                ),
                if (changelog.trim().isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text('تغییرات:', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 4),
                  Text(changelog, style: const TextStyle(color: Colors.white60, fontSize: 12.5, height: 1.4)),
                ],
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.orange.withOpacity(0.35)),
                  ),
                  child: Text(
                    protectNote,
                    style: const TextStyle(color: Color(0xFFFFCC80), fontSize: 11.5, height: 1.45),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            if (!force)
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('بعداً', style: TextStyle(color: Colors.white54)),
              ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00C853),
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                Navigator.pop(ctx);
                await _startApkDownload(
                  apkUrl: apkUrl,
                  remoteVer: remoteVer,
                  remoteCode: remoteCode,
                );
              },
              child: const Text('دانلود و نصب'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _startApkDownload({
    required String apkUrl,
    required String remoteVer,
    required int remoteCode,
  }) async {
    if (!mounted) return;

    final progress = ValueNotifier<double>(0);
    final status = ValueNotifier<String>('در حال آماده‌سازی…');
    var cancelled = false;
    http.Client? client;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            backgroundColor: const Color(0xFF1A2332),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Text(
              'دانلود بروزرسانی',
              style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
            ),
            content: ValueListenableBuilder<String>(
              valueListenable: status,
              builder: (_, st, __) {
                return ValueListenableBuilder<double>(
                  valueListenable: progress,
                  builder: (_, p, __) {
                    final pct = (p * 100).clamp(0, 100).toStringAsFixed(0);
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(st, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                        const SizedBox(height: 14),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: p > 0 && p < 1 ? p : (p >= 1 ? 1 : null),
                            minHeight: 8,
                            backgroundColor: Colors.white12,
                            color: const Color(0xFF00E5FF),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          p > 0 ? '$pct٪' : '…',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Color(0xFF00E5FF), fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'فایل بعد از دانلود نگه داشته می‌شود.\n'
                          'اگر الان نصب نکردید، از «بررسی بروزرسانی» دوباره نصب کنید.',
                          style: TextStyle(color: Colors.white38, fontSize: 11.5, height: 1.4),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
            actions: [
              TextButton(
                onPressed: () {
                  cancelled = true;
                  try {
                    client?.close();
                  } catch (_) {}
                  Navigator.pop(ctx);
                },
                child: const Text('انصراف', style: TextStyle(color: Colors.redAccent)),
              ),
            ],
          ),
        );
      },
    );

    File? file;
    try {
      status.value = 'در حال دانلود از سرور…';
      final dir = await _updateStorageDir();
      final safeVer = remoteVer.replaceAll(RegExp(r'[^0-9A-Za-z._-]'), '_');
      file = File('${dir.path}/jetvpn_${safeVer}_${apkChannel}.apk');

      // فایل‌های قدیمی آپدیت را پاک کن (نه در صورت انصراف ناقص همین فایل)
      try {
        await for (final entity in dir.list()) {
          if (entity is File && entity.path.endsWith('.apk') && entity.path != file.path) {
            try {
              await entity.delete();
            } catch (_) {}
          }
        }
      } catch (_) {}

      if (await file.exists()) {
        try {
          await file.delete();
        } catch (_) {}
      }

      client = http.Client();
      final req = http.Request('GET', Uri.parse(apkUrl));
      req.headers['User-Agent'] = 'JET-VPN-Updater/$appVersion';
      final streamed = await client.send(req).timeout(const Duration(minutes: 5));
      if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
        throw Exception('HTTP ${streamed.statusCode}');
      }

      final total = streamed.contentLength ?? 0;
      final sink = file.openWrite();
      var received = 0;
      await for (final chunk in streamed.stream) {
        if (cancelled) break;
        sink.add(chunk);
        received += chunk.length;
        if (total > 0) {
          progress.value = (received / total).clamp(0.0, 1.0);
          status.value = 'در حال دانلود… ${(progress.value * 100).toStringAsFixed(0)}٪';
        } else {
          status.value = 'در حال دانلود… ${(received / (1024 * 1024)).toStringAsFixed(1)} مگابایت';
        }
      }
      await sink.close();
      try {
        client.close();
      } catch (_) {}
      client = null;

      if (cancelled) {
        try {
          if (await file.exists()) await file.delete();
        } catch (_) {}
        return;
      }

      final finalSize = await file.length();
      if (!await file.exists() || finalSize < 1000) {
        throw Exception('فایل دانلود ناقص است');
      }

      await _savePendingUpdate(
        path: file.path,
        version: remoteVer,
        versionCode: remoteCode,
        channel: apkChannel,
        size: finalSize,
        url: apkUrl,
      );

      progress.value = 1;
      status.value = 'دانلود کامل شد';

      if (mounted) {
        final nav = Navigator.of(context, rootNavigator: true);
        if (nav.canPop()) nav.pop();
      }

      if (!mounted) return;

      final goInstall = await showDialog<bool>(
        context: context,
        barrierDismissible: true,
        builder: (ctx) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            backgroundColor: const Color(0xFF1A2332),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Text(
              'آماده نصب',
              style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
            ),
            content: Text(
              'نسخه v$remoteVer دانلود و ذخیره شد.\n\n'
              'با «نصب» صفحه نصب اندروید باز می‌شود.\n'
              'اگر الان نخواهید، بعداً از «بررسی بروزرسانی» بدون دانلود مجدد نصب کنید.\n\n'
              'اگر پیام منبع ناشناس آمد:\n'
              '۱) جزئیات بیشتر\n'
              '۲) نصب در هر حال',
              style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.45),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('بعداً', style: TextStyle(color: Colors.white54)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00C853),
                  foregroundColor: Colors.white,
                ),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('نصب'),
              ),
            ],
          ),
        ),
      );

      if (goInstall == true) {
        final result = await OpenFilex.open(file.path, type: 'application/vnd.android.package-archive');
        debugPrint('OpenFilex: ${result.type} ${result.message}');
        if (result.type != ResultType.done && mounted) {
          _showToast('باز کردن نصب‌کننده ممکن نشد: ${result.message}');
        }
      } else if (mounted) {
        _showToast('فایل ذخیره شد — از بررسی بروزرسانی دوباره نصب کنید');
      }
    } catch (e) {
      debugPrint('in-app update error: $e');
      try {
        client?.close();
      } catch (_) {}
      // فایل ناقص را پاک کن؛ prefs را فقط اگر کامل ذخیره نشده بود
      try {
        if (file != null && await file.exists()) {
          final pending = await _loadPendingUpdate();
          if (pending == null || pending['path'] != file.path) {
            await file.delete();
          }
        }
      } catch (_) {}
      if (mounted) {
        final nav = Navigator.of(context, rootNavigator: true);
        if (nav.canPop()) nav.pop();
        _showToast('دانلود ناموفق بود — بعداً دوباره تلاش کن');
      }
    } finally {
      progress.dispose();
      status.dispose();
    }
  }

  Future<void> _changeAppPassword() async {
    final user = savedUser?.trim() ?? '';
    final pass = savedPass?.trim() ?? '';
    if (user.isEmpty || pass.isEmpty) {
      _showToast('ابتدا وارد حساب شو');
      return;
    }
    final controller = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1A2332),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('تغییر رمز ورود اپ', style: TextStyle(color: Colors.white, fontSize: 16)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'رمز جدید: ۵ تا ۸ حرف یا عدد انگلیسی\n(رمز اولیه معمولاً ۴ رقم بود)',
                style: TextStyle(color: Colors.white70, fontSize: 12.5, height: 1.4),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                obscureText: true,
                maxLength: 8,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'رمز جدید',
                  hintStyle: const TextStyle(color: Colors.white38),
                  counterStyle: const TextStyle(color: Colors.white38),
                  filled: true,
                  fillColor: const Color(0xFF0F1419),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('انصراف', style: TextStyle(color: Colors.white54)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00C853)),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('ذخیره', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
    if (ok != true) return;
    final newPass = controller.text.trim();
    if (newPass.length < 5 || newPass.length > 8) {
      _showToast('رمز باید ۵ تا ۸ کاراکتر باشد');
      return;
    }
    if (!RegExp(r'^[A-Za-z0-9]+$').hasMatch(newPass)) {
      _showToast('فقط حرف و عدد انگلیسی');
      return;
    }
    _showToast('در حال ذخیره…');
    try {
      final uri = Uri.parse(
        'https://majid6064.ir/api.php'
        '?username=${Uri.encodeComponent(user)}'
        '&password=${Uri.encodeComponent(pass)}'
        '&action=change_password'
        '&new_password=${Uri.encodeComponent(newPass)}',
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 12));
      final data = json.decode(utf8.decode(res.bodyBytes));
      if (data is Map && data['ok'] == true) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('saved_password', newPass);
        if (user.isNotEmpty) {
          await _upsertProfile(user, newPass);
        }
        if (mounted) {
          setState(() => savedPass = newPass);
          _passController.text = newPass;
        }
        _showToast('رمز عوض شد — در ربات هم «سرویس‌های من» را ببین');
      } else {
        _showToast((data is Map ? data['msg'] : null)?.toString() ?? 'تغییر رمز ناموفق');
      }
    } catch (_) {
      _showToast('خطا در ارتباط با سرور');
    }
  }


  Future<void> _saveConnectionMode({required bool smart, bool markChosen = true}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('pref_connection_mode_smart', smart);
    if (markChosen) {
      await prefs.setBool('pref_connection_mode_chosen', true);
    }
    if (mounted) {
      setState(() {
        connectionModeSmart = smart;
        if (markChosen) connectionModeChosen = true;
      });
    }
  }

  /// دیالوگ انتخاب مود (اولین ورود یا از تنظیمات)
  Future<void> _ensureConnectionModePicker() async {
    if (!mounted || connectionModeChosen || _modePickerLock) return;
    if (userData == null || isLoading) return;
    _modePickerLock = true;
    try {
      await Future.delayed(const Duration(milliseconds: 450));
      if (!mounted || connectionModeChosen) return;
      await _showConnectionModePicker(force: true);
    } finally {
      _modePickerLock = false;
    }
  }

  Future<void> _showConnectionModePicker({bool force = false}) async {
    if (!mounted) return;
    if (!force && connectionModeChosen) return;
    if (isLoading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _ensureConnectionModePicker();
      });
      return;
    }
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            backgroundColor: const Color(0xFF1A2332),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Text(
              'چطور می‌خواهی وصل شوی؟',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
              textAlign: TextAlign.center,
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'هر وقت خواستی از تنظیمات می‌توانی عوض کنی.',
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                _modeChoiceCard(
                  ctx,
                  title: 'هوشمند',
                  subtitle: 'یک دکمه اتصال — اپ خودش بهترین سرور را انتخاب می‌کند',
                  icon: Icons.auto_awesome_rounded,
                  color: const Color(0xFF00E5FF),
                  onTap: () async {
                    Navigator.pop(ctx);
                    await _saveConnectionMode(smart: true);
                    if (mounted) _showToast('مود هوشمند فعال شد', isError: false);
                  },
                ),
                const SizedBox(height: 10),
                _modeChoiceCard(
                  ctx,
                  title: 'دستی',
                  subtitle: 'خودت سرور را ببین، پینگ بگیر و انتخاب کن',
                  icon: Icons.tune_rounded,
                  color: const Color(0xFFFFD54F),
                  onTap: () async {
                    Navigator.pop(ctx);
                    await _saveConnectionMode(smart: false);
                    if (mounted) _showToast('مود دستی فعال شد', isError: false);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }


  Widget _settingsModeChip({
    required String label,
    required bool selected,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: selected ? color.withOpacity(0.18) : const Color(0xFF0D1526),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: selected ? color : Colors.white12, width: selected ? 1.6 : 1),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? color : Colors.white54,
              fontWeight: FontWeight.w900,
              fontSize: 14,
            ),
          ),
        ),
      ),
    );
  }

  Widget _modeChoiceCard(
    BuildContext ctx, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: const Color(0xFF131B2E),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withOpacity(0.45)),
          ),
          child: Row(
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 15)),
                    const SizedBox(height: 4),
                    Text(subtitle, style: const TextStyle(color: Colors.white70, fontSize: 11.5, height: 1.35)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String get _smartStatusLine {
    if (!connectionModeSmart) return '';
    if (_deviceNetworkDown) return 'اینترنت دستگاه قطع است — منتظر شبکه…';
    if (_isRecovering) return 'در حال بازیابی اتصال…';
    if (isRefreshingServers) return 'در حال بروزرسانی اشتراک…';
    if (isPingingAll) return 'در حال بررسی سرورها…';
    if (isConnecting) return 'در حال اتصال…';
    if (_isVpnConnected) return 'متصل — مدیریت سرور با اپ';
    if (_userWantsConnected && !_isVpnConnected) return 'در حال بررسی اتصال…';
    return '';
  }


  Widget _themeChoiceChip({
    required String id,
    required String title,
    required String subtitle,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final t = JetUiTheme.byId(id);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
          decoration: BoxDecoration(
            color: selected ? t.accent.withOpacity(0.18) : t.card.withOpacity(0.9),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? t.accent : Colors.white12,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Column(
            children: [
              Container(
                width: 28,
                height: 10,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  gradient: LinearGradient(colors: [t.connectIdleA, t.connectIdleB]),
                ),
              ),
              const SizedBox(height: 8),
              Text(title, style: TextStyle(color: selected ? t.accent : Colors.white, fontWeight: FontWeight.bold, fontSize: 13.5)),
              const SizedBox(height: 2),
              Text(subtitle, style: const TextStyle(color: Colors.white38, fontSize: 10.5)),
            ],
          ),
        ),
      ),
    );
  }


  void _openConnLog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: ui.sheet,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.75,
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(4)),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'گزارش فنی و لاگ پشتیبانی',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ),
                      TextButton(
                        onPressed: () async {
                          final text = await _buildSupportDiagnosticReportAsync(maxLogLines: 50);
                          // کپی با Clipboard
                          try {
                            await Clipboard.setData(ClipboardData(text: text));
                            _showToast('گزارش کامل پشتیبانی کپی شد');
                          } catch (_) {
                            _showToast('کپی ناموفق', isError: true);
                          }
                        },
                        child: const Text('کپی', style: TextStyle(color: Colors.cyanAccent)),
                      ),
                      TextButton(
                        onPressed: () {
                          setState(() => _connLogs.clear());
                          Navigator.pop(ctx);
                          _showToast('لاگ پاک شد');
                        },
                        child: const Text('پاک کردن لاگ اتصال', style: TextStyle(color: Colors.orangeAccent)),
                      ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    'گزارش شامل نسخه برنامه، وضعیت اشتراک، اتصال و رویدادهای اخیر است؛ رمز عبور و کانفیگ سرور در آن قرار نمی‌گیرد.',
                    style: TextStyle(color: Colors.white54, fontSize: 11),
                  ),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: ui.accent.withOpacity(0.07),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: ui.accent.withOpacity(0.22)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('خلاصه اشتراک', style: TextStyle(color: ui.accent, fontWeight: FontWeight.bold, fontSize: 12)),
                        const SizedBox(height: 6),
                        Text(
                          _buildSubscriptionDiagnosticLines().join('\n'),
                          style: const TextStyle(color: Colors.white70, fontSize: 10.5, height: 1.45),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'نسخه $appVersion (Build $appVersionCode) · ${Platform.operatingSystem} · ${connectionModeSmart ? 'هوشمند' : 'دستی'}',
                          style: const TextStyle(color: Colors.white38, fontSize: 9.5),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: _connLogs.isEmpty
                      ? const Center(child: Text('هنوز رویدادی نیست', style: TextStyle(color: Colors.white38)))
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
                          itemCount: _connLogs.length,
                          itemBuilder: (_, i) {
                            return Container(
                              margin: const EdgeInsets.only(bottom: 6),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.04),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: Colors.white10),
                              ),
                              child: Text(
                                _connLogs[i],
                                textDirection: TextDirection.ltr,
                                style: const TextStyle(
                                  color: Color(0xFFB2FFDA),
                                  fontSize: 11,
                                  fontFamily: 'monospace',
                                  height: 1.35,
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ─── هوش داخلی JET + Gemini اختیاری (BYOK) — بدون تغییر هسته VPN ───
  /// کلید قدیمی تک‌تایی (مهاجرت به ساختار چندکلیدی)
  static const String _kGeminiLegacySecureKey = 'jet_gemini_api_key';
  static const String _kGeminiMetaPrefsKey = 'jet_gemini_keys_meta_v1';
  static const String _kGeminiSecurePrefix = 'jet_gemini_key_';
  /// فقط به‌عنوان آخرین fallback اگر list/تست خالی بود
  static const String _kGeminiModel = 'gemini-3-flash-preview';
  static const List<String> _kGeminiModelFallback = [
    'gemini-3-flash-preview',
    'gemini-3.5-flash-lite',
    'gemini-flash-latest',
  ];
  static const int _kGeminiMaxProbeModels = 6;
  static const String _kAiLogKey = 'jet_ai_conn_log_v2';
  static const int _kAiLogMax = 200;
  static const String _kAiSpeedDayKey = 'jet_ai_speed_day';
  static const String _kAiSpeedCountKey = 'jet_ai_speed_count';
  /// سقف تست سرعت کوتاه در روز (هر تست ~۱۰۰–۳۰۰KB)
  static const int _kAiSpeedMaxPerDay = 3;

  Future<void> _aiLogEvent(String type, {Map<String, dynamic>? extra}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kAiLogKey) ?? prefs.getString('jet_ai_conn_log_v1');
      List list = [];
      if (raw != null && raw.isNotEmpty) {
        try {
          final d = json.decode(raw);
          if (d is List) list = List.from(d);
        } catch (_) {}
      }
      final now = DateTime.now();
      final entry = <String, dynamic>{
        't': now.toIso8601String(),
        'ts': now.millisecondsSinceEpoch,
        'type': type,
        'src': _activeConfigSource,
        'mode': connectionModeSmart ? 'smart' : 'manual',
        'idx': selectedServerIndex,
        'hour': now.hour,
        'weekday': now.weekday,
        if (serverList.isNotEmpty &&
            selectedServerIndex >= 0 &&
            selectedServerIndex < serverList.length)
          'server': serverList[selectedServerIndex].name,
        if (extra != null) ...extra,
      };
      list.add(entry);
      while (list.length > _kAiLogMax) {
        list.removeAt(0);
      }
      await prefs.setString(_kAiLogKey, json.encode(list));
    } catch (_) {}
  }

  Future<List<Map<String, dynamic>>> _aiReadLog() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      var raw = prefs.getString(_kAiLogKey);
      raw ??= prefs.getString('jet_ai_conn_log_v1');
      if (raw == null || raw.isEmpty) return [];
      final d = json.decode(raw);
      if (d is! List) return [];
      return d
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// فقط رویدادهای همان منبع فعال (jet_account / local_config)
  Future<List<Map<String, dynamic>>> _aiReadLogForActiveSource() async {
    final all = await _aiReadLog();
    final src = _activeConfigSource;
    return all.where((e) {
      final s = '${e['src'] ?? ''}';
      if (s.isEmpty) {
        // رویدادهای قدیمی بدون src: فقط وقتی منبع فعلی جت است نادیده گرفته نشوند؟ امن‌تر: حذف از امتیاز
        return false;
      }
      return s == src;
    }).toList();
  }

  void _aiShowBanner(String msg, {bool error = false}) {
    if (!mounted) return;
    setState(() {
      _jetAiBannerMsg = msg;
      _jetAiBannerError = error;
    });
    Future.delayed(const Duration(seconds: 4), () {
      if (!mounted) return;
      if (_jetAiBannerMsg == msg) {
        setState(() => _jetAiBannerMsg = null);
      }
    });
  }

  double _aiAgeWeight(Map<String, dynamic> e, DateTime now) {
    try {
      final ts = e['ts'];
      int ms;
      if (ts is int) {
        ms = ts;
      } else {
        final t = DateTime.tryParse('${e['t'] ?? ''}');
        if (t == null) return 0.35;
        ms = t.millisecondsSinceEpoch;
      }
      final ageH = (now.millisecondsSinceEpoch - ms) / 3600000.0;
      if (ageH <= 6) return 1.0;
      if (ageH <= 24) return 0.85;
      if (ageH <= 72) return 0.6;
      if (ageH <= 168) return 0.4; // یک هفته
      return 0.2;
    } catch (_) {
      return 0.3;
    }
  }

  /// تست سرعت تقریبی — از امتیازدهی سرور حذف شده (عبور قطعی از تونل تضمین نیست)
  Future<Map<String, dynamic>?> _aiMicroSpeedProbe() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final day = DateTime.now().toIso8601String().substring(0, 10);
      final lastDay = prefs.getString(_kAiSpeedDayKey) ?? '';
      var count = prefs.getInt(_kAiSpeedCountKey) ?? 0;
      if (lastDay != day) {
        count = 0;
        await prefs.setString(_kAiSpeedDayKey, day);
        await prefs.setInt(_kAiSpeedCountKey, 0);
      }
      if (count >= _kAiSpeedMaxPerDay) {
        return {
          'ok': false,
          'msg': 'سقف تست سرعت امروز پر شده (حداکثر $_kAiSpeedMaxPerDay بار). فردا دوباره امتحان کنید.',
        };
      }
      // شمارش هر تلاش (موفق یا ناموفق) تا سقف روزانه قابل مشاهده باشد
      count++;
      await prefs.setInt(_kAiSpeedCountKey, count);
      await prefs.setString(_kAiSpeedDayKey, day);

      if (!_isVpnConnected) {
        return {
          'ok': false,
          'msg': 'برای سنجش تقریبی، اول VPN را وصل کنید. نتیجه به‌عنوان سرعت قطعی تونل ثبت نمی‌شود.',
        };
      }

      final uri = Uri.parse('https://speed.cloudflare.com/__down?bytes=100000');
      final sw = Stopwatch()..start();
      final res = await http
          .get(uri, headers: {'User-Agent': 'JET-VPN-AI/$appVersion'})
          .timeout(const Duration(seconds: 12));
      sw.stop();
      if (res.statusCode < 200 || res.statusCode >= 300) {
        return {'ok': false, 'msg': 'پاسخ نامعتبر از سرور تست'};
      }
      final bytes = res.bodyBytes.length;
      final sec = sw.elapsedMilliseconds / 1000.0;
      if (sec <= 0) return {'ok': false, 'msg': 'زمان‌سنجی نامعتبر'};
      final kbps = (bytes / 1024.0) / sec;
      final mbps = kbps / 1024.0;
      final serverName = (serverList.isNotEmpty &&
              selectedServerIndex >= 0 &&
              selectedServerIndex < serverList.length)
          ? serverList[selectedServerIndex].name
          : '';
      await _aiLogEvent('speed_probe', extra: {
        'kbps': double.parse(kbps.toStringAsFixed(1)),
        'mbps': double.parse(mbps.toStringAsFixed(2)),
        'bytes': bytes,
        'ms': sw.elapsedMilliseconds,
        'server': serverName,
        'vpn': true,
        'tunnel_guaranteed': false,
        'note': 'approximate_only',
      });
      return {
        'ok': true,
        'kbps': kbps,
        'mbps': mbps,
        'ms': sw.elapsedMilliseconds,
        'server': serverName,
        'approx': true,
        'remaining': _kAiSpeedMaxPerDay - count,
      };
    } catch (e) {
      return {'ok': false, 'msg': 'تست سرعت انجام نشد (شبکه یا محدودیت سرور تست)'};
    }
  }

  /// پیشنهاد اتصال — پینگ، jitter، نرخ موفقیت، قطعی، الگوی ساعت، تازگی داده
  Future<Map<String, dynamic>> _computeJetAiSuggestion() async {
    final log = await _aiReadLogForActiveSource();
    final now = DateTime.now();
    final hour = now.hour;
    final weekday = now.weekday;

    final successW = <String, double>{};
    final failW = <String, double>{};
    final disconnectW = <String, double>{};
    final sessionMsSum = <String, double>{};
    final sessionN = <String, int>{};
    final hourOk = <String, double>{};
    final hourFail = <String, double>{};
    final dayOk = <String, double>{};
    final dayFail = <String, double>{};
    final pingSamples = <String, List<int>>{};

    for (final e in log) {
      final name = '${e['server'] ?? ''}';
      final typ = '${e['type'] ?? ''}';
      final w = _aiAgeWeight(e, now);
      final eh = e['hour'];
      final sameHour = eh is int && eh == hour;
      final ed = e['weekday'];
      final sameDay = ed is int && ed == weekday;

      if (typ == 'ping_sample') {
        final tops = e['tops'];
        if (tops is List) {
          for (final row in tops) {
            if (row is Map) {
              final n = '${row['name'] ?? ''}';
              final ping = row['ping'];
              if (n.isNotEmpty && ping is int && ping > 0) {
                (pingSamples[n] ??= []).add(ping);
              }
            }
          }
        }
        continue;
      }

      if (name.isEmpty) continue;

      if (typ == 'connect_ok') {
        successW[name] = (successW[name] ?? 0) + w;
        if (sameHour) hourOk[name] = (hourOk[name] ?? 0) + w;
        if (sameDay) dayOk[name] = (dayOk[name] ?? 0) + w;
      } else if (typ == 'connect_fail' || typ == 'connect_timeout') {
        failW[name] = (failW[name] ?? 0) + w;
        if (sameHour) hourFail[name] = (hourFail[name] ?? 0) + w;
        if (sameDay) dayFail[name] = (dayFail[name] ?? 0) + w;
      } else if (typ == 'disconnect_user' || typ == 'disconnect') {
        final sm = e['session_ms'];
        if (sm is int && sm > 0) {
          sessionMsSum[name] = (sessionMsSum[name] ?? 0) + sm * w;
          sessionN[name] = (sessionN[name] ?? 0) + 1;
        }
      } else if (typ == 'link_drop') {
        disconnectW[name] = (disconnectW[name] ?? 0) + w;
      } else if (typ == 'recovery_fail') {
        failW[name] = (failW[name] ?? 0) + w * 0.6;
      } else if (typ == 'recovery_ok') {
        successW[name] = (successW[name] ?? 0) + w * 0.35;
      }
      // speed_probe عمداً در امتیاز نیست
    }

    // پینگ لحظه‌ای فعلی را هم به نمونه‌ها اضافه کن
    for (final s in serverList) {
      if (s.ping > 0) {
        (pingSamples[s.name] ??= []).add(s.ping);
      }
    }

    // Jitter ≈ میانگین قدرمطلق اختلاف پینگ‌های متوالی (میلی‌ثانیه)
    double jitterOf(List<int> samples) {
      if (samples.length < 2) return 0;
      var sum = 0.0;
      for (var i = 1; i < samples.length; i++) {
        sum += (samples[i] - samples[i - 1]).abs();
      }
      return sum / (samples.length - 1);
    }

    int bestIdx = -1;
    double bestScore = -1e9;
    final detail = <String, Map<String, dynamic>>{};

    for (var i = 0; i < serverList.length; i++) {
      final s = serverList[i];
      final name = s.name;
      double score = 0;
      final samples = pingSamples[name] ?? <int>[];
      final livePing = s.ping;

      if (livePing > 0) {
        score += (2000 - livePing.clamp(1, 2000)) / 18.0;
        if (livePing <= 100) score += 20;
        if (livePing <= 50) score += 12;
      } else if (livePing == -2) {
        score -= 220;
      } else {
        score -= 25;
      }

      if (samples.length >= 2) {
        final j = jitterOf(samples); // ms
        // نوسان بالای ~40ms جریمه؛ بالای ~120ms جریمه سنگین
        final jPenalty = (j <= 25)
            ? 0.0
            : ((j - 25) / 4.0).clamp(0.0, 35.0);
        score -= jPenalty;
      }

      final ok = successW[name] ?? 0;
      final fail = failW[name] ?? 0;
      final total = ok + fail;
      if (total > 0) {
        final rate = ok / total;
        score += rate * 45;
        score -= (1 - rate) * 30;
      }
      score += ok * 6;
      score -= fail * 14;
      score -= (disconnectW[name] ?? 0) * 3;

      // جلسات پایدار طولانی‌تر = امتیاز
      final sn = sessionN[name] ?? 0;
      if (sn > 0) {
        final avgMs = (sessionMsSum[name] ?? 0) / sn;
        if (avgMs > 5 * 60000) score += 12;
        if (avgMs > 20 * 60000) score += 10;
        if (avgMs < 30000 && sn >= 2) score -= 8; // قطع سریع مکرر
      }

      // الگوی همین ساعت شبانه‌روز
      final hOk = hourOk[name] ?? 0;
      final hFail = hourFail[name] ?? 0;
      if (hOk + hFail >= 1.5) {
        score += (hOk - hFail) * 8;
      }

      // الگوی روز هفته (داده واقعی اتصال، نه فرض شلوغی)
      final dOk = dayOk[name] ?? 0;
      final dFail = dayFail[name] ?? 0;
      if (dOk + dFail >= 1.5) {
        score += (dOk - dFail) * 6;
      }

      if (i == selectedServerIndex && livePing > 0) score += 6;

      detail[name] = {
        'score': score,
        'ok': ok,
        'fail': fail,
        'jitter': samples.length >= 2 ? jitterOf(samples) : 0,
        'samples': samples.length,
      };

      // تساوی امتیاز: پینگ زنده بهتر، سپس نام پایدار (حالت تصادفی کمتر)
      if (score > bestScore + 0.01) {
        bestScore = score;
        bestIdx = i;
      } else if ((score - bestScore).abs() <= 0.01 && bestIdx >= 0) {
        final curPing = s.ping > 0 ? s.ping : 99999;
        final bestPing = serverList[bestIdx].ping > 0 ? serverList[bestIdx].ping : 99999;
        if (curPing < bestPing) {
          bestScore = score;
          bestIdx = i;
        }
      }
    }

    if (bestIdx < 0 && serverList.isNotEmpty) {
      bestIdx = selectedServerIndex.clamp(0, serverList.length - 1);
    }

    final reasons = <String>[];
    // مود فقط توصیه است؛ اعمال پیشنهاد سرور را پین دستی می‌کند تا هوشمند عوضش نکند
    String modeSuggest = 'manual';
    String modeReason =
        'با زدن «اعمال پیشنهاد»، همین سرور انتخاب می‌شود و روی حالت دستی می‌ماند تا خودکار عوض نشود.';

    final recentFails = log.reversed.take(15).where((e) {
      final typ = '${e['type']}';
      return typ == 'connect_fail' || typ == 'connect_timeout';
    }).length;
    if (recentFails >= 3) {
      modeReason =
          'چند شکست اخیر دیده شد؛ بعد از اعمال سرور، در صورت تمایل مود هوشمند را از خانه روشن کنید.';
    }

    if (bestIdx >= 0 && bestIdx < serverList.length) {
      final s = serverList[bestIdx];
      final d = detail[s.name] ?? {};
      if (s.ping > 0) reasons.add('پینگ فعلی حدود ${s.ping} ms است.');
      final j = d['jitter'];
      if (j is num && j >= 80) {
        reasons.add('نوسان پینگ حدود ${j.round()} ms است (نسبتاً بالا).');
      } else if (j is num && j >= 35 && (d['samples'] as int? ?? 0) >= 3) {
        reasons.add('نوسان پینگ حدود ${j.round()} ms است (متوسط).');
      } else if (j is num && j > 0 && (d['samples'] as int? ?? 0) >= 3) {
        reasons.add('نوسان پینگ حدود ${j.round()} ms است (پایدار).');
      }
      final ok = d['ok'];
      final fail = d['fail'];
      if (ok is num && ok > 0) reasons.add('سابقه اتصال موفق وزن‌دار روی این دستگاه مثبت است.');
      if (fail is num && fail > 0) reasons.add('شکست‌های قبلی برای این سرور در امتیاز لحاظ شده‌اند.');
      final hOk = hourOk[s.name] ?? 0;
      final hFail = hourFail[s.name] ?? 0;
      if (hOk + hFail >= 1.5) {
        if (hOk >= hFail) {
          reasons.add('بر اساس سابقه شما در همین ساعت، این سرور پایدارتر بوده.');
        } else {
          reasons.add('در همین ساعت برای شما سابقه مشکل داشته؛ با احتیاط پیشنهاد شده.');
        }
      }
      final dOk = dayOk[s.name] ?? 0;
      final dFail = dayFail[s.name] ?? 0;
      if (dOk + dFail >= 1.5) {
        if (dOk >= dFail) {
          reasons.add('در همین روز هفته، سابقه موفق‌تری روی دستگاه شما دارد.');
        } else {
          reasons.add('در این روز هفته قبلاً برای شما ضعیف‌تر بوده.');
        }
      }
      if (_activeConfigSource == 'local_config') {
        reasons.add('پیشنهاد فقط میان سرورهای کانفیگ شخصی فعال است.');
      } else {
        reasons.add('پیشنهاد فقط میان سرورهای اشتراک فعال jetvpn است.');
      }
    } else {
      reasons.add('لیست سرور خالی است؛ اول اشتراک یا کانفیگ شخصی را اعمال/بروزرسانی کنید.');
    }
    reasons.add(modeReason);
    // فرض کلی شلوغی ساعت حذف شد — فقط داده واقعی کاربر

    // فقط شواهد اتصال واقعی — نه پینگ و نه تست سرعت
    final connOkN = log.where((e) => '${e['type']}' == 'connect_ok').length;
    final connFailN = log.where((e) {
      final typ = '${e['type']}';
      return typ == 'connect_fail' || typ == 'connect_timeout' || typ == 'recovery_fail';
    }).length;
    final connEvidence = connOkN + connFailN;

    String confidence = 'low';
    if (connEvidence >= 10 &&
        connOkN >= 3 &&
        bestIdx >= 0 &&
        serverList.isNotEmpty &&
        serverList[bestIdx].ping > 0) {
      confidence = 'high';
    } else if (connEvidence >= 3 &&
        bestIdx >= 0 &&
        serverList.isNotEmpty &&
        serverList[bestIdx].ping > 0) {
      confidence = 'medium';
    } else if (bestIdx >= 0 && serverList.isNotEmpty && serverList[bestIdx].ping > 0) {
      confidence = 'low';
    }
    if (confidence == 'low') {
      reasons.insert(0, 'اطمینان کم: هنوز اتصال‌های واقعی کافی برای این منبع ثبت نشده.');
    } else if (confidence == 'medium') {
      reasons.insert(0, 'اطمینان متوسط: چند اتصال واقعی + پینگ فعلی.');
    } else {
      reasons.insert(0, 'اطمینان بالا: سابقه اتصال واقعی همین منبع کافی است.');
    }
    reasons.add(_activeConfigSource == 'local_config'
        ? 'تحلیل فقط با سابقه کانفیگ شخصی فعال.'
        : 'تحلیل فقط با سابقه حساب jetvpn.');

    return {
      'serverIndex': bestIdx,
      'serverName': (bestIdx >= 0 && bestIdx < serverList.length) ? serverList[bestIdx].name : '',
      'ping': (bestIdx >= 0 && bestIdx < serverList.length) ? serverList[bestIdx].ping : -1,
      'mode': modeSuggest,
      'reasons': reasons,
      'logCount': log.length,
      'source': _activeConfigSource,
      'confidence': confidence,
      'hour': hour,
      'weekday': weekday,
    };
  }


  /// تشخیص ساده از لاگ محلی اتصال (فاز B)
  Future<Map<String, dynamic>> _aiDiagnoseFromLog() async {
    final events = await _aiReadLogForActiveSource();
    final recent = events.length > 40 ? events.sublist(events.length - 40) : events;
    int linkDrop = 0, connOk = 0, connFail = 0, timeout = 0, recoveryOk = 0, recoveryFail = 0, userDisc = 0;
    final serversFail = <String, int>{};
    final serversOk = <String, int>{};
    for (final e in recent) {
      final type = '${e['type'] ?? ''}';
      final server = '${e['server'] ?? ''}';
      switch (type) {
        case 'link_drop':
          linkDrop++;
          if (server.isNotEmpty) serversFail[server] = (serversFail[server] ?? 0) + 1;
          break;
        case 'connect_ok':
        case 'recovery_ok':
          if (type == 'connect_ok') connOk++;
          if (type == 'recovery_ok') recoveryOk++;
          if (server.isNotEmpty) serversOk[server] = (serversOk[server] ?? 0) + 1;
          break;
        case 'connect_fail':
        case 'connect_timeout':
          if (type == 'connect_timeout') timeout++;
          else connFail++;
          if (server.isNotEmpty) serversFail[server] = (serversFail[server] ?? 0) + 1;
          break;
        case 'recovery_fail':
          recoveryFail++;
          break;
        case 'disconnect_user':
          userDisc++;
          break;
      }
    }
    final issues = <String>[];
    final actions = <String>[];
    if (linkDrop >= 2) {
      issues.add('قطع ناخواسته چندباره ($linkDrop بار در سوابق اخیر).');
      actions.addAll(['apply_best', 'refresh_sub', 'smart_mode']);
    }
    if (connFail + timeout >= 2) {
      issues.add('اتصال ناموفق یا Timeout چندبار ($connFail fail / $timeout timeout).');
      actions.addAll(['apply_best', 'refresh_sub']);
    }
    if (recoveryFail > recoveryOk && recoveryFail >= 1) {
      issues.add('بازیابی خودکار بیشتر از موفقیت شکست خورده.');
      actions.add('manual_server');
    }
    if (!_isVpnConnected && _userWantsConnected) {
      issues.add('قصد اتصال هست اما وضعیت فعلی قطع است.');
      actions.addAll(['connect', 'apply_best']);
    }
    if (_isVpnConnected) {
      issues.add('الان اتصال برقرار است.');
    }
    if (issues.isEmpty) {
      issues.add('مشکل حادی در سوابق اخیر دیده نشد. می‌توانید پینگ بگیرید یا سرور را عوض کنید.');
      actions.addAll(['apply_best', 'ping']);
    }
    // بهترین و بدترین سرور از سابقه
    String? worst;
    int worstN = 0;
    serversFail.forEach((k, v) {
      if (v > worstN) {
        worstN = v;
        worst = k;
      }
    });
    String? best;
    int bestN = 0;
    serversOk.forEach((k, v) {
      if (v > bestN) {
        bestN = v;
        best = k;
      }
    });
    final summary = StringBuffer();
    summary.writeln('تشخیص از سوابق همین دستگاه:');
    for (final i in issues) {
      summary.writeln('• $i');
    }
    if (worst != null) summary.writeln('• سرور با بیشترین مشکل: $worst');
    if (best != null) summary.writeln('• سرور پایدارتر در سابقه: $best');
    summary.writeln('منبع: ${_activeConfigSource == 'local_config' ? 'کانفیگ شخصی' : 'حساب jetvpn'}');
    return {
      'text': summary.toString().trim(),
      'actions': actions.toSet().toList(),
      'worst': worst,
      'best': best,
      'issues': issues,
    };
  }

  Future<void> _aiRunAction(String action, {Map<String, dynamic>? suggestion}) async {
    switch (action) {
      case 'apply_best':
        final s = suggestion ?? await _computeJetAiSuggestion();
        await _aiApplySuggestion(s);
        break;
      case 'refresh_sub':
        await _onHomeRefreshTap();
        break;
      case 'smart_mode':
        if (mounted) {
          setState(() => connectionModeSmart = true);
        }
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setBool('pref_connection_mode_smart', true);
        } catch (_) {}
        _showToast('مود هوشمند روشن شد');
        break;
      case 'manual_server':
        if (mounted) {
          setState(() => connectionModeSmart = false);
        }
        _showToast('مود دستی — سرور را از فهرست انتخاب کنید');
        break;
      case 'connect':
        if (!_isVpnConnected && !isConnecting) {
          await _toggleConnect();
        }
        break;
      case 'ping':
        await _pingAllServers(allowFallbackSwitch: false);
        break;
      case 'open_shop':
        if (mounted) {
          setState(() => _mainTabIndex = 1);
          Navigator.of(context).maybePop();
        }
        break;
      case 'open_renew':
        await _openRenewPlans();
        break;
      default:
        break;
    }
  }

  Future<void> _aiApplySuggestion(Map<String, dynamic> suggestion) async {
    final idx = suggestion['serverIndex'];
    if (idx is! int || idx < 0 || idx >= serverList.length) {
      _showToast('سرور معتبری برای اعمال نیست', isError: true);
      return;
    }
    final target = serverList[idx];
    final wasSmart = connectionModeSmart;
    // سرور مشخص باید واقعاً همان انتخاب شود؛ مسیر هوشمند بعد از پینگ دوباره عوضش می‌کند
    if (mounted) {
      setState(() {
        selectedServerIndex = idx;
        connectionModeSmart = false;
      });
    }
    await _saveSelectedServer(target, index: idx);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('pref_connection_mode_smart', false);
      await prefs.setBool('pref_keep_last_server', true);
      preferLastServer = true;
    } catch (_) {}

    await _aiLogEvent('ai_apply', extra: {
      'server': target.name,
      'mode': 'manual_pin',
      'was_smart': wasSmart,
    });

    try {
      if (_isVpnConnected || isConnecting || _isRecovering) {
        await _disconnectSameAsMainButton(reason: 'ai_apply');
        await Future.delayed(const Duration(milliseconds: 500));
      }
      if (!mounted) return;
      // اتصال از مسیر عادی با selectedServerIndex پین‌شده (مود دستی)
      await _toggleConnect();
      _showToast('سرور «${target.name}» اعمال شد');
      // حالت هوشمند را فقط به‌عنوان توصیه نگه نمی‌داریم — کاربر از خانه می‌تواند دوباره هوشمند کند
      if (wasSmart && mounted) {
        _showToast('برای نگه داشتن همین سرور، مود روی دستی ماند. در صورت تمایل دوباره هوشمند را روشن کنید.', isError: false);
      }
    } catch (e) {
      debugPrint('aiApply: $e');
      _showToast('اعمال پیشنهاد کامل نشد', isError: true);
    }
  }

  String _geminiSecureId(String id) => '$_kGeminiSecurePrefix$id';

  Future<Map<String, dynamic>> _geminiLoadMeta() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kGeminiMetaPrefsKey);
      if (raw != null && raw.isNotEmpty) {
        final d = json.decode(raw);
        if (d is Map) return Map<String, dynamic>.from(d);
      }
    } catch (_) {}
    return {
      'activeId': null,
      'autoFailover': false,
      'keys': <dynamic>[],
    };
  }

  Future<void> _geminiSaveMeta(Map<String, dynamic> meta) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kGeminiMetaPrefsKey, json.encode(meta));
  }

  /// مهاجرت کلید تک‌تایی قدیمی به پروفایل اول
  Future<Map<String, dynamic>> _geminiEnsureMigrated() async {
    final meta = await _geminiLoadMeta();
    final keys = (meta['keys'] is List) ? List<dynamic>.from(meta['keys'] as List) : <dynamic>[];
    if (keys.isNotEmpty) return meta;
    try {
      final legacy = await _secureStore.read(key: _kGeminiLegacySecureKey);
      if (legacy != null && legacy.trim().isNotEmpty) {
        final id = 'k${DateTime.now().millisecondsSinceEpoch}';
        await _secureStore.write(key: _geminiSecureId(id), value: legacy.trim());
        keys.add({
          'id': id,
          'name': 'کلید اصلی',
          'status': 'saved',
          'modelsListed': <String>[],
          'modelsOk': <String>[],
          'activeModel': null,
          'lastTestAt': null,
          'lastError': null,
        });
        meta['keys'] = keys;
        meta['activeId'] = id;
        await _geminiSaveMeta(meta);
        _geminiApiLog('migration_legacy_key', action: 'key_storage', message: 'migrated=1');
      }
    } catch (e) {
      _geminiApiLog('migration_failed', action: 'key_storage', exceptionType: e.runtimeType.toString());
    }
    return meta;
  }

  Future<String?> _geminiLoadKeyById(String id) async {
    try {
      final k = await _secureStore.read(key: _geminiSecureId(id));
      if (k == null || k.trim().isEmpty) return null;
      return k.trim();
    } catch (e) {
      _geminiApiLog('secure_storage_read_failed', action: 'key_storage', exceptionType: e.runtimeType.toString());
      return null;
    }
  }

  Future<String?> _geminiLoadKey() async {
    final meta = await _geminiEnsureMigrated();
    final activeId = meta['activeId']?.toString();
    if (activeId == null || activeId.isEmpty) return null;
    return _geminiLoadKeyById(activeId);
  }

  Future<void> _geminiSaveKeyForId(String id, String key) async {
    final k = key.trim();
    if (k.isEmpty) {
      await _secureStore.delete(key: _geminiSecureId(id));
      return;
    }
    await _secureStore.write(key: _geminiSecureId(id), value: k);
  }

  Future<void> _geminiDeleteKeyProfile(String id) async {
    try {
      await _secureStore.delete(key: _geminiSecureId(id));
    } catch (_) {}
    final meta = await _geminiLoadMeta();
    final keys = (meta['keys'] is List) ? List<Map<String, dynamic>>.from(
      (meta['keys'] as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)),
    ) : <Map<String, dynamic>>[];
    keys.removeWhere((e) => '${e['id']}' == id);
    meta['keys'] = keys;
    if ('${meta['activeId']}' == id) {
      meta['activeId'] = keys.isEmpty ? null : keys.first['id'];
    }
    await _geminiSaveMeta(meta);
  }

  /// سازگاری با کد قدیمی
  Future<void> _geminiSaveKey(String key) async {
    final meta = await _geminiEnsureMigrated();
    var activeId = meta['activeId']?.toString();
    if (activeId == null || activeId.isEmpty) {
      activeId = 'k${DateTime.now().millisecondsSinceEpoch}';
      final keys = (meta['keys'] is List) ? List<dynamic>.from(meta['keys'] as List) : <dynamic>[];
      keys.add({
        'id': activeId,
        'name': 'کلید ${keys.length + 1}',
        'status': 'saved',
        'modelsListed': <String>[],
        'modelsOk': <String>[],
        'activeModel': null,
        'lastTestAt': null,
        'lastError': null,
      });
      meta['keys'] = keys;
      meta['activeId'] = activeId;
    }
    await _geminiSaveKeyForId(activeId, key);
    await _geminiSaveMeta(meta);
  }

  Future<void> _geminiDeleteKey() async {
    final meta = await _geminiLoadMeta();
    final activeId = meta['activeId']?.toString();
    if (activeId != null && activeId.isNotEmpty) {
      await _geminiDeleteKeyProfile(activeId);
    }
    try {
      await _secureStore.delete(key: _kGeminiLegacySecureKey);
    } catch (_) {}
  }

  String _geminiSafeContext(Map<String, dynamic>? suggestion) {
    final buf = StringBuffer();
    buf.writeln('اپ: JET VPN $appVersion (build $appVersionCode)');
    buf.writeln('منبع فعال: ${_activeConfigSource == 'local_config' ? 'کانفیگ شخصی' : 'حساب jetvpn'}');
    buf.writeln('حالت اتصال UI: ${connectionModeSmart ? 'هوشمند' : 'دستی'}');
    buf.writeln('تونل: $tunnelMode');
    buf.writeln('وضعیت VPN (UI): ${_isVpnConnected ? 'متصل' : 'قطع'}');
    buf.writeln('تعداد سرور در لیست فعلی: ${serverList.length}');
    if (suggestion != null) {
      final name = '${suggestion['serverName'] ?? ''}';
      final conf = '${suggestion['confidence'] ?? ''}';
      final ping = suggestion['ping'];
      if (name.isNotEmpty) buf.writeln('پیشنهاد موتور داخلی: $name');
      if (ping is int && ping > 0) buf.writeln('پینگ پیشنهادی: $ping ms');
      if (conf.isNotEmpty) buf.writeln('سطح اطمینان داخلی: $conf');
      final reasons = suggestion['reasons'];
      if (reasons is List && reasons.isNotEmpty) {
        buf.writeln('دلایل موتور داخلی:');
        for (final r in reasons.take(6)) {
          buf.writeln('- $r');
        }
      }
    }
    // خلاصه پلن‌های فروشگاه با همان فیلدهای واقعی UI فروشگاه
    try {
      final planLines = <String>[];
      void addPlan(Map p, {String? group}) {
        final title = '${p['title'] ?? p['name'] ?? p['plan_key'] ?? ''}'.trim();
        if (title.isEmpty) return;
        final priceInt = _planPriceInt(p);
        final priceTxt = priceInt != null
            ? '$priceInt تومان'
            : '${p['price_fmt'] ?? p['price'] ?? '—'}';
        final vol = _planVolText(p);
        final days = _planDaysText(p);
        final badge = _planBadgeFromServer(p);
        final g = (group != null && group.isNotEmpty) ? ' | دسته: $group' : '';
        final b = badge.isNotEmpty ? ' | $badge' : '';
        planLines.add('- $title | قیمت: $priceTxt | حجم: $vol | مدت: $days$b$g');
      }

      for (final p in _shopFeaturedPlans) {
        if (p is Map) addPlan(Map<String, dynamic>.from(p), group: '${p['_group'] ?? 'پیشنهادی'}');
      }
      for (final g in _shopGroups) {
        if (g is! Map) continue;
        final gt = '${g['title'] ?? g['cat'] ?? ''}';
        final plans = g['plans'];
        if (plans is! List) continue;
        for (final p in plans) {
          if (p is Map) addPlan(Map<String, dynamic>.from(p), group: gt);
        }
      }
      // یکتا کردن خطوط تکراری
      final seen = <String>{};
      final unique = <String>[];
      for (final line in planLines) {
        if (seen.add(line)) unique.add(line);
      }
      if (unique.isNotEmpty) {
        buf.writeln('=== فهرست پلن‌ها و قیمت‌های فعلی اپ (منبع معتبر) ===');
        for (final line in unique.take(40)) {
          buf.writeln(line);
        }
        buf.writeln('=== پایان فهرست پلن‌ها ===');
      } else {
        buf.writeln('فهرست پلن‌ها هنوز روی دستگاه بارگذاری نشده است.');
      }
    } catch (_) {}
    buf.writeln('قوانین پاسخ:');
    buf.writeln('- فارسی، کامل و کاربردی بنویس.');
    buf.writeln('- اگر کاربر درباره اشتراک، پلن، قیمت، حجم یا مدت پرسید، حتماً از «فهرست پلن‌ها و قیمت‌های فعلی» بالا عدد و نام بده؛ فقط نگو برو فروشگاه.');
    buf.writeln('- می‌توانی بگویی جزئیات خرید در تب فروشگاه است، ولی خود قیمت و مشخصات را از فهرست بالا اعلام کن.');
    buf.writeln('- هرگز کانفیگ خام، رمز، کلید API یا اطلاعات پرداخت نخواه.');
    buf.writeln('- پیشنهاد اتصال را فقط توصیه‌ای بده؛ دستور اجرای اتصال نده.');
    return buf.toString();
  }

  /// نام نمایشی کاربرپسند از چند کاراکتر اول کلید (مثل livdub)
  String _geminiDisplayNameFromKey(String apiKey) {
    final k = apiKey.trim();
    if (k.isEmpty) return 'کلید';
    final tail = k.length >= 4 ? k.substring(k.length - 4) : k;
    return '••••$tail';
  }

  String _redactSecrets(String s) {
    try {
      return s.replaceAll(RegExp(r'AIza[0-9A-Za-z_\-]{10,}'), 'AIza***REDACTED***');
    } catch (_) {
      return s;
    }
  }

  /// وقتی تونل JET وصل است، ترافیک خودِ اپ معمولاً از VPN خارج می‌رود (رفتار اندروید).
  /// برای Gemini از پروکسی محلی هسته (HTTP 10809) عبور می‌دهیم تا از تونل برود.
  http.Client _geminiHttpClient() {
    final coreUp = _statusMeansConnected(v2rayStatus.state) || _isVpnConnected;
    if (!coreUp) return http.Client();
    try {
      final io = HttpClient();
      io.connectionTimeout = const Duration(seconds: 20);
      io.findProxy = (uri) => 'PROXY 127.0.0.1:10809';
      return IOClient(io);
    } catch (_) {
      return http.Client();
    }
  }

  Future<http.Response> _geminiHttpGet(Uri uri, {Map<String, String>? headers}) async {
    final client = _geminiHttpClient();
    try {
      return await client.get(uri, headers: headers).timeout(const Duration(seconds: 30));
    } finally {
      client.close();
    }
  }

  Future<http.Response> _geminiHttpPost(Uri uri, {Map<String, String>? headers, Object? body}) async {
    final client = _geminiHttpClient();
    try {
      return await client.post(uri, headers: headers, body: body).timeout(const Duration(seconds: 35));
    } finally {
      client.close();
    }
  }

  /// فهرست مدل‌های API برای یک کلید — مستقل از generateContent
  Future<Map<String, dynamic>> _geminiListModels(String apiKey) async {
    final key = apiKey.trim();
    if (key.isEmpty) {
      return {'ok': false, 'code': 'no_key', 'msg': 'کلید خالی است', 'models': <String>[], 'bodyKind': ''};
    }
    // سبک استاندارد Developer API: key در query (همان الگوی رایج کلاینت‌های موفق)
    final uri = Uri.parse('https://generativelanguage.googleapis.com/v1beta/models').replace(
      queryParameters: {'pageSize': '100'},
    );
    final epLabel = 'GET /v1beta/models';
    _geminiApiLog('list_models_started', action: 'discover', endpoint: epLabel, method: 'GET',
        message: (_statusMeansConnected(v2rayStatus.state) || _isVpnConnected) ? 'via=local_proxy_10809' : 'via=direct');
    try {
      final res = await _geminiHttpGet(
        uri,
        headers: {
          'Accept': 'application/json',
          'x-goog-api-key': key,
          'User-Agent': 'JET-VPN/$appVersion (Flutter; Google-Generative-Language)',
        },
      );

      final desc = _geminiDescribeResponse(res);
      Map<String, dynamic>? decoded;
      try {
        final d = json.decode(res.body);
        if (d is Map) decoded = Map<String, dynamic>.from(d);
      } catch (_) {}

      if (res.statusCode == 200 && decoded != null) {
        final models = <String>[];
        final rawList = decoded['models'];
        if (rawList is List) {
          for (final m in rawList) {
            if (m is! Map) continue;
            final name = '${m['name'] ?? ''}';
            final methods = m['supportedGenerationMethods'];
            final canGen = methods is List && methods.map((e) => '$e').contains('generateContent');
            if (!canGen) continue;
            var id = name.startsWith('models/') ? name.substring(7) : name;
            final low = id.toLowerCase();
            if (low.contains('embed') ||
                low.contains('aqa') ||
                low.contains('tts') ||
                low.contains('live') ||
                low.contains('imagen') ||
                low.contains('gemma')) {
              continue;
            }
            if (id.isNotEmpty) models.add(id);
          }
        }
        _geminiApiLog(
          'list_models_ok',
          action: 'discover',
          endpoint: epLabel,
          method: 'GET',
          httpStatus: 200,
          contentType: desc['contentType'],
          server: desc['server'],
          requestId: desc['requestId'],
          bodyKind: 'json',
          message: 'count=${models.length}',
        );
        return {'ok': true, 'models': models, 'bodyKind': 'json'};
      }

      String status = '', apiMessage = '';
      if (decoded != null && decoded['error'] is Map) {
        final err = Map<String, dynamic>.from(decoded['error'] as Map);
        status = '${err['status'] ?? ''}';
        apiMessage = '${err['message'] ?? ''}';
      }
      final kind = desc['bodyKind'] ?? 'unknown';
      _geminiApiLog(
        'list_models_failed',
        action: 'discover',
        endpoint: epLabel,
        method: 'GET',
        httpStatus: res.statusCode,
        contentType: desc['contentType'],
        server: desc['server'],
        requestId: desc['requestId'],
        bodyKind: kind,
        apiStatus: status.isEmpty ? null : status,
        message: apiMessage.isNotEmpty ? apiMessage : (desc['snippet'] ?? ''),
      );

      String code = 'http_${res.statusCode}';
      String msg;
      if (kind == 'html_gateway') {
        code = 'network_gateway';
        msg =
            'پاسخ ۴۰۳ از نوع HTML دریافت شد (احتمالاً فیلتر شبکه، VPN، یا لایهٔ واسط — نه JSON رسمی Gemini). یک‌بار بدون VPN یا با سرور دیگر امتحان کنید. اگر در اپ دیگری با همین کلید کار می‌کند، محدودیت Application/IP کلید در Google AI Studio را هم بررسی کنید.';
      } else if (res.statusCode == 403) {
        code = 'forbidden';
        msg = apiMessage.isNotEmpty
            ? apiMessage
            : 'دسترسی رد شد (۴۰۳). Generative Language API را برای پروژهٔ کلید فعال کنید و محدودیت‌های کلید را بررسی کنید.';
      } else if (res.statusCode == 400) {
        code = 'invalid';
        msg = apiMessage.isNotEmpty ? apiMessage : 'درخواست list نامعتبر بود.';
      } else {
        msg = apiMessage.isNotEmpty ? apiMessage : 'خطای list مدل‌ها (${res.statusCode})';
      }
      return {'ok': false, 'code': code, 'msg': msg, 'models': <String>[], 'bodyKind': kind};
    } on TimeoutException {
      _geminiApiLog('list_models_exception', action: 'discover', endpoint: epLabel, method: 'GET',
          exceptionType: 'TimeoutException');
      return {
        'ok': false,
        'code': 'network',
        'msg': 'زمان list مدل‌ها تمام شد.',
        'models': <String>[],
        'bodyKind': '',
      };
    } catch (e) {
      _geminiApiLog('list_models_exception', action: 'discover', endpoint: epLabel, method: 'GET',
          exceptionType: e.runtimeType.toString());
      return {
        'ok': false,
        'code': 'network',
        'msg': 'دریافت فهرست مدل‌ها ناموفق بود',
        'models': <String>[],
        'bodyKind': '',
      };
    }
  }

  /// آزمایش سبک generateContent روی چند مدل
  Future<Map<String, dynamic>> _geminiProbeModels(String apiKey, List<String> candidates) async {
    final okModels = <String>[];
    final failed = <Map<String, String>>[];
    final toTry = candidates.take(_kGeminiMaxProbeModels).toList();
    if (toTry.isEmpty) {
      toTry.addAll(_kGeminiModelFallback.take(_kGeminiMaxProbeModels));
    }
    for (final model in toTry) {
      final r = await _geminiGenerateRaw(
        apiKey: apiKey,
        model: model,
        userText: 'فقط یک کلمه بگو: آماده',
        suggestion: null,
        diagnosticAction: 'probe',
      );
      if (r['ok'] == true) {
        okModels.add(model);
      } else {
        failed.add({'model': model, 'code': '${r['code']}', 'msg': '${r['msg']}'});
        // 403 روی کلید — ادامه روی مدل‌های دیگر معمولاً بی‌فایده است
        final c = '${r['code']}';
        // ۴۰۳ کلید/شبکه: مدل بعدی را کور آزمایش نکن
        if (c == 'forbidden' || c == 'invalid' || c == 'network_gateway' || c == 'network') {
          break;
        }
      }
      await Future.delayed(const Duration(milliseconds: 350));
    }
    return {'okModels': okModels, 'failed': failed};
  }

  Future<Map<String, dynamic>> _geminiGenerateRaw({
    required String apiKey,
    required String model,
    required String userText,
    Map<String, dynamic>? suggestion,
    String diagnosticAction = 'chat',
  }) async {
    final key = apiKey.trim();
    if (key.isEmpty) {
      return {'ok': false, 'code': 'no_key', 'msg': 'کلید Gemini وارد نشده است.'};
    }
    var systemCtx = _geminiSafeContext(suggestion);
    try {
      final diag = await _aiDiagnoseFromLog();
      systemCtx = """$systemCtx

وضعیت تشخیص اتصال:
${diag['text']}""";
    } catch (_) {}
    final bodyStr = json.encode({
      'contents': [
        {
          'parts': [
            {'text': '$systemCtx\n\nسؤال کاربر:\n${userText.trim()}'},
          ],
        }
      ],
      'generationConfig': {'temperature': 0.4, 'maxOutputTokens': 2048},
    });
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent',
    );
    final epLabel = 'POST /v1beta/models/$model:generateContent';
    try {
      final res = await _geminiHttpPost(
        uri,
        headers: {
          'Content-Type': 'application/json; charset=utf-8',
          'Accept': 'application/json',
          'x-goog-api-key': key,
          'User-Agent': 'JET-VPN/$appVersion (Flutter; Google-Generative-Language)',
        },
        body: bodyStr,
      );

      final desc = _geminiDescribeResponse(res);
      Map<String, dynamic>? decoded;
      try {
        final d = json.decode(res.body);
        if (d is Map) decoded = Map<String, dynamic>.from(d);
      } catch (_) {}

      if (res.statusCode == 200 && decoded != null) {
        final candidates = decoded['candidates'];
        String responseText = '';
        if (candidates is List && candidates.isNotEmpty) {
          final c = candidates.first;
          if (c is Map && c['content'] is Map && c['content']['parts'] is List) {
            final buf = StringBuffer();
            for (final part in c['content']['parts']) {
              if (part is Map && part['text'] != null) buf.write(part['text']);
            }
            responseText = buf.toString().trim();
          }
        }
        if (responseText.isEmpty) {
          _geminiApiLog('response_empty', action: diagnosticAction, endpoint: epLabel, method: 'POST',
              httpStatus: 200, model: model, bodyKind: 'json');
          return {'ok': false, 'code': 'empty', 'msg': 'پاسخ خالی از Gemini دریافت شد.'};
        }
        _geminiApiLog('request_success', action: diagnosticAction, endpoint: epLabel, method: 'POST',
            httpStatus: 200, model: model, bodyKind: 'json', contentType: desc['contentType']);
        return {'ok': true, 'text': responseText, 'model': model};
      }

      String status = '', apiMessage = '';
      if (decoded != null && decoded['error'] is Map) {
        final err = Map<String, dynamic>.from(decoded['error'] as Map);
        status = '${err['status'] ?? ''}';
        apiMessage = '${err['message'] ?? ''}';
      }
      final kind = desc['bodyKind'] ?? 'unknown';
      _geminiApiLog(
        'request_failed',
        action: diagnosticAction,
        endpoint: epLabel,
        method: 'POST',
        httpStatus: res.statusCode,
        model: model,
        contentType: desc['contentType'],
        server: desc['server'],
        requestId: desc['requestId'],
        bodyKind: kind,
        apiStatus: status.isEmpty ? null : status,
        message: apiMessage.isNotEmpty ? apiMessage : (desc['snippet'] ?? ''),
      );

      String code = 'http_${res.statusCode}';
      String msg = 'خطای Gemini (کد ${res.statusCode})';
      if (kind == 'html_gateway') {
        code = 'network_gateway';
        msg =
            'پاسخ ۴۰۳ HTML (شبکه/فیلتر). اگر به VPN جت وصل هستید، درخواست از پروکسی محلی تونل ارسال شده؛ سرور را عوض کنید یا چند لحظه بعد دوباره تلاش کنید.';
      } else if (status.contains('INVALID') || res.statusCode == 400) {
        code = 'invalid';
        msg = apiMessage.isNotEmpty ? (apiMessage.length > 160 ? '${apiMessage.substring(0, 160)}…' : apiMessage) : 'کلید یا درخواست نامعتبر است.';
      } else if (status.contains('PERMISSION') || res.statusCode == 403) {
        code = 'forbidden';
        msg = apiMessage.isNotEmpty
            ? (apiMessage.length > 180 ? '${apiMessage.substring(0, 180)}…' : apiMessage)
            : 'دسترسی کلید محدود است یا API برای این پروژه فعال نیست.';
      } else if (res.statusCode == 429 || status.contains('RESOURCE_EXHAUSTED')) {
        code = 'quota';
        msg = 'سهمیه یا محدودیت نرخ پر شده است.';
      } else if (res.statusCode == 404) {
        code = 'model';
        msg = 'مدل در دسترس این کلید نیست.';
      } else if (apiMessage.isNotEmpty) {
        msg = apiMessage.length > 160 ? '${apiMessage.substring(0, 160)}…' : apiMessage;
      }
      return {'ok': false, 'code': code, 'msg': msg, 'bodyKind': kind};
    } on TimeoutException {
      _geminiApiLog('transport_exception', action: diagnosticAction, endpoint: epLabel, method: 'POST',
          model: model, exceptionType: 'TimeoutException');
      return {'ok': false, 'code': 'network', 'msg': 'پاسخ Gemini طول کشید. شبکه یا فیلتر را بررسی کنید.'};
    } catch (e) {
      _geminiApiLog('transport_exception', action: diagnosticAction, endpoint: epLabel, method: 'POST',
          model: model, exceptionType: e.runtimeType.toString());
      return {'ok': false, 'code': 'network', 'msg': 'ارتباط با سرور Gemini برقرار نشد.'};
    }
  }

  Future<Map<String, dynamic>> _geminiGenerate({
    required String apiKey,
    required String userText,
    Map<String, dynamic>? suggestion,
    String diagnosticAction = 'chat',
    String? preferredModel,
  }) async {
    // قبل از پاسخ، پلن‌ها را در صورت نیاز تازه کن تا قیمت‌ها در context باشند
    try {
      if (!_shopPlansLoaded && _activeConfigSource != 'local_config') {
        await _ensureShopData();
      }
    } catch (_) {}
    final meta = await _geminiEnsureMigrated();
    final activeId = meta['activeId']?.toString();
    List<String> tryModels = [];
    if (preferredModel != null && preferredModel.isNotEmpty) {
      tryModels.add(preferredModel);
    }
    if (activeId != null) {
      final keys = (meta['keys'] is List) ? List<Map<String, dynamic>>.from(
        (meta['keys'] as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)),
      ) : <Map<String, dynamic>>[];
      Map<String, dynamic>? profile;
      for (final k in keys) {
        if ('${k['id']}' == activeId) {
          profile = k;
          break;
        }
      }
      if (profile != null) {
        final am = '${profile['activeModel'] ?? ''}';
        if (am.isNotEmpty && !tryModels.contains(am)) tryModels.add(am);
        final okList = profile['modelsOk'];
        if (okList is List) {
          for (final m in okList) {
            final s = '$m';
            if (s.isNotEmpty && !tryModels.contains(s)) tryModels.add(s);
          }
        }
      }
    }
    // fallback ثابت فقط اگر هیچ مدل تأییدشده‌ای نداریم
    if (tryModels.isEmpty) {
      for (final m in _kGeminiModelFallback) {
        if (!tryModels.contains(m)) tryModels.add(m);
      }
    }
    if (tryModels.isEmpty) tryModels.add(_kGeminiModel);

    _geminiApiLog('request_started', action: diagnosticAction, endpoint: 'POST generateContent',
        method: 'POST', message: 'candidates=${tryModels.length}');

    Map<String, dynamic>? lastFail;
    for (final model in tryModels) {
      final r = await _geminiGenerateRaw(
        apiKey: apiKey,
        model: model,
        userText: userText,
        suggestion: suggestion,
        diagnosticAction: diagnosticAction,
      );
      if (r['ok'] == true) return r;
      lastFail = r;
      final code = '${r['code']}';
      // فقط 404 مدل → مدل بعدی؛ ۴۰۳/شبکه/کلید را تکرار نکن
      if (code != 'model' && code != 'http_404') {
        break;
      }
    }
    return lastFail ?? {'ok': false, 'code': 'error', 'msg': 'درخواست Gemini ناموفق بود.'};
  }

  Future<Map<String, dynamic>> _geminiValidateKey(String apiKey) async {
    return _geminiGenerate(
      apiKey: apiKey,
      userText: 'فقط با یک جمله کوتاه فارسی بگو آماده‌ای.',
      suggestion: null,
      diagnosticAction: 'wizard_test',
    );
  }

  /// افزودن کلید + list + probe و ذخیره نتایج
  Future<Map<String, dynamic>> _geminiAddAndDiscover({
    required String apiKey,
    required String displayName,
  }) async {
    final key = apiKey.trim();
    if (key.length < 20) {
      return {'ok': false, 'msg': 'کلید خیلی کوتاه است.'};
    }
    final id = 'k${DateTime.now().millisecondsSinceEpoch}';
    await _geminiSaveKeyForId(id, key);

    final listRes = await _geminiListModels(key);
    final listed = (listRes['models'] is List)
        ? (listRes['models'] as List).map((e) => '$e').toList()
        : <String>[];

    // اگر list با ۴۰۳/شبکه شکست خورد، generateContent کور امتحان نشود
    final listCode = '${listRes['code'] ?? ''}';
    if (listRes['ok'] != true &&
        (listCode == 'forbidden' ||
            listCode == 'network_gateway' ||
            listCode == 'network' ||
            listCode == 'invalid')) {
      final metaEarly = await _geminiLoadMeta();
      final keysEarly = (metaEarly['keys'] is List)
          ? List<Map<String, dynamic>>.from(
              (metaEarly['keys'] as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)),
            )
          : <Map<String, dynamic>>[];
      final profileEarly = {
        'id': id,
        'name': displayName.trim().isEmpty ? _geminiDisplayNameFromKey(key) : displayName.trim(),
        'status': 'error',
        'modelsListed': <String>[],
        'modelsOk': <String>[],
        'activeModel': null,
        'lastTestAt': DateTime.now().toIso8601String(),
        'lastError': '${listRes['msg']}',
      };
      keysEarly.add(profileEarly);
      metaEarly['keys'] = keysEarly;
      metaEarly['activeId'] = id;
      await _geminiSaveMeta(metaEarly);
      return {'ok': false, 'msg': '${listRes['msg']}', 'profile': profileEarly};
    }

    List<String> probeTargets = listed;
    // فقط وقتی list موفق است مدل‌های list مبنا هستند؛ fallback فقط اگر list خالی ولی 200 بود
    if (probeTargets.isEmpty && listRes['ok'] == true) {
      probeTargets = List<String>.from(_kGeminiModelFallback);
    }
    // مدل‌های تصویری/امبدینگ برای چت متنی مناسب نیستند
    probeTargets = probeTargets.where((s) {
      final l = s.toLowerCase();
      return !l.contains('image') &&
          !l.contains('embed') &&
          !l.contains('tts') &&
          !l.contains('live') &&
          !l.contains('omni');
    }).toList();
    probeTargets.sort((a, b) {
      int score(String s) {
        final l = s.toLowerCase();
        if (l.contains('flash-preview') || l == 'gemini-3-flash-preview') return 0;
        if (l.contains('3-flash') || l.contains('3.5-flash')) return 1;
        if (l.contains('flash') && !l.contains('lite')) return 2;
        if (l.contains('flash')) return 3;
        if (l.contains('pro')) return 4;
        return 5;
      }
      return score(a).compareTo(score(b));
    });

    final probe = probeTargets.isEmpty
        ? {'okModels': <String>[], 'failed': <Map<String, String>>[]}
        : await _geminiProbeModels(key, probeTargets);
    final okModels = (probe['okModels'] is List)
        ? (probe['okModels'] as List).map((e) => '$e').toList()
        : <String>[];

    final meta = await _geminiLoadMeta();
    final keys = (meta['keys'] is List) ? List<Map<String, dynamic>>.from(
      (meta['keys'] as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)),
    ) : <Map<String, dynamic>>[];

    String status = 'error';
    String? lastError;
    if (okModels.isNotEmpty) {
      status = 'ready';
    } else if (listRes['ok'] == true && listed.isNotEmpty) {
      status = 'listed_only';
      lastError = 'مدل‌ها list شدند اما تست generateContent موفق نبود.';
    } else {
      status = 'error';
      lastError = '${listRes['msg'] ?? 'شناسایی ناموفق'}';
    }

    final profile = {
      'id': id,
      'name': displayName.trim().isEmpty ? _geminiDisplayNameFromKey(key) : displayName.trim(),
      'status': status,
      'modelsListed': listed,
      'modelsOk': okModels,
      'activeModel': okModels.isNotEmpty ? okModels.first : null,
      'lastTestAt': DateTime.now().toIso8601String(),
      'lastError': lastError,
    };
    keys.add(profile);
    meta['keys'] = keys;
    if (meta['activeId'] == null || okModels.isNotEmpty) {
      meta['activeId'] = id;
    }
    await _geminiSaveMeta(meta);

    if (okModels.isEmpty) {
      return {
        'ok': false,
        'msg': lastError ?? 'هیچ مدل موفقی برای این کلید پیدا نشد.',
        'profile': profile,
      };
    }
    return {'ok': true, 'msg': 'کلید آماده است · مدل: ${okModels.first}', 'profile': profile};
  }

  Future<Map<String, dynamic>> _geminiRediscover(String id) async {
    final key = await _geminiLoadKeyById(id);
    if (key == null) return {'ok': false, 'msg': 'کلید یافت نشد'};
    final meta = await _geminiLoadMeta();
    final keys = (meta['keys'] is List) ? List<Map<String, dynamic>>.from(
      (meta['keys'] as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)),
    ) : <Map<String, dynamic>>[];
    final idx = keys.indexWhere((e) => '${e['id']}' == id);
    if (idx < 0) return {'ok': false, 'msg': 'پروفایل یافت نشد'};

    final listRes = await _geminiListModels(key);
    final listed = (listRes['models'] is List)
        ? (listRes['models'] as List).map((e) => '$e').toList()
        : <String>[];
    var probeTargets = listed.isNotEmpty ? listed : List<String>.from(_kGeminiModelFallback);
    probeTargets = probeTargets.where((s) {
      final l = s.toLowerCase();
      return !l.contains('image') && !l.contains('embed') && !l.contains('tts');
    }).toList();
    probeTargets.sort((a, b) {
      int score(String s) {
        final l = s.toLowerCase();
        if (l.contains('flash-preview') || l.contains('3-flash')) return 0;
        if (l.contains('flash')) return 1;
        return 2;
      }
      return score(a).compareTo(score(b));
    });
    final probe = await _geminiProbeModels(key, probeTargets);
    final okModels = (probe['okModels'] is List)
        ? (probe['okModels'] as List).map((e) => '$e').toList()
        : <String>[];

    keys[idx]['modelsListed'] = listed;
    keys[idx]['modelsOk'] = okModels;
    keys[idx]['activeModel'] = okModels.isNotEmpty ? okModels.first : keys[idx]['activeModel'];
    keys[idx]['status'] = okModels.isNotEmpty ? 'ready' : 'error';
    keys[idx]['lastTestAt'] = DateTime.now().toIso8601String();
    keys[idx]['lastError'] = okModels.isEmpty ? (listRes['msg'] ?? 'تست ناموفق') : null;
    meta['keys'] = keys;
    await _geminiSaveMeta(meta);
    return {
      'ok': okModels.isNotEmpty,
      'msg': okModels.isNotEmpty ? 'مدل‌های موفق: ${okModels.length}' : '${keys[idx]['lastError']}',
      'profile': keys[idx],
    };
  }

  /// هر چند ساعت یک‌بار پینگ نرم در پس‌زمینه (بدون قطع اتصال) برای کیفیت پیشنهاد ه.م
  Future<void> _aiMaybeBackgroundProbe() async {
    try {
      final now = DateTime.now().millisecondsSinceEpoch;
      if (now - _aiBgProbeAtMs < 3 * 3600 * 1000) return;
      if (!mounted || serverList.isEmpty) return;
      if (isConnecting || isPingingAll || _isRecovering) return;
      _aiBgProbeAtMs = now;
      // پینگ سبک همه سرورها بدون سوئیچ خودکار
      await _pingAllServers(allowFallbackSwitch: false).timeout(const Duration(seconds: 25));
      for (final s in serverList) {
        if (s.ping > 0) {
          unawaited(_aiLogEvent('ping_sample', extra: {
            'server': s.name,
            'ping': s.ping,
            'bg': true,
          }));
        }
      }
    } catch (_) {}
  }

  Future<void> _openJetAiSpace() async {
    if (!mounted) return;
    if (_jetAiSheetOpen) return;
    _jetAiSheetOpen = true;
    _jetAiBannerMsg = null;
    unawaited(_aiLogEvent('ai_open'));

    Map<String, dynamic> suggestion = {
      'serverIndex': -1,
      'serverName': '',
      'ping': -1,
      'mode': connectionModeSmart ? 'smart' : 'manual',
      'reasons': <String>['در حال بررسی سرورها و سابقه اتصال شما…'],
      'logCount': 0,
      'source': _activeConfigSource,
      'confidence': 'low',
      '__started': false,
    };
    var loading = true;
    List<Map<String, dynamic>> logPreview = [];
    String? sheetMsg;
    bool sheetMsgError = false;

    final geminiKeyCtrl = TextEditingController();
    final geminiAskCtrl = TextEditingController();
    var geminiBusy = false;
    String geminiReply = '';
    var showAddKey = false;
    var geminiLastAutoChecked = '';
    var aiActionIds = <String>[];
    Map<String, dynamic> geminiMeta = {
      'activeId': null,
      'autoFailover': false,
      'keys': <dynamic>[],
    };

    try {
      geminiMeta = await _geminiEnsureMigrated();
    } catch (_) {}

    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) {
          return Directionality(
            textDirection: TextDirection.rtl,
            child: StatefulBuilder(
              builder: (ctx, setModal) {
                void showSheetMsg(String m, {bool error = false}) {
                  setModal(() {
                    sheetMsg = m;
                    sheetMsgError = error;
                  });
                  Future.delayed(const Duration(seconds: 5), () {
                    if (ctx.mounted) {
                      setModal(() {
                        if (sheetMsg == m) sheetMsg = null;
                      });
                    }
                  });
                }

                List<Map<String, dynamic>> keyProfiles() {
                  final keys = geminiMeta['keys'];
                  if (keys is! List) return [];
                  return keys
                      .whereType<Map>()
                      .map((e) => Map<String, dynamic>.from(e))
                      .toList();
                }

                if (loading && suggestion['__started'] != true) {
                  suggestion['__started'] = true;
                  Future(() async {
                    try {
                      logPreview = await _aiReadLogForActiveSource();
                      if (ctx.mounted) setModal(() {});
                      final nowMs = DateTime.now().millisecondsSinceEpoch;
                      final canReuse = _aiLastSuggestion != null &&
                          _aiLastSuggestAtMs != null &&
                          (nowMs - _aiLastSuggestAtMs!) < 90000 &&
                          '${_aiLastSuggestion!['source']}' == _activeConfigSource &&
                          serverList.isNotEmpty &&
                          (_aiLastSuggestion!['serverIndex'] is int) &&
                          (_aiLastSuggestion!['serverIndex'] as int) >= 0 &&
                          (_aiLastSuggestion!['serverIndex'] as int) < serverList.length;
                      Map<String, dynamic> s2;
                      if (canReuse) {
                        s2 = Map<String, dynamic>.from(_aiLastSuggestion!);
                        final reasons = List<String>.from(
                            (s2['reasons'] is List) ? (s2['reasons'] as List).map((e) => '$e') : []);
                        reasons.insert(0, 'همان پیشنهاد اخیر (کمتر از ۹۰ ثانیه پیش).');
                        s2['reasons'] = reasons;
                      } else {
                        if (serverList.isNotEmpty) {
                          try {
                            await _pingAllServers(allowFallbackSwitch: false)
                                .timeout(const Duration(seconds: 10));
                          } catch (_) {}
                        }
                        s2 = await _computeJetAiSuggestion();
                        _aiLastSuggestion = Map<String, dynamic>.from(s2);
                        _aiLastSuggestAtMs = nowMs;
                      }
                      if (ctx.mounted) {
                        setModal(() {
                          suggestion = {...s2, '__started': true};
                          loading = false;
                        });
                      }
                    } catch (_) {
                      if (ctx.mounted) {
                        setModal(() {
                          loading = false;
                          suggestion = {
                            ...suggestion,
                            'reasons': ['تحلیل کامل نشد؛ بعداً دوباره تلاش کنید.'],
                            '__started': true,
                          };
                        });
                      }
                    }
                  });
                }

                final reasons = (suggestion['reasons'] is List)
                    ? (suggestion['reasons'] as List).map((e) => '$e').toList()
                    : <String>[];
                final name = '${suggestion['serverName'] ?? ''}';
                final ping = suggestion['ping'];
                final mode = '${suggestion['mode'] ?? ''}';
                final src = '${suggestion['source'] ?? ''}';
                final conf = '${suggestion['confidence'] ?? 'low'}';
                final profiles = keyProfiles();
                final activeId = '${geminiMeta['activeId'] ?? ''}';

                final kb = MediaQuery.of(ctx).viewInsets.bottom;
                return Padding(
                  padding: EdgeInsets.only(bottom: kb),
                  child: Container(
                  height: MediaQuery.of(ctx).size.height * 0.9 - (kb > 0 ? kb * 0.15 : 0),
                  decoration: const BoxDecoration(
                    borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF1A1035), Color(0xFF0B1224), Color(0xFF070B18)],
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Column(
                      children: [
                        const SizedBox(height: 10),
                        Container(
                          width: 42,
                          height: 4,
                          decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(4)),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(colors: [
                                    const Color(0xFFA78BFA).withOpacity(0.9),
                                    const Color(0xFF22D3EE).withOpacity(0.7),
                                  ]),
                                ),
                                child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 22),
                              ),
                              const SizedBox(width: 12),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('هوش مصنوعی JET',
                                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 17)),
                                    SizedBox(height: 2),
                                    Text('پیشنهاد داخلی بالا · Gemini اختیاری پایین',
                                        style: TextStyle(color: Colors.white54, fontSize: 11.5)),
                                  ],
                                ),
                              ),
                              IconButton(
                                onPressed: () => Navigator.pop(ctx),
                                icon: const Icon(Icons.close_rounded, color: Colors.white54),
                              ),
                            ],
                          ),
                        ),
                        if (loading)
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                            child: LinearProgressIndicator(
                              minHeight: 3,
                              backgroundColor: Colors.white10,
                              color: Color(0xFFA78BFA),
                            ),
                          ),
                        if (sheetMsg != null && sheetMsg!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(18, 4, 18, 6),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              decoration: BoxDecoration(
                                color: sheetMsgError
                                    ? const Color(0xFF7F1D1D).withOpacity(0.9)
                                    : const Color(0xFF14532D).withOpacity(0.9),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(sheetMsg!,
                                  style: const TextStyle(color: Colors.white, fontSize: 12.5, height: 1.35)),
                            ),
                          ),
                        Expanded(
                          child: ListView(
                            padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
                            children: [
                              // ── پیشنهاد اتصال (موتور داخلی) ──
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: const Color(0xFFA78BFA).withOpacity(0.35)),
                                  gradient: LinearGradient(colors: [
                                    const Color(0xFFA78BFA).withOpacity(0.14),
                                    const Color(0xFF22D3EE).withOpacity(0.08),
                                  ]),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const Text('پیشنهاد اتصال',
                                            style: TextStyle(
                                                color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
                                        const Spacer(),
                                        if (loading)
                                          const SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(strokeWidth: 2),
                                          )
                                        else
                                          Text(
                                            conf == 'high'
                                                ? 'پیشنهاد مطمئن'
                                                : conf == 'medium'
                                                    ? 'پیشنهاد متوسط'
                                                    : 'پیشنهاد اولیه',
                                            style: TextStyle(
                                              color: conf == 'high'
                                                  ? const Color(0xFF34D399)
                                                  : conf == 'medium'
                                                      ? const Color(0xFFFBBF24)
                                                      : Colors.white38,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      loading
                                          ? 'در حال پینگ و تحلیل…'
                                          : (name.isEmpty ? 'سروری پیشنهاد نشد' : name),
                                      style: const TextStyle(
                                          color: Color(0xFFC4B5FD), fontWeight: FontWeight.w900, fontSize: 18),
                                    ),
                                    if (!loading) ...[
                                      const SizedBox(height: 6),
                                      Text(
                                        [
                                          if (ping is int && ping > 0) 'پینگ $ping ms',
                                          mode == 'smart' ? 'حالت هوشمند' : 'حالت دستی',
                                          src == 'local_config' ? 'منبع: شخصی' : 'منبع: jetvpn',
                                        ].join(' · '),
                                        style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                                      ),
                                    ],
                                    const SizedBox(height: 12),
                                    ...reasons.map(
                                      (r) => Padding(
                                        padding: const EdgeInsets.only(bottom: 6),
                                        child: Row(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            const Text('• ', style: TextStyle(color: Color(0xFF22D3EE))),
                                            Expanded(
                                              child: Text(r,
                                                  style: const TextStyle(
                                                      color: Colors.white70, height: 1.35, fontSize: 13)),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    SizedBox(
                                      width: double.infinity,
                                      child: ElevatedButton.icon(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: const Color(0xFFA78BFA),
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(vertical: 14),
                                          shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(14)),
                                        ),
                                        onPressed: (loading || name.isEmpty)
                                            ? null
                                            : () async {
                                                Navigator.pop(ctx);
                                                await _aiApplySuggestion(suggestion);
                                              },
                                        icon: const Icon(Icons.bolt_rounded),
                                        label: const Text('اعمال پیشنهاد',
                                            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: loading
                                          ? null
                                          : () async {
                                              setModal(() {
                                                loading = true;
                                                suggestion = {
                                                  ...suggestion,
                                                  '__started': true,
                                                  'reasons': ['تحلیل دوباره…'],
                                                };
                                              });
                                              try {
                                                if (serverList.isNotEmpty) {
                                                  await _pingAllServers(allowFallbackSwitch: false)
                                                      .timeout(const Duration(seconds: 10));
                                                }
                                              } catch (_) {}
                                              final s2 = await _computeJetAiSuggestion();
                                              _aiLastSuggestion = Map<String, dynamic>.from(s2);
                                              _aiLastSuggestAtMs = DateTime.now().millisecondsSinceEpoch;
                                              setModal(() {
                                                suggestion = {...s2, '__started': true};
                                                loading = false;
                                              });
                                            },
                                      child: const Text('تحلیل دوباره',
                                          style: TextStyle(color: Color(0xFF22D3EE))),
                                    ),

                                    TextButton(
                                      onPressed: loading
                                          ? null
                                          : () async {
                                              setModal(() => geminiBusy = true);
                                              try {
                                                final r = await _aiMicroSpeedProbe();
                                                if (!ctx.mounted) return;
                                                if (r == null || r['ok'] != true) {
                                                  showSheetMsg('${r?['msg'] ?? 'تست سرعت انجام نشد'}', error: true);
                                                } else {
                                                  final left = r['remaining'];
                                                  showSheetMsg(
                                                    'سرعت تقریبی: ${(r['mbps'] as num).toStringAsFixed(2)} مگابایت بر ثانیه'
                                                    '${left is int ? ' (امروز $left بار دیگر)' : ''} — تخمینی است.',
                                                  );
                                                }
                                              } finally {
                                                if (ctx.mounted) setModal(() => geminiBusy = false);
                                              }
                                            },
                                      child: const Text('سنجش سرعت کوتاه (اختیاری)',
                                          style: TextStyle(color: Color(0xFFA78BFA))),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                'رویدادهای محلی: ${suggestion['logCount'] ?? logPreview.length}',
                                style: const TextStyle(color: Colors.white38, fontSize: 11.5),
                              ),
                              const SizedBox(height: 18),
                              // ── Gemini یکپارچه (ویزارد + کلیدها + دستیار) ──
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: const Color(0xFF22D3EE).withOpacity(0.3)),
                                  color: Colors.white.withOpacity(0.03),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Row(
                                      children: [
                                        Icon(Icons.auto_awesome, color: Color(0xFF22D3EE), size: 18),
                                        SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            'دستیار Gemini',
                                            style: TextStyle(
                                                color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    const Text(
                                      'اختیاری است. بدون کلید هم پیشنهاد اتصال داخلی کار می‌کند. کلید فقط روی همین گوشی می‌ماند و به سرور JET ارسال نمی‌شود.',
                                      style: TextStyle(color: Colors.white38, fontSize: 11.5, height: 1.35),
                                    ),
                                    const SizedBox(height: 12),
                                    // وضعیت کلیدهای موجود
                                    ...profiles.map((pr) {
                                      final id = '${pr['id']}';
                                      final isActive = id == activeId;
                                      final st = '${pr['status'] ?? ''}';
                                      final okN = (pr['modelsOk'] is List) ? (pr['modelsOk'] as List).length : 0;
                                      final am = '${pr['activeModel'] ?? '—'}';
                                      return Container(
                                        margin: const EdgeInsets.only(bottom: 8),
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(14),
                                          border: Border.all(
                                            color: isActive
                                                ? const Color(0xFF22D3EE).withOpacity(0.55)
                                                : Colors.white12,
                                          ),
                                          color: isActive
                                              ? const Color(0xFF22D3EE).withOpacity(0.08)
                                              : Colors.white.withOpacity(0.02),
                                        ),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    '${pr['name'] ?? 'کلید'}',
                                                    style: const TextStyle(
                                                        color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14),
                                                  ),
                                                ),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                                  decoration: BoxDecoration(
                                                    color: isActive
                                                        ? const Color(0xFF34D399).withOpacity(0.15)
                                                        : Colors.white10,
                                                    borderRadius: BorderRadius.circular(20),
                                                  ),
                                                  child: Text(
                                                    isActive ? 'فعال' : (st == 'ready' ? 'آماده' : 'نیاز به بررسی'),
                                                    style: TextStyle(
                                                      color: isActive ? const Color(0xFF34D399) : Colors.white54,
                                                      fontSize: 11,
                                                      fontWeight: FontWeight.w700,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              okN > 0 ? 'مدل: $am' : 'هنوز مدل تأییدشده ندارد',
                                              style: const TextStyle(color: Colors.white54, fontSize: 11.5),
                                            ),
                                            const SizedBox(height: 6),
                                            Wrap(
                                              spacing: 4,
                                              children: [
                                                if (!isActive)
                                                  TextButton(
                                                    onPressed: geminiBusy
                                                        ? null
                                                        : () async {
                                                            geminiMeta['activeId'] = id;
                                                            await _geminiSaveMeta(geminiMeta);
                                                            setModal(() {});
                                                            showSheetMsg('این کلید فعال شد');
                                                          },
                                                    child: const Text('فعال کردن',
                                                        style: TextStyle(color: Color(0xFF22D3EE), fontSize: 12)),
                                                  ),
                                                TextButton(
                                                  onPressed: geminiBusy
                                                      ? null
                                                      : () async {
                                                          setModal(() => geminiBusy = true);
                                                          final r = await _geminiRediscover(id);
                                                          geminiMeta = await _geminiLoadMeta();
                                                          setModal(() => geminiBusy = false);
                                                          showSheetMsg('${r['msg']}', error: r['ok'] != true);
                                                        },
                                                  child: const Text('بررسی دوباره',
                                                      style: TextStyle(color: Color(0xFFA78BFA), fontSize: 12)),
                                                ),
                                                TextButton(
                                                  onPressed: geminiBusy
                                                      ? null
                                                      : () async {
                                                          await _geminiDeleteKeyProfile(id);
                                                          geminiMeta = await _geminiLoadMeta();
                                                          setModal(() {});
                                                          showSheetMsg('کلید حذف شد');
                                                        },
                                                  child: const Text('حذف',
                                                      style: TextStyle(color: Colors.redAccent, fontSize: 12)),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      );
                                    }),
                                    // ویزارد افزودن کلید
                                    if (showAddKey || profiles.isEmpty) ...[
                                      Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF22D3EE).withOpacity(0.06),
                                          borderRadius: BorderRadius.circular(14),
                                          border: Border.all(color: const Color(0xFF22D3EE).withOpacity(0.2)),
                                        ),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              profiles.isEmpty ? 'راه‌اندازی در ۲ قدم ساده' : 'افزودن کلید جدید',
                                              style: const TextStyle(
                                                  color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13.5),
                                            ),
                                            const SizedBox(height: 8),
                                            const Text(
                                              '۱) از سایت گوگل یک کلید رایگان بگیرید و کپی کنید.\n'
                                              '۲) همان کلید را در کادر زیر بچسبانید؛ به‌محض کامل شدن، خودکار بررسی می‌شود.',
                                              style: TextStyle(color: Colors.white60, fontSize: 12, height: 1.45),
                                            ),
                                            const SizedBox(height: 10),
                                            SizedBox(
                                              width: double.infinity,
                                              child: ElevatedButton.icon(
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: const Color(0xFF22D3EE),
                                                  foregroundColor: Colors.black,
                                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                                  shape: RoundedRectangleBorder(
                                                      borderRadius: BorderRadius.circular(12)),
                                                ),
                                                onPressed: () async {
                                                  final u = Uri.parse('https://aistudio.google.com/apikey');
                                                  try {
                                                    await launchUrl(u, mode: LaunchMode.externalApplication);
                                                  } catch (_) {
                                                    showSheetMsg('مرورگر باز نشد؛ آدرس aistudio.google.com/apikey',
                                                        error: true);
                                                  }
                                                },
                                                icon: const Icon(Icons.open_in_new, size: 18),
                                                label: const Text('دریافت کلید از گوگل',
                                                    style: TextStyle(fontWeight: FontWeight.w800)),
                                              ),
                                            ),
                                            const SizedBox(height: 10),
                                            TextField(
                                              controller: geminiKeyCtrl,
                                              obscureText: true,
                                              enabled: !geminiBusy,
                                              style: const TextStyle(color: Colors.white, fontSize: 13),
                                              decoration: InputDecoration(
                                                labelText: 'کلید را اینجا بچسبانید',
                                                labelStyle: const TextStyle(color: Colors.white38),
                                                hintText: 'با AIza شروع می‌شود…',
                                                hintStyle: const TextStyle(color: Colors.white24, fontSize: 12),
                                                filled: true,
                                                fillColor: Colors.black26,
                                                border: OutlineInputBorder(
                                                    borderRadius: BorderRadius.circular(12)),
                                                suffixIcon: geminiBusy
                                                    ? const Padding(
                                                        padding: EdgeInsets.all(12),
                                                        child: SizedBox(
                                                          width: 18,
                                                          height: 18,
                                                          child: CircularProgressIndicator(strokeWidth: 2),
                                                        ),
                                                      )
                                                    : null,
                                              ),
                                              onChanged: (v) {
                                                final k = v.trim();
                                                if (geminiBusy) return;
                                                if (k.length < 28) return;
                                                // جلوگیری از چندباره
                                                if (k == geminiLastAutoChecked) return;
                                                geminiLastAutoChecked = k;
                                                Future(() async {
                                                  await Future.delayed(const Duration(milliseconds: 600));
                                                  if (!ctx.mounted) return;
                                                  if (geminiKeyCtrl.text.trim() != k) return;
                                                  setModal(() => geminiBusy = true);
                                                  final r = await _geminiAddAndDiscover(
                                                    apiKey: k,
                                                    displayName: '',
                                                  );
                                                  geminiMeta = await _geminiLoadMeta();
                                                  if (!ctx.mounted) return;
                                                  setModal(() {
                                                    geminiBusy = false;
                                                    if (r['ok'] == true) {
                                                      showAddKey = false;
                                                      geminiKeyCtrl.clear();
                                                      geminiLastAutoChecked = '';
                                                    }
                                                  });
                                                  showSheetMsg(
                                                    r['ok'] == true
                                                        ? 'کلید پذیرفته شد و آماده است.'
                                                        : '${r['msg']}',
                                                    error: r['ok'] != true,
                                                  );
                                                });
                                              },
                                            ),
                                            if (geminiBusy)
                                              const Padding(
                                                padding: EdgeInsets.only(top: 8),
                                                child: Text(
                                                  'در حال بررسی کلید و پیدا کردن مدل مناسب…',
                                                  style: TextStyle(color: Color(0xFF22D3EE), fontSize: 11.5),
                                                ),
                                              ),
                                            const SizedBox(height: 6),
                                            const Text(
                                              'نکته: اگر پیام خطای شبکه دیدید، یک‌بار VPN را عوض یا قطع کنید و دوباره کلید را بچسبانید.',
                                              style: TextStyle(color: Colors.white30, fontSize: 10.5, height: 1.3),
                                            ),
                                            if (profiles.isNotEmpty)
                                              TextButton(
                                                onPressed: geminiBusy
                                                    ? null
                                                    : () => setModal(() {
                                                          showAddKey = false;
                                                          geminiKeyCtrl.clear();
                                                        }),
                                                child: const Text('انصراف', style: TextStyle(color: Colors.white54)),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ] else
                                      TextButton.icon(
                                        onPressed: () => setModal(() => showAddKey = true),
                                        icon: const Icon(Icons.add, size: 18, color: Color(0xFF22D3EE)),
                                        label: const Text('کلید دیگر', style: TextStyle(color: Color(0xFF22D3EE))),
                                      ),
                                    if (profiles.length > 1)
                                      SwitchListTile(
                                        contentPadding: EdgeInsets.zero,
                                        activeColor: const Color(0xFF22D3EE),
                                        title: const Text('تعویض خودکار کلید هنگام خطا',
                                            style: TextStyle(color: Colors.white70, fontSize: 12.5)),
                                        subtitle: const Text('پیش‌فرض خاموش — ممکن است سهمیه کلید دیگر مصرف شود',
                                            style: TextStyle(color: Colors.white30, fontSize: 10.5)),
                                        value: geminiMeta['autoFailover'] == true,
                                        onChanged: (v) async {
                                          geminiMeta['autoFailover'] = v;
                                          await _geminiSaveMeta(geminiMeta);
                                          setModal(() {});
                                        },
                                      ),
                                    if (profiles.isNotEmpty) ...[
                                      const SizedBox(height: 8),
                                      TextField(
                                        controller: geminiAskCtrl,
                                        minLines: 2,
                                        maxLines: 5,
                                        style: const TextStyle(color: Colors.white, fontSize: 13),
                                        decoration: InputDecoration(
                                          hintText: 'سؤال خود را بنویسید…',
                                          hintStyle: const TextStyle(color: Colors.white30, fontSize: 12),
                                          filled: true,
                                          fillColor: Colors.black26,
                                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      SizedBox(
                                        width: double.infinity,
                                        child: OutlinedButton.icon(
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: const Color(0xFF22D3EE),
                                            side: const BorderSide(color: Color(0xFF22D3EE)),
                                            padding: const EdgeInsets.symmetric(vertical: 12),
                                          ),
                                          onPressed: geminiBusy
                                              ? null
                                              : () async {
                                                  final q = geminiAskCtrl.text.trim();
                                                  if (q.isEmpty) {
                                                    showSheetMsg('لطفاً سؤال را بنویسید', error: true);
                                                    return;
                                                  }
                                                  setModal(() => geminiBusy = true);
                                                  final key = await _geminiLoadKey();
                                                  if (key == null) {
                                                    setModal(() => geminiBusy = false);
                                                    showSheetMsg('کلید فعالی نیست', error: true);
                                                    return;
                                                  }
                                                  var r = await _geminiGenerate(
                                                    apiKey: key,
                                                    userText: q,
                                                    suggestion: suggestion,
                                                  );
                                                  if (r['ok'] != true && geminiMeta['autoFailover'] == true) {
                                                    for (final pr in profiles) {
                                                      final id = '${pr['id']}';
                                                      if (id == activeId) continue;
                                                      final k2 = await _geminiLoadKeyById(id);
                                                      if (k2 == null) continue;
                                                      geminiMeta['activeId'] = id;
                                                      await _geminiSaveMeta(geminiMeta);
                                                      r = await _geminiGenerate(
                                                        apiKey: k2,
                                                        userText: q,
                                                        suggestion: suggestion,
                                                      );
                                                      if (r['ok'] == true) break;
                                                    }
                                                    geminiMeta = await _geminiLoadMeta();
                                                  }
                                                  if (!ctx.mounted) return;
                                                  setModal(() {
                                                    geminiBusy = false;
                                                    if (r['ok'] == true) {
                                                      geminiReply = '${r['text']}'.trim();
                                                      // اقدامات پیش‌فرض مفید
                                                      aiActionIds = [
                                                        'apply_best',
                                                        'refresh_sub',
                                                        'open_renew',
                                                        'open_shop',
                                                      ];
                                                    } else {
                                                      showSheetMsg('${r['msg']}', error: true);
                                                    }
                                                  });
                                                },
                                          icon: geminiBusy
                                              ? const SizedBox(
                                                  width: 14,
                                                  height: 14,
                                                  child: CircularProgressIndicator(strokeWidth: 2),
                                                )
                                              : const Icon(Icons.chat_bubble_outline, size: 18),
                                          label: Text(geminiBusy ? 'در حال پاسخ…' : 'پرسش از Gemini'),
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: geminiBusy
                                            ? null
                                            : () async {
                                                setModal(() => geminiBusy = true);
                                                final key = await _geminiLoadKey();
                                                if (key == null) {
                                                  setModal(() => geminiBusy = false);
                                                  return;
                                                }
                                                final r = await _geminiGenerate(
                                                  apiKey: key,
                                                  userText:
                                                      'پیشنهاد موتور داخلی را کامل و به زبان خیلی ساده برای کاربر عادی توضیح بده. اگر اطلاعات ناقص است همان را بگو. اعمال خودکار پیشنهاد نکن.',
                                                  suggestion: suggestion,
                                                );
                                                if (!ctx.mounted) return;
                                                setModal(() {
                                                  geminiBusy = false;
                                                  if (r['ok'] == true) {
                                                    geminiReply = '${r['text']}'.trim();
                                                  } else {
                                                    showSheetMsg('${r['msg']}', error: true);
                                                  }
                                                });
                                              },
                                        child: const Text('توضیح پیشنهاد موتور داخلی',
                                            style: TextStyle(color: Color(0xFFA78BFA), fontSize: 12.5)),
                                      ),
                                    ],
                                    // تشخیص سریع بدون نیاز به Gemini
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: TextButton.icon(
                                        onPressed: geminiBusy
                                            ? null
                                            : () async {
                                                setModal(() => geminiBusy = true);
                                                final d = await _aiDiagnoseFromLog();
                                                if (!ctx.mounted) return;
                                                setModal(() {
                                                  geminiBusy = false;
                                                  geminiReply = '${d['text']}';
                                                  aiActionIds = List<String>.from(
                                                      (d['actions'] as List?)?.map((e) => '$e') ?? const []);
                                                });
                                              },
                                        icon: const Icon(Icons.troubleshoot, size: 18, color: Color(0xFFA78BFA)),
                                        label: const Text('چرا وصل نمی‌شود؟ / تشخیص اتصال',
                                            style: TextStyle(color: Color(0xFFA78BFA), fontSize: 12.5)),
                                      ),
                                    ),
                                    if (geminiReply.isNotEmpty) ...[
                                      const SizedBox(height: 8),
                                      Container(
                                        width: double.infinity,
                                        constraints: const BoxConstraints(minHeight: 80),
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: Colors.black26,
                                          borderRadius: BorderRadius.circular(12),
                                          border: Border.all(color: Colors.white10),
                                        ),
                                        child: SelectableText(
                                          geminiReply,
                                          style: const TextStyle(
                                              color: Colors.white70, fontSize: 13.5, height: 1.45),
                                        ),
                                      ),
                                      if (aiActionIds.isNotEmpty) ...[
                                        const SizedBox(height: 8),
                                        const Text('اقدام سریع:',
                                            style: TextStyle(color: Colors.white54, fontSize: 11.5)),
                                        const SizedBox(height: 4),
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 6,
                                          children: [
                                            for (final a in aiActionIds)
                                              ActionChip(
                                                backgroundColor: const Color(0xFF1A2438),
                                                label: Text(
                                                  {
                                                    'apply_best': 'اعمال بهترین سرور',
                                                    'refresh_sub': 'بروزرسانی اشتراک',
                                                    'smart_mode': 'مود هوشمند',
                                                    'manual_server': 'مود دستی',
                                                    'connect': 'اتصال',
                                                    'ping': 'پینگ سرورها',
                                                    'open_shop': 'فروشگاه',
                                                    'open_renew': 'تمدید',
                                                  }[a] ??
                                                      a,
                                                  style: const TextStyle(color: Color(0xFF22D3EE), fontSize: 12),
                                                ),
                                                onPressed: geminiBusy
                                                    ? null
                                                    : () async {
                                                        Navigator.pop(ctx);
                                                        await _aiRunAction(a, suggestion: suggestion);
                                                      },
                                              ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                );
              },
            ),
          );
        },
      );
    } finally {
      try {
        geminiKeyCtrl.dispose();
      } catch (_) {}
      try {
        geminiAskCtrl.dispose();
      } catch (_) {}
      _jetAiSheetOpen = false;
    }
  }

  void _openSettings() {

    showModalBottomSheet(
      context: context,
      backgroundColor: ui.sheet,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            final currentName = serverList.isNotEmpty &&
                    selectedServerIndex >= 0 &&
                    selectedServerIndex < serverList.length
                ? serverList[selectedServerIndex].name
                : 'هنوز انتخاب نشده';

            Widget switchTile({
              required String title,
              required String subtitle,
              required bool value,
              required ValueChanged<bool> onChanged,
            }) {
              return SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                activeColor: ui.accent,
                title: Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13.5)),
                subtitle: Text(subtitle, style: const TextStyle(color: Colors.white54, fontSize: 11)),
                value: value,
                onChanged: (v) {
                  onChanged(v);
                  setSheet(() {});
                },
              );
            }

            return Directionality(
              textDirection: TextDirection.rtl,
              child: Padding(
                padding: EdgeInsets.only(
                  left: 16,
                  right: 16,
                  top: 12,
                  bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: Colors.white24,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          const SizedBox(width: 40),
                          Expanded(
                            child: Column(
                              children: [
                                const Text(
                                  'تنظیمات',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'JET VPN • $appVersion',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: Colors.white38, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'بستن',
                            onPressed: () => Navigator.pop(ctx),
                            icon: const Icon(Icons.close_rounded, color: Colors.white70, size: 22),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Divider(color: Colors.white12, height: 16),
                      const Text(
                        'ظاهر برنامه',
                        style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold, fontSize: 12.5),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _themeChoiceChip(
                              id: 'classic',
                              title: 'کلاسیک',
                              subtitle: 'ظاهر آشنا',
                              selected: uiThemeId == 'classic',
                              onTap: () async {
                                await _saveUiTheme('classic');
                                setSheet(() {});
                                _debugTapCount++;
                                if (_debugTapCount >= 5) {
                                  _debugTapCount = 0;
                                  _debugLogUnlocked = true;
                                  if (mounted) {
                                    setState(() {});
                                    setSheet(() {});
                                  }
                                  _showToast('لاگ دیباگ فعال شد');
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _themeChoiceChip(
                              id: 'jet',
                              title: 'جت',
                              subtitle: 'نئون و مسکات',
                              selected: uiThemeId == 'jet',
                              onTap: () async {
                                await _saveUiTheme('jet');
                                setSheet(() {});
                              },
                            ),
                          ),
                        ],
                      ),
                      const Divider(color: Colors.white12, height: 24),
                      if (_debugLogUnlocked) ...[
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                          leading: const Icon(Icons.bug_report_outlined, color: Colors.orangeAccent),
                          title: const Text('لاگ اتصال و گزارش فنی پشتیبانی',
                              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13.5)),
                          subtitle: const Text('گزارش اتصال، اشتراک و خطاهای Gemini · با ۵ بار ضربه روی کلاسیک فعال می‌شود',
                              style: TextStyle(color: Colors.white54, fontSize: 11)),
                          onTap: () {
                            Navigator.pop(ctx);
                            _openConnLog();
                          },
                        ),
                        const Divider(color: Colors.white12),
                      ],
                      Theme(
                        data: Theme.of(ctx).copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          initiallyExpanded: false,
                          tilePadding: const EdgeInsets.symmetric(horizontal: 4),
                          childrenPadding: const EdgeInsets.only(bottom: 6),
                          iconColor: Colors.white54,
                          collapsedIconColor: Colors.white38,
                          title: const Text(
                            'اتصال و سرور',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13.5),
                          ),
                          subtitle: const Text(
                            'پایداری، بروزرسانی خودکار، پینگ',
                            style: TextStyle(color: Colors.white38, fontSize: 11),
                          ),
                          children: [
                      const Padding(
                        padding: EdgeInsets.fromLTRB(8, 4, 8, 2),
                        child: Text('هوش مصنوعی',
                            style: TextStyle(color: Colors.white38, fontSize: 11, fontWeight: FontWeight.w700)),
                      ),
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                        leading: const Icon(Icons.auto_awesome, color: Color(0xFF22D3EE)),
                        title: const Text(
                          'کلیدهای Gemini',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13.5),
                        ),
                        subtitle: const Text(
                          'افزودن و حذف کلید · دستیار اختیاری',
                          style: TextStyle(color: Colors.white54, fontSize: 11),
                        ),
                        trailing: const Icon(Icons.chevron_left, color: Colors.white38),
                        onTap: () {
                          Navigator.pop(ctx);
                          Future.microtask(() => _openJetAiSpace());
                        },
                      ),
                      const Divider(color: Colors.white12),
                      switchTile(
                        title: 'ترجیح پایداری',
                        subtitle: 'در اتصال هوشمند: پایدارتر به‌جای فقط کم‌پینگ',
                        value: preferStability,
                        onChanged: (v) async {
                          setState(() => preferStability = v);
                          await _savePrefBool('pref_prefer_stability', v);
                        },
                      ),
                      switchTile(
                        title: 'بروزرسانی سرور هنگام باز شدن',
                        subtitle: 'با هر ورود، لیست سرورها و وضعیت اشتراک تازه شود',
                        value: autoRefreshOnStart,
                        onChanged: (v) async {
                          setState(() => autoRefreshOnStart = v);
                          await _savePrefBool('pref_auto_refresh_on_start', v);
                        },
                      ),
                      switchTile(
                        title: 'پینگ هنگام باز شدن',
                        subtitle: 'با ورود به اپ پینگ گرفته شود (کمی کندتر)',
                        value: autoPingOnStart,
                        onChanged: (v) async {
                          setState(() => autoPingOnStart = v);
                          await _savePrefBool('pref_auto_ping_on_start', v);
                        },
                      ),
                      switchTile(
                        title: 'سرور قبلی را نگه دار',
                        subtitle: 'بعد از بروزرسانی خودکار سرور عوض نشود',
                        value: preferLastServer,
                        onChanged: (v) async {
                          setState(() => preferLastServer = v);
                          await _savePrefBool('pref_prefer_last_server', v);
                        },
                      ),
                          ],
                        ),
                      ),
                      const Divider(color: Colors.white12, height: 12),
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                        leading: const Icon(Icons.checklist_rtl, color: Color(0xFFFFD54F)),
                        title: const Text('اپ‌های «انتخاب من»', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13.5)),
                        subtitle: Text(
                          tunnelMode == 'selected'
                              ? '${selectedVpnPackages.length} اپ برای VPN'
                              : 'برای حالت تونل «انتخاب من»',
                          style: const TextStyle(color: Colors.white54, fontSize: 11),
                        ),
                        trailing: const Icon(Icons.chevron_left, color: Colors.white38),
                        onTap: () {
                          Navigator.pop(ctx);
                          _showSelectedAppsSheet();
                        },
                      ),
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                        leading: const Icon(Icons.people_alt_rounded, color: Color(0xFF00E5FF)),
                        title: const Text('مدیریت اشتراک‌ها', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13.5)),
                        subtitle: Text(
                          profiles.isEmpty ? 'افزودن و تعویض چند اشتراک روی این گوشی' : '${profiles.length} اشتراک ذخیره شده',
                          style: const TextStyle(color: Colors.white54, fontSize: 11),
                        ),
                        trailing: const Icon(Icons.chevron_left, color: Colors.white38),
                        onTap: () {
                          Navigator.pop(ctx);
                          _showProfilesSheet();
                        },
                      ),
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                        leading: const Icon(Icons.shopping_cart_rounded, color: Color(0xFF00E5FF)),
                        title: const Text(
                          'خرید و تمدید',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13.5),
                        ),
                        subtitle: const Text(
                          'خرید بسته جدید یا تمدید سرویس فعلی',
                          style: TextStyle(color: Colors.white54, fontSize: 11),
                        ),
                        trailing: const Icon(Icons.chevron_left, color: Colors.white38),
                        onTap: () {
                          Navigator.pop(ctx);
                          _openShopCenter(
                            preferRenew: _hasActiveSubscription() &&
                                userData?['is_test_service'] != true &&
                                _shouldShowRenewInBot(),
                          );
                        },
                      ),
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                        leading: const Icon(Icons.password_rounded, color: Color(0xFFFFD54F)),
                        title: const Text('تغییر رمز ورود اپ', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13.5)),
                        subtitle: const Text('۵ تا ۸ کاراکتر · در سرویس‌های من ربات هم دیده می‌شود', style: TextStyle(color: Colors.white54, fontSize: 11)),
                        trailing: const Icon(Icons.chevron_left, color: Colors.white38),
                        onTap: () {
                          Navigator.pop(ctx);
                          _changeAppPassword();
                        },
                      ),
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                        leading: const Icon(Icons.system_update_rounded, color: Color(0xFF69F0AE)),
                        title: const Text('بررسی بروزرسانی', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13.5)),
                        subtitle: Text('نسخه $appVersion · بسته $apkChannel', style: const TextStyle(color: Colors.white54, fontSize: 11)),
                        trailing: const Icon(Icons.chevron_left, color: Colors.white38),
                        onTap: () {
                          Navigator.pop(ctx);
                          _checkAppUpdate(silent: false);
                        },
                      ),
                      const Divider(color: Colors.white12, height: 20),
                      if (!connectionModeSmart)
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                        leading: const Icon(Icons.dns_rounded, color: Color(0xFF00E5FF)),
                        title: const Text('سرور منتخب', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13.5)),
                        subtitle: Text(currentName, style: const TextStyle(color: Colors.white54, fontSize: 11), maxLines: 2, overflow: TextOverflow.ellipsis),
                        trailing: const Icon(Icons.chevron_left, color: Colors.white38),
                        onTap: () {
                          Navigator.pop(ctx);
                          if (serverList.isNotEmpty) {
                            _openServerPicker();
                          } else {
                            _showToast('هنوز سروری بارگذاری نشده');
                          }
                        },
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _openSupportTicketsSheet();
                        },
                        icon: const Icon(Icons.support_agent_rounded, color: Color(0xFF00FFA3)),
                        label: const Text('پشتیبانی / تیکت', style: TextStyle(color: Color(0xFF00FFA3))),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFF00FFA3), width: 1),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                      const SizedBox(height: 14),
                      OutlinedButton.icon(
                        onPressed: () async {
                          Navigator.pop(ctx);
                          final ok = await showDialog<bool>(
                            context: context,
                            builder: (dCtx) => Directionality(
                              textDirection: TextDirection.rtl,
                              child: AlertDialog(
                                backgroundColor: ui.sheet,
                                title: const Text('خروج از حساب؟', style: TextStyle(color: Colors.white)),
                                content: const Text(
                                  'از حساب یا کانفیگ فعلی خارج می‌شوید و به صفحه ورود برمی‌گردید. اشتراک‌های ذخیره‌شده روی گوشی پاک نمی‌شوند.',
                                  style: TextStyle(color: Colors.white70, height: 1.4),
                                ),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(dCtx, false), child: const Text('انصراف')),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
                                    onPressed: () => Navigator.pop(dCtx, true),
                                    child: const Text('خروج'),
                                  ),
                                ],
                              ),
                            ),
                          );
                          if (ok == true) await _returnToLoginScreen();
                        },
                        icon: const Icon(Icons.logout_rounded, color: Colors.redAccent),
                        label: const Text('خروج از حساب / بازگشت به ورود', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w700)),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.redAccent, width: 1),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'تغییرات بلافاصله ذخیره می‌شوند.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white.withOpacity(0.35), fontSize: 10.5),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildLoginView() {
    final t = ui;
    if (_authGate == 'choose') {
      return SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 28.0, vertical: 24.0),
        child: Column(
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(color: t.accent.withOpacity(0.35), blurRadius: 28, spreadRadius: 3),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: Image.network(
                  appLogoUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: t.card,
                    child: Icon(Icons.rocket_launch_rounded, size: 50, color: t.accent),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('JET VPN', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: t.text)),
            const SizedBox(height: 6),
            Text('اتصال سریع و پایدار', style: TextStyle(color: t.muted, fontSize: 12.5)),
            const SizedBox(height: 28),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: t.accent,
                foregroundColor: Colors.black,
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              onPressed: () => setState(() => _authGate = 'login'),
              child: const Text('نام کاربری و رمز دارم — ورود', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: t.accent,
                minimumSize: const Size(double.infinity, 50),
                side: BorderSide(color: t.accent.withOpacity(0.6)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              onPressed: () => setState(() => _authGate = 'register'),
              child: const Text('حساب ندارم — ثبت‌نام', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFA78BFA),
                minimumSize: const Size(double.infinity, 50),
                side: const BorderSide(color: Color(0xFFA78BFA), width: 1.2),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              onPressed: () => _enterGuestLocalSession(),
              icon: const Icon(Icons.hub_outlined, size: 20),
              label: const Text('ورود با کانفیگ شخصی', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 8),
            Text(
              'بدون ساخت حساب هم می‌توانید لینک یا کانفیگ خودتان را اضافه کنید و وصل شوید.\nخرید و تمدید اشتراک فقط با حساب jetvpn انجام می‌شود.',
              textAlign: TextAlign.center,
              style: TextStyle(color: t.muted, fontSize: 11.5, height: 1.4),
            ),
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: _openSupportTicketsSheet,
              icon: Icon(Icons.support_agent_rounded, color: t.accent, size: 20),
              label: Text('پشتیبانی / تیکت', style: TextStyle(color: t.accent, fontWeight: FontWeight.w600)),
            ),
            if (profiles.isNotEmpty) ...[
              const SizedBox(height: 18),
              const Align(
                alignment: Alignment.centerRight,
                child: Text('اشتراک‌های ذخیره‌شده', style: TextStyle(color: Colors.white54, fontSize: 12)),
              ),
              const SizedBox(height: 8),
              ...profiles.map((pr) {
                final u = pr['username'] ?? '';
                final label = pr['label'] ?? u;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: const Color(0xFF131B2E),
                    borderRadius: BorderRadius.circular(14),
                    child: ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(color: Colors.white.withOpacity(0.06)),
                      ),
                      title: Text(label, style: const TextStyle(color: Colors.white, fontSize: 13.5)),
                      subtitle: Text(u, style: const TextStyle(color: Colors.white38, fontSize: 11)),
                      trailing: const Icon(Icons.login_rounded, color: Colors.cyanAccent, size: 20),
                      onTap: () {
                        final pw = pr['password']?.toString() ?? '';
                        if (u.isNotEmpty && pw.isNotEmpty) {
                          _userController.text = u;
                          _passController.text = pw;
                          _fetchUserData(u, pw);
                        }
                      },
                    ),
                  ),
                );
              }),
            ],
          ],
        ),
      );
    }

    final isReg = _authGate == 'register';
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 28.0, vertical: 20.0),
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => setState(() => _authGate = 'choose'),
              icon: Icon(Icons.arrow_forward_ios_rounded, size: 14, color: t.muted),
              label: Text('بازگشت', style: TextStyle(color: t.muted)),
            ),
          ),
          Text(
            isReg ? 'ثبت‌نام' : 'ورود',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: t.text),
          ),
          const SizedBox(height: 6),
          Text(
            isReg ? 'نام کاربری و رمز دلخواه بسازید' : 'نام کاربری و رمز خود را وارد کنید',
            style: TextStyle(color: t.muted, fontSize: 12.5),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _userController,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold, color: t.text),
            decoration: InputDecoration(
              hintText: 'نام کاربری (مثال: jet_user10)',
              hintStyle: TextStyle(color: t.muted.withOpacity(0.6), fontSize: 12.5),
              prefixIcon: Icon(Icons.fingerprint_rounded, color: t.accent),
              filled: true,
              fillColor: t.card,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: t.cardBorder)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: t.cardBorder)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: t.accent, width: 1.8)),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _passController,
            obscureText: _obscurePassword,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold, color: t.text),
            decoration: InputDecoration(
              hintText: isReg ? 'رمز (۵ تا ۸ کاراکتر انگلیسی)' : 'رمز عبور',
              hintStyle: TextStyle(color: t.muted.withOpacity(0.6), fontSize: 12.5),
              prefixIcon: Icon(Icons.lock_outline_rounded, color: t.accent),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                  color: t.muted,
                  size: 20,
                ),
                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
              ),
              filled: true,
              fillColor: t.card,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: t.cardBorder)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: t.cardBorder)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: t.accent, width: 1.8)),
            ),
          ),
          if (isReg) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: t.text),
              decoration: InputDecoration(
                hintText: 'ایمیل یا تلفن (اختیاری)',
                hintStyle: TextStyle(color: t.muted.withOpacity(0.6), fontSize: 12.5),
                prefixIcon: Icon(Icons.email_outlined, color: t.accent),
                filled: true,
                fillColor: t.card,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: t.cardBorder)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: t.cardBorder)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: t.accent, width: 1.8)),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'ایمیل یا شماره تماس اختیاری است و برای پیگیری پشتیبانی کمک می‌کند. اگر خالی بگذارید، بازیابی فقط از طریق تیکت پشتیبانی است.',
              textAlign: TextAlign.center,
              style: TextStyle(color: t.muted, fontSize: 11, height: 1.4),
            ),
          ],
          const SizedBox(height: 18),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: t.accent,
              foregroundColor: Colors.black,
              minimumSize: const Size(double.infinity, 48),
              elevation: 8,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            onPressed: () {
              final user = _userController.text.trim();
              final pass = _passController.text.trim();
              if (user.isEmpty || pass.isEmpty) {
                _showToast('نام کاربری و رمز را وارد کنید');
                return;
              }
              if (isReg) {
                if (user.length < 4 || user.length > 32) {
                  _showToast('نام کاربری ۴ تا ۳۲ کاراکتر');
                  return;
                }
                if (pass.length < 5 || pass.length > 8) {
                  _showToast('رمز باید ۵ تا ۸ کاراکتر باشد');
                  return;
                }
                final email = _emailController.text.trim();
                _registerAppAccount(user, pass, email: email.isEmpty ? null : email);
              } else {
                _fetchUserData(user, pass);
              }
            },
            child: Text(
              isReg ? 'ثبت‌نام و ادامه' : 'ورود و دریافت کانفیگ‌ها',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: _openSupportTicketsSheet,
            icon: Icon(Icons.support_agent_rounded, color: t.accent, size: 18),
            label: Text('رمز را فراموش کردم / پشتیبانی', style: TextStyle(color: t.accent, fontSize: 12.5)),
          ),
          if (!isReg)
            Text(
              'اگر از ربات خرید کرده‌اید همان نام و رمز را وارد کنید.',
              textAlign: TextAlign.center,
              style: TextStyle(color: t.muted, fontSize: 11, height: 1.35),
            ),
        ],
      ),
    );
  }


  Widget _buildDashboardView() {
    final t = ui;
    final isConnected = _isVpnConnected;
    final currentServerName = serverList.isNotEmpty
        ? serverList[selectedServerIndex.clamp(0, serverList.length - 1)].name
        : 'سرور در دسترس';
    if (!connectionModeChosen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _ensureConnectionModePicker();
      });
    }

    final jet = isJetTheme;
    // برای صفحه‌های کوتاه: scaleDown تا اسکرول کمتر شود
    return LayoutBuilder(
      builder: (context, constraints) {
        final hPad = _idealHPad(context);
        return SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 0),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight, maxWidth: _idealContentMaxWidth(context)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GestureDetector(
                onTap: _showProfilesSheet,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: t.card,
                    borderRadius: BorderRadius.circular(jet ? 16 : 12),
                    border: Border.all(color: t.accent.withOpacity(jet ? 0.4 : 0.35)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.swap_horiz_rounded, size: 14, color: t.accent),
                      const SizedBox(width: 4),
                      Text(
                        'کاربر: ${userData!['username']}',
                        style: TextStyle(
                          color: t.accent,
                          fontWeight: FontWeight.bold,
                          fontSize: 11.5,
                        ),
                      ),
                      if (profiles.length > 1) ...[
                        const SizedBox(width: 4),
                        Text(
                          '(${profiles.length})',
                          style: const TextStyle(color: Colors.white38, fontSize: 10),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: t.card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withOpacity(0.05)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.bolt_rounded, size: 15, color: activePing > 0 ? t.success : Colors.grey),
                    const SizedBox(width: 4),
                    Text(
                      activePing > 0 ? '$activePing ms' : (isConnected ? 'پینگ...' : 'آفلاین'),
                      style: TextStyle(color: activePing > 0 ? t.success : Colors.grey, fontWeight: FontWeight.bold, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: t.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: (_activeConfigSource == 'local_config' ? const Color(0xFFA78BFA) : t.accent).withOpacity(0.3),
              ),
            ),
            child: _buildSourceSwitchRow(t),
          ),
          SizedBox(height: jet ? 3 : 5),
          _buildSubscriptionOverviewCard(),
          SizedBox(height: jet ? 2 : 4),
          _buildConnectionModeSwitch(),
          SizedBox(height: jet ? 2 : 4),
          // Phase 4: کارت سرور مدرن (نام + پینگ + رفرش) — منطق قبلی حفظ شده
          if (!connectionModeSmart)
            Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
              decoration: BoxDecoration(
                color: t.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: t.accent.withOpacity(0.22)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: t.accent.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.public_rounded, color: Color(0xFF00E5FF), size: 18),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: InkWell(
                      onTap: _openServerPicker,
                      borderRadius: BorderRadius.circular(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('سرور انتخاب‌شده', style: TextStyle(fontSize: 9.5, color: Colors.grey)),
                          const SizedBox(height: 2),
                          Text(
                            currentServerName.isEmpty ? 'انتخاب سرور' : currentServerName,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: Colors.white),
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Icon(
                                Icons.speed_rounded,
                                size: 12,
                                color: activePing > 0 ? t.success : Colors.white38,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                activePing > 0 ? '$activePing ms' : 'پینگ ثبت نشده',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: activePing > 0 ? t.success : Colors.white38,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Text('· لمس برای تغییر', style: TextStyle(fontSize: 9.5, color: Colors.white30)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: _activeConfigSource == 'local_config'
                        ? 'بروزرسانی کانفیگ شخصی فعال'
                        : 'بروزرسانی اشتراک jetvpn',
                    onPressed: (isLoading || isRefreshingServers) ? null : _onHomeRefreshTap,
                    icon: (isLoading || isRefreshingServers)
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: t.success),
                          )
                        : Icon(Icons.sync_rounded, color: t.success, size: 20),
                  ),
                ],
              ),
            )
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: t.card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: t.accent.withOpacity(0.16)),
              ),
              child: Row(
                children: [
                  Icon(Icons.auto_awesome_rounded, color: Color(0xFF00E5FF), size: 15),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isConnecting || isPingingAll || isRefreshingServers
                          ? _smartStatusLine
                          : (isConnected ? 'مود هوشمند · سرور خودکار' : 'مود هوشمند · فقط اتصال را بزن'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          SizedBox(height: jet ? 8 : 7),
          _buildConnectWithTraffic(),
          const SizedBox(height: 6),
          // وضعیت + IP فشرده زیر دکمه (کارت جدا حذف شد تا خرید بالاتر دیده شود)
          Text(
            isConnecting
                ? 'در حال اتصال…'
                : (isConnected
                    ? 'تونل: $tunnelModeLabel · IP: $currentIpAddress'
                    : 'جهت اتصال لمس کنید · IP: $currentIpAddress'),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isConnecting
                  ? t.accent
                  : (isConnected ? t.success : Colors.grey),
              fontWeight: FontWeight.bold,
              fontSize: 11,
            ),
          ),
          if (connectionModeSmart && _smartStatusLine.isNotEmpty && (isConnecting || isPingingAll || isRefreshingServers || _isRecovering || _deviceNetworkDown || (_userWantsConnected && !_isVpnConnected))) ...[
            const SizedBox(height: 4),
            Text(
              _smartStatusLine,
              textAlign: TextAlign.center,
              style: TextStyle(color: t.accent, fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ],
          // انتخاب حالت تونل زیر کنترل اصلی اتصال قرار می‌گیرد تا دکمه اتصال در اولویت بصری باشد.
          _buildTunnelModeSwitch(),
          SizedBox(height: jet ? 2 : 4),
          if (userData != null && _showDashboardShopCards() && !_hasActiveSubscription()) ...[
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFA726).withOpacity(0.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFFFA726).withOpacity(0.35)),
              ),
              child: Column(
                children: [
                  const Text(
                    'هنوز اشتراک فعالی ندارید',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12.5),
                  ),
                  const SizedBox(height: 4),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00E5FF),
                      foregroundColor: Colors.black,
                      minimumSize: const Size(double.infinity, 42),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: _openPurchasePlans,
                    child: const Text('خرید اشتراک', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  if (userData?['can_claim_test'] == true) ...[
                    const SizedBox(height: 4),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFFFC107),
                        side: const BorderSide(color: Color(0xFFFFC107)),
                        minimumSize: const Size(double.infinity, 40),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: isLoading ? null : _claimFreeTest,
                      child: const Text('🎁 تست رایگان ۱۰۰ مگ', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                    ),
                  ],
                  if (_pendingPayToken != null) ...[
                    const SizedBox(height: 4),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF00FFA3),
                        side: const BorderSide(color: Color(0xFF00FFA3)),
                        minimumSize: const Size(double.infinity, 40),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _paymentWatchRunning ? null : () => _watchPaymentStatus(auto: false),
                      child: Text(
                        _paymentWatchRunning ? 'در حال بررسی…' : 'بررسی وضعیت پرداخت',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'اگر واریز کردید و برگشتید، چند لحظه صبر کنید یا این دکمه را بزنید',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white54, fontSize: 10.5, height: 1.3),
                    ),
                  ],
                ],
              ),
            ),
          ],

          // پنل برجسته خرید / تمدید — فقط وقتی نیاز است
          if (userData != null && _showDashboardShopCards() && _hasActiveSubscription()) ...[
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [
                    t.accent.withOpacity(0.10),
                    t.card,
                    t.success.withOpacity(0.06),
                  ],
                ),
                border: Border.all(color: t.accent.withOpacity(0.28)),
                boxShadow: [
                  BoxShadow(
                    color: t.accent.withOpacity(0.08),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(Icons.workspace_premium_rounded, size: 16, color: t.accent),
                      const SizedBox(width: 6),
                      Text(
                        'مدیریت اشتراک',
                        style: TextStyle(
                          color: t.text,
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: t.success.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _shouldShowRenewInBot() ? 'زمان تمدید' : 'فعال',
                          style: TextStyle(
                            color: t.success,
                            fontSize: 9.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (userData?['is_test_service'] != true && _shouldShowRenewInBot()) ...[
                    _buildDashboardActionTile(
                      title: 'تمدید داخل برنامه',
                      subtitle: 'ادامه همین سرویس · سریع',
                      icon: Icons.autorenew_rounded,
                      color: const Color(0xFF00C853),
                      onTap: isLoading ? null : _openRenewPlans,
                    ),
                    const SizedBox(height: 4),
                    _buildDashboardActionTile(
                      title: 'خرید اشتراک جدید',
                      subtitle: 'بسته یا نوع دیگر',
                      icon: Icons.shopping_bag_rounded,
                      color: const Color(0xFF00B8D4),
                      onTap: isLoading ? null : _openPurchasePlans,
                    ),
                    const SizedBox(height: 6),
                    TextButton.icon(
                      onPressed: () => _openTelegram(telegramBotUrl),
                      icon: Icon(Icons.telegram, size: 16, color: t.muted),
                      label: Text(
                        'یا تمدید از ربات تلگرام',
                        style: TextStyle(color: t.muted, fontSize: 11.5),
                      ),
                    ),
                  ] else ...[
                    _buildDashboardActionTile(
                      title: userData?['is_test_service'] == true ? 'خرید اشتراک' : 'خرید اشتراک جدید',
                      subtitle: 'انتخاب بسته و فعال‌سازی فوری',
                      icon: Icons.shopping_bag_rounded,
                      color: const Color(0xFF00B8D4),
                      onTap: isLoading ? null : _openPurchasePlans,
                    ),
                  ],
                ],
              ),
            ),
          ],

          const SizedBox(height: 6),
          Text(
            'JET VPN • $appVersion',
            style: const TextStyle(fontSize: 10.5, color: Colors.white24),
          ),
          const SizedBox(height: 4),
              ],
            ),
          ),
        );
      },
    );
  }


  BoxDecoration _dashCardDeco({Color? borderColor, double radius = 18}) {
    final t = ui;
    if (!isJetTheme) {
      return BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      );
    }
    final bc = borderColor ?? t.accent;
    // گلس‌مورفیسم تیره: نیمه‌شفاف + لبه نئون آبی/بنفش + هاله
    return BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withOpacity(0.10),
          const Color(0xFF121A32).withOpacity(0.72),
          const Color(0xFF0B1020).withOpacity(0.88),
        ],
        stops: const [0.0, 0.45, 1.0],
      ),
      border: Border.all(color: bc.withOpacity(0.55), width: 1.2),
      boxShadow: [
        BoxShadow(
          color: bc.withOpacity(0.22),
          blurRadius: 18,
          spreadRadius: 0.5,
          offset: const Offset(0, 6),
        ),
        BoxShadow(
          color: const Color(0xFF8B5CF6).withOpacity(0.10),
          blurRadius: 24,
          offset: const Offset(0, 10),
        ),
      ],
    );
  }

  Widget _buildCompactBadge(String label, String value, IconData icon, Color color) {
    // Phase 1–2 UI: آیکون داخل کپسول رنگی کوچک — بدون تغییر منطق
    return Column(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: color.withOpacity(0.14),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withOpacity(0.28)),
          ),
          child: Icon(icon, color: color, size: 16),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 9.5)),
        const SizedBox(height: 1),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: Colors.white),
        ),
      ],
    );
  }
}
