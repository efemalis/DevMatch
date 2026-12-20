import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/api_service.dart';
import 'home_discovery_screen.dart';

const String kGlassFont = 'Outfit';

const Color _bg = Color(0xFF07080B);
const Color _text = Color(0xFFF1F3F8);
const Color _textMuted = Color(0xFF9AA2B1);
const Color _danger = Color(0xFFFF7A7A);

// Krom-Zümrüt / Camgöbeği vurgu (referans görsel)
const Color _emerald = Color(0xFF34D399);
const Color _cyan = Color(0xFF38BDF8);

TextStyle _t(
  double size, {
  FontWeight w = FontWeight.w400,
  Color c = _text,
  double? ls,
  double? h,
}) =>
    TextStyle(
      fontFamily: kGlassFont,
      fontSize: size,
      fontWeight: w,
      color: c,
      letterSpacing: ls,
      height: h,
    );

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  bool _isCompany = true;
  bool _isRegisterMode = false;
  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _errorMessage;

  final _fullNameController = TextEditingController();
  final _githubController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  late final AnimationController _shimmer = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  static const _personalDomains = [
    'gmail.com',
    'hotmail.com',
    'outlook.com',
    'yahoo.com',
    'icloud.com',
  ];

  @override
  void dispose() {
    _shake.dispose();
    _shimmer.dispose();
    _fullNameController.dispose();
    _githubController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _setLoading(bool value) {
    setState(() => _isLoading = value);
    if (value) {
      _shimmer.repeat();
    } else {
      _shimmer.stop();
      _shimmer.reset();
    }
  }

  void _triggerError(String message) {
    HapticFeedback.heavyImpact();
    setState(() => _errorMessage = message);
    _shake.forward(from: 0);
  }

  // ───────────────────────── Kimlik doğrulama ─────────────────────────

  Future<void> _handleAuth({bool isDemo = false}) async {
    setState(() => _errorMessage = null);

    if (isDemo) {
      _setLoading(true);
      await Future.delayed(const Duration(milliseconds: 550));
      if (!mounted) return;
      ApiService.enterDemoMode(isCompany: _isCompany);
      _setLoading(false);
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => HomeDiscoveryScreen(isCompany: _isCompany),
        ),
      );
      return;
    }

    HapticFeedback.selectionClick();

    final email = _emailController.text.trim().toLowerCase();
    final password = _passwordController.text;
    final fullName = _fullNameController.text.trim();
    final github = _githubController.text.trim();

    if (_isRegisterMode && fullName.length < 2) {
      _triggerError(_isCompany
          ? 'Lütfen şirket veya ad soyad girin.'
          : 'Lütfen ad soyad girin.');
      return;
    }

    if (!email.contains('@') || !email.contains('.')) {
      _triggerError('Lütfen geçerli bir e-posta adresi girin.');
      return;
    }

    final domain = email.split('@').last;
    if (_isCompany && _personalDomains.contains(domain)) {
      _triggerError(
          'Şirket girişi için kurumsal e-posta (@sirket.com) kullanmalısınız.');
      return;
    }

    if (password.length < 6) {
      _triggerError('Şifreniz en az 6 karakter olmalıdır.');
      return;
    }

    _setLoading(true);

    final (success, message) = _isRegisterMode
        ? await ApiService.register(
            fullName: fullName,
            email: email,
            password: password,
            isCompany: _isCompany,
            gitHubUsername: !_isCompany && github.isNotEmpty ? github : null,
          )
        : await ApiService.login(
            email: email,
            password: password,
          );

    if (!mounted) return;
    _setLoading(false);

    if (!success) {
      _triggerError(message);
      return;
    }

    final userRole = ApiService.currentUser?['role']?.toString();
    final resolvedIsCompany =
        userRole != null ? userRole == 'Company' : _isCompany;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => HomeDiscoveryScreen(isCompany: resolvedIsCompany),
      ),
    );
  }

  // ───────────────────────── Arayüz ─────────────────────────

  String get _subtitle => _isRegisterMode
      ? (_isCompany ? 'Şirket hesabını oluştur.' : 'Geliştirici hesabını oluştur.')
      : (_isCompany
          ? 'Şirket paneline devam et.'
          : 'Geliştirici paneline devam et.');

  Future<void> _editServerUrl() async {
    final controller = TextEditingController(text: ApiService.baseUrl);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF15171C),
        title: Text('Sunucu adresi', style: _t(17, w: FontWeight.w500)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'DevMatch API adresini gir. Örnek: 192.168.1.20:5000',
              style: _t(13, c: _textMuted),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              autofocus: true,
              keyboardType: TextInputType.url,
              style: _t(14),
              decoration: const InputDecoration(
                hintText: 'http://192.168.1.20:5000/api',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text),
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result == null || !mounted) return;
    await ApiService.setBaseUrl(result);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _brandRow(),
                  const SizedBox(height: 24),
                  _GlassPanel(
                    loading: _isLoading,
                    shimmer: _shimmer,
                    padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                    child: _cardContent(),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Yalnızca public GitHub repoları ve açık rıza ile çalışır.',
                    textAlign: TextAlign.center,
                    style: _t(12.5, c: _textMuted),
                  ),
                  const SizedBox(height: 10),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _isLoading ? null : _editServerUrl,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.dns_outlined,
                              size: 14, color: _textMuted),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'Sunucu: ${ApiService.baseUrl}',
                              overflow: TextOverflow.ellipsis,
                              style: _t(12, c: _textMuted).copyWith(
                                decoration: TextDecoration.underline,
                                decorationColor: _textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _brandRow() {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0x14FFFFFF),
            border: Border.all(color: const Color(0x28FFFFFF)),
          ),
          child: Text('DM', style: _t(13, w: FontWeight.w600)),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('DevMatch', style: _t(17, w: FontWeight.w500)),
            Text('Kanıt odaklı teknik işe alım', style: _t(12, c: _textMuted)),
          ],
        ),
      ],
    );
  }

  Widget _cardContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (r) => const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF6F8FC), Color(0xFF94A3B8)],
          ).createShader(r),
          child: Text(
            'CV iddia eder.\nKaynak kod kanıtlar.',
            style: _t(26, w: FontWeight.w400, ls: -0.6, h: 1.15),
          ),
        ),
        const SizedBox(height: 8),
        Text(_subtitle, style: _t(14, c: _textMuted)),
        const SizedBox(height: 20),
        _GlassSegment(
          leftLabel: 'Şirket / İK',
          rightLabel: 'Geliştirici',
          leftSelected: _isCompany,
          onChanged: (left) {
            HapticFeedback.selectionClick();
            setState(() {
              _isCompany = left;
              _errorMessage = null;
            });
          },
        ),
        const SizedBox(height: 16),
        AnimatedBuilder(
          animation: _shake,
          builder: (context, child) {
            final v = _shake.value;
            final dx = math.sin(v * math.pi * 4) * 9 * (1 - v);
            return Transform.translate(offset: Offset(dx, 0), child: child);
          },
          child: Column(
            children: [
              AnimatedSize(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: Column(
                  children: [
                    if (_isRegisterMode) ...[
                      _GlassField(
                        controller: _fullNameController,
                        label: _isCompany ? 'Şirket / yetkili adı' : 'Ad soyad',
                        hint: _isCompany
                            ? 'Örn: Acme Teknoloji'
                            : 'Örn: Ali Efe Malış',
                        cursorColor: _emerald,
                      ),
                      const SizedBox(height: 12),
                      if (!_isCompany) ...[
                        _GlassField(
                          controller: _githubController,
                          label: 'GitHub kullanıcı adı (opsiyonel)',
                          hint: 'Örn: efemalis',
                          cursorColor: _emerald,
                        ),
                        const SizedBox(height: 12),
                      ],
                    ],
                  ],
                ),
              ),
              _GlassField(
                controller: _emailController,
                label: _isCompany ? 'Kurumsal e-posta' : 'E-posta',
                hint: _isCompany ? 'ad.soyad@sirket.com' : 'ad.soyad@gmail.com',
                keyboardType: TextInputType.emailAddress,
                cursorColor: _emerald,
              ),
              const SizedBox(height: 12),
              _GlassField(
                controller: _passwordController,
                label: 'Şifre',
                hint: '••••••••',
                obscure: _obscurePassword,
                action: TextInputAction.done,
                cursorColor: _emerald,
                onSubmitted: (_) => _handleAuth(),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Icon(
                          _obscurePassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          size: 18,
                          color: _textMuted,
                        ),
                      ),
                    ),
                    const SizedBox(width: 2),
                    _ArrowButton(
                      loading: _isLoading,
                      semanticLabel:
                          _isRegisterMode ? 'Hesap oluştur' : 'Giriş yap',
                      onPressed: () => _handleAuth(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (_errorMessage != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0x1FFF7A7A),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0x59FF7A7A)),
            ),
            child: Row(
              children: [
                const Icon(Icons.error_outline_rounded,
                    size: 16, color: _danger),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _errorMessage!,
                    style: _t(12.5, c: const Color(0xFFFFB4B4)),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 6),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _isLoading
              ? null
              : () => setState(() {
                    _isRegisterMode = !_isRegisterMode;
                    _errorMessage = null;
                  }),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Center(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: _isRegisterMode
                          ? 'Zaten hesabın var mı? '
                          : 'Hesabın yok mu? ',
                      style: _t(13.5, c: _textMuted),
                    ),
                    TextSpan(
                      text: _isRegisterMode ? 'Giriş yap' : 'Kayıt ol',
                      style: _t(13.5, c: _emerald).copyWith(
                        decoration: TextDecoration.underline,
                        decorationColor: _emerald,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Expanded(
              child: SizedBox(
                height: 1,
                child: ColoredBox(color: Color(0x1FFFFFFF)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Text('veya', style: _t(12.5, c: _textMuted)),
            ),
            const Expanded(
              child: SizedBox(
                height: 1,
                child: ColoredBox(color: Color(0x1FFFFFFF)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _GlassButton(
          label: 'Demo modu ile dene (örnek veri)',
          onTap: _isLoading ? null : () => _handleAuth(isDemo: true),
        ),
      ],
    );
  }
}

// ───────────────────────── Krom-Zümrüt Cam Kart ─────────────────────────

class _GlassPanel extends StatelessWidget {
  const _GlassPanel({
    required this.child,
    required this.loading,
    required this.shimmer,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final bool loading;
  final Animation<double> shimmer;
  final EdgeInsets padding;

  static const double _radius = 34;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      // Sol üst köşeden kartın dışına hafifçe taşan zümrüt hale + alt gölge
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_radius),
        boxShadow: [
          BoxShadow(
            color: _emerald.withValues(alpha: 0.07),
            blurRadius: 34,
            spreadRadius: -10,
            offset: const Offset(-4, -6),
          ),
          const BoxShadow(
            color: Color(0x66000000),
            blurRadius: 40,
            offset: Offset(0, 18),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(_radius),
        child: CustomPaint(
          foregroundPainter: _RimPainter(_radius, _emerald, _cyan),
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF14171F),
                  Color(0xFF0C0E13),
                  Color(0xFF08090C),
                ],
                stops: [0.0, 0.48, 1.0],
              ),
            ),
            child: Stack(
              children: [
                // Üstte cam parlaması (yukarıdan aşağı sönen)
                const Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0x16FFFFFF),
                            Color(0x00FFFFFF),
                          ],
                          stops: [0.0, 0.38],
                        ),
                      ),
                    ),
                  ),
                ),
                // Sol üst köşe: köşeye yapışık zümrüt -> camgöbeği ışıma
                const Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _CornerGlowPainter(_radius, _emerald, _cyan),
                    ),
                  ),
                ),
                // Sağ üstten diyagonal inen ince ışık hüzmesi
                const Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(painter: _LoginBeamPainter()),
                  ),
                ),
                Padding(padding: padding, child: child),
                if (loading)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: AnimatedBuilder(
                        animation: shimmer,
                        builder: (context, _) {
                          final sweep = -1.6 + shimmer.value * 3.2;
                          return DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment(sweep - 0.6, -1.0),
                                end: Alignment(sweep + 0.6, 1.0),
                                colors: const [
                                  Color(0x00FFFFFF),
                                  Color(0x24FFFFFF),
                                  Color(0x00FFFFFF),
                                ],
                                stops: const [0.0, 0.5, 1.0],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ───────────────────── Sol üst köşe ışıması: ortak geometri ─────────────────────
//
// Referanstaki ışık kartın içine yayılan geniş bir sis değil: kenar çizgisine
// yapışık, üst kenar boyunca kartın ~%60'ına uzanan ve sol kenardan kısa bir
// mesafe inen ince bir şerit. Renk sırası köşede yeşil, sonra camgöbeği, mavi
// ve sönen gümüş; yeşil sadece köşeyi tutuyor, ağırlık mavi-camgöbeğinde.

const double _glowInset = 0.8;
const double _glowTopReach = 0.62; // üst kenarda ışımanın uzandığı genişlik oranı
const double _glowLeftReach = 0.22; // sol kenarda ışımanın indiği yükseklik oranı
const List<double> _cornerStops = [0.0, 0.09, 0.26, 0.46, 0.70, 1.0];

Color _tipColor(Color primary, double k) =>
    Color.lerp(primary, Colors.white, 0.35)!.withValues(alpha: k);

List<Color> _cornerColors(Color primary, Color secondary, double k) {
  const frost = Color(0xFFBFE3FF);
  return [
    _tipColor(primary, k),
    primary.withValues(alpha: k),
    Color.lerp(primary, secondary, 0.55)!.withValues(alpha: 0.95 * k),
    secondary.withValues(alpha: 0.85 * k),
    frost.withValues(alpha: 0.30 * k),
    frost.withValues(alpha: 0.0),
  ];
}

/// Yuvarlak köşe yayı + üst kenar.
Path _topGlowPath(Size s, double r) => Path()
  ..moveTo(_glowInset, r)
  ..arcToPoint(
    Offset(r, _glowInset),
    radius: Radius.circular(r - _glowInset),
  )
  ..lineTo(s.width * _glowTopReach, _glowInset);

/// Sol kenarda köşeden aşağı kısa bir parça.
Path _leftGlowPath(Size s, double r) => Path()
  ..moveTo(_glowInset, r)
  ..lineTo(_glowInset, r + s.height * _glowLeftReach);

ui.Shader _topShader(Size s, Color primary, Color secondary, double k) =>
    ui.Gradient.linear(
      Offset.zero,
      Offset(s.width * _glowTopReach, 0),
      _cornerColors(primary, secondary, k),
      _cornerStops,
    );

ui.Shader _leftShader(Size s, double r, Color primary, double k) =>
    ui.Gradient.linear(
      Offset(0, r),
      Offset(0, r + s.height * _glowLeftReach),
      [
        _tipColor(primary, k),
        primary.withValues(alpha: 0.5 * k),
        primary.withValues(alpha: 0.0),
      ],
      const [0.0, 0.4, 1.0],
    );

/// Kartın kenar çizgisi: genel ince rim + sağ üst yumuşak parıltı +
/// sol üstte köşeye yapışık ince zümrüt/camgöbeği/mavi rim.
class _RimPainter extends CustomPainter {
  _RimPainter(this.radius, this.primary, this.secondary);

  final double radius;
  final Color primary;
  final Color secondary;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect =
        RRect.fromRectAndRadius(rect, Radius.circular(radius)).deflate(0.6);

    // Genel ince rim (üstten alta sönen)
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0x66FFFFFF),
            Color(0x1FFFFFFF),
            Color(0x0FFFFFFF),
          ],
          stops: [0.0, 0.45, 1.0],
        ).createShader(rect),
    );

    // Sağ üst köşe: yumuşak beyaz parıltı
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..shader = const RadialGradient(
          center: Alignment(0.96, -0.97),
          radius: 0.42,
          colors: [
            Color(0x99FFFFFF),
            Color(0x30FFFFFF),
            Color(0x00FFFFFF),
          ],
          stops: [0.0, 0.4, 1.0],
        ).createShader(rect),
    );

    // Sol üst köşe: ince renkli rim (üst kenar + sol kenar)
    canvas.drawPath(
      _topGlowPath(size, radius),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..shader = _topShader(size, primary, secondary, 1.0),
    );
    canvas.drawPath(
      _leftGlowPath(size, radius),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..shader = _leftShader(size, radius, primary, 1.0),
    );
  }

  @override
  bool shouldRepaint(_RimPainter old) =>
      old.radius != radius ||
      old.primary != primary ||
      old.secondary != secondary;
}

/// Sol üst köşenin kenara yapışık iç ışığı: aynı şerit, bulanık ve geniş
/// çizgilerle çiziliyor. İçeri en fazla ~30px sızıyor, kartın ortasına yayılmıyor.
class _CornerGlowPainter extends CustomPainter {
  const _CornerGlowPainter(this.radius, this.primary, this.secondary);

  final double radius;
  final Color primary;
  final Color secondary;

  @override
  void paint(Canvas canvas, Size size) {
    final top = _topGlowPath(size, radius);
    final left = _leftGlowPath(size, radius);

    void glow(double width, double sigma, double k) {
      final blur = MaskFilter.blur(BlurStyle.normal, sigma);
      canvas.drawPath(
        top,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..maskFilter = blur
          ..shader = _topShader(size, primary, secondary, k),
      );
      canvas.drawPath(
        left,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..maskFilter = blur
          ..shader = _leftShader(size, radius, primary, k),
      );
    }

    glow(34, 16, 0.16); // çok hafif, biraz daha içe yayılan hale
    glow(16, 8, 0.55); // kenara yapışık yumuşak iç ışık
  }

  @override
  bool shouldRepaint(_CornerGlowPainter old) =>
      old.radius != radius ||
      old.primary != primary ||
      old.secondary != secondary;
}

/// Sağ üst köşeden sol alta doğru inen ince ışık hüzmesi.
/// Keskin çizgi yok: kenarları tamamen bulanık, uca doğru sönen iki katman.
class _LoginBeamPainter extends CustomPainter {
  const _LoginBeamPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Işığın girdiği (sağ üst) ve söndüğü (sol alt yönde) nokta
    final start = Offset(w * 0.93, -6);
    final end = Offset(w * 0.50, h * 0.30);

    final dir = end - start;
    final unit = dir / dir.distance;
    final normal = Offset(-unit.dy, unit.dx);

    Path band(double w0, double w1) => Path()
      ..moveTo(start.dx + normal.dx * w0, start.dy + normal.dy * w0)
      ..lineTo(start.dx - normal.dx * w0, start.dy - normal.dy * w0)
      ..lineTo(end.dx - normal.dx * w1, end.dy - normal.dy * w1)
      ..lineTo(end.dx + normal.dx * w1, end.dy + normal.dy * w1)
      ..close();

    // 1) Çok geniş, çok hafif hale
    canvas.drawPath(
      band(34, 10),
      Paint()
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 22)
        ..shader = ui.Gradient.linear(
          start,
          end,
          const [Color(0x18FFFFFF), Color(0x08FFFFFF), Color(0x00FFFFFF)],
          const [0.0, 0.5, 1.0],
        ),
    );

    // 2) Yumuşak hüzme gövdesi (kenarlar bulanık, çekirdek çizgi yok)
    canvas.drawPath(
      band(8, 2.5),
      Paint()
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7)
        ..shader = ui.Gradient.linear(
          start,
          end,
          const [Color(0x4AFFFFFF), Color(0x1EFFFFFF), Color(0x00FFFFFF)],
          const [0.0, 0.45, 1.0],
        ),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ───────────────────────── Form parçaları ─────────────────────────

class _GlassField extends StatefulWidget {
  const _GlassField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.cursorColor,
    this.obscure = false,
    this.keyboardType,
    this.action = TextInputAction.next,
    this.onSubmitted,
    this.trailing,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final Color cursorColor;
  final bool obscure;
  final TextInputType? keyboardType;
  final TextInputAction action;
  final ValueChanged<String>? onSubmitted;
  final Widget? trailing;

  @override
  State<_GlassField> createState() => _GlassFieldState();
}

class _GlassFieldState extends State<_GlassField> {
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final focused = _focus.hasFocus;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _focus.requestFocus,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding:
            EdgeInsets.fromLTRB(20, 10, widget.trailing == null ? 20 : 8, 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          color: Color(focused ? 0x18FFFFFF : 0x0EFFFFFF),
          border: Border.all(color: Color(focused ? 0x55FFFFFF : 0x1AFFFFFF)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(widget.label, style: _t(12, c: _textMuted)),
                  const SizedBox(height: 4),
                  TextField(
                    controller: widget.controller,
                    focusNode: _focus,
                    obscureText: widget.obscure,
                    enableSuggestions: !widget.obscure,
                    autocorrect: false,
                    keyboardType: widget.keyboardType,
                    textInputAction: widget.action,
                    onSubmitted: widget.onSubmitted,
                    cursorColor: widget.cursorColor,
                    style: _t(15),
                    decoration: InputDecoration.collapsed(
                      hintText: widget.hint,
                      hintStyle: _t(15, c: const Color(0x669AA2B1)),
                    ),
                  ),
                ],
              ),
            ),
            if (widget.trailing != null) widget.trailing!,
          ],
        ),
      ),
    );
  }
}

class _GlassSegment extends StatelessWidget {
  const _GlassSegment({
    required this.leftLabel,
    required this.rightLabel,
    required this.leftSelected,
    required this.onChanged,
  });

  final String leftLabel;
  final String rightLabel;
  final bool leftSelected;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        color: const Color(0x0EFFFFFF),
        border: Border.all(color: const Color(0x1AFFFFFF)),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            alignment:
                leftSelected ? Alignment.centerLeft : Alignment.centerRight,
            child: FractionallySizedBox(
              widthFactor: 0.5,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  color: const Color(0x22FFFFFF),
                  border: Border.all(color: const Color(0x30FFFFFF)),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: Row(
              children: [
                Expanded(child: _seg(leftLabel, leftSelected, true)),
                Expanded(child: _seg(rightLabel, !leftSelected, false)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _seg(String label, bool selected, bool isLeft) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(isLeft),
      child: Center(
        child: AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 200),
          style: _t(
            13.5,
            w: selected ? FontWeight.w500 : FontWeight.w400,
            c: selected ? _text : _textMuted,
          ),
          child: Text(label),
        ),
      ),
    );
  }
}

class _ArrowButton extends StatefulWidget {
  const _ArrowButton({
    required this.onPressed,
    required this.loading,
    required this.semanticLabel,
  });

  final VoidCallback onPressed;
  final bool loading;
  final String semanticLabel;

  @override
  State<_ArrowButton> createState() => _ArrowButtonState();
}

class _ArrowButtonState extends State<_ArrowButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _down = true),
        onTapUp: (_) => setState(() => _down = false),
        onTapCancel: () => setState(() => _down = false),
        onTap: widget.loading ? null : widget.onPressed,
        child: AnimatedScale(
          scale: _down ? 0.94 : 1,
          duration: const Duration(milliseconds: 90),
          child: Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [_cyan, _emerald],
              ),
              boxShadow: [
                BoxShadow(
                  color: Color(0x8834D399),
                  blurRadius: 18,
                  spreadRadius: -2,
                ),
              ],
            ),
            child: widget.loading
                ? const Padding(
                    padding: EdgeInsets.all(13),
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFF07080B),
                    ),
                  )
                : const Icon(
                    Icons.arrow_forward_rounded,
                    size: 20,
                    color: Color(0xFF07080B),
                  ),
          ),
        ),
      ),
    );
  }
}

class _GlassButton extends StatelessWidget {
  const _GlassButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          color: const Color(0x0EFFFFFF),
          border: Border.all(color: const Color(0x1AFFFFFF)),
        ),
        child: Text(
          label,
          style: _t(14, w: FontWeight.w500, c: onTap == null ? _textMuted : _text),
        ),
      ),
    );
  }
}