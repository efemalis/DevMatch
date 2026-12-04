import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Telefon çerçevesinin iç arka planı.
///
/// Referans videodaki görünüm: derin lacivert zemin, üstte kraliyet mavisi,
/// yukarıdan sarkıp yatayda yavaşça salınan camgöbeği ışık sütunu, çok hafif
/// dikey kaburga dokusu ve alta doğru siyaha eriyen geçiş.
///
/// Tamamı gradyanlardan çizilir (bulanıklık maskesi yok), bu yüzden temiz
/// görünür ve mobilde hafiftir.
///
/// Varsayılan renkler videonun paletidir. [accent] ışık sütununun, [secondary]
/// zeminin tonunu belirler; sadece tonları (hue) kullanılır, koyuluk ve
/// doygunluk videodaki gibi sabit tutulur. Bu yüzden İK için pembe/kırmızı ya
/// da geliştirici için yeşil/mavi verirsen aynı temiz görünüm o renkte gelir.
class AtmosphereBackdrop extends StatefulWidget {
  const AtmosphereBackdrop({
    super.key,
    this.accent = const Color(0xFF1E96B9),
    this.secondary = const Color(0xFF2864FF),
    this.maxFps = 60,
    this.intensity = 1.0,
    this.waviness = 1.0,
    this.loop = const Duration(seconds: 14),
  });

  /// Işık sütununun rengi (videoda camgöbeği).
  final Color accent;

  /// Zeminin ve ikincil sütunun tonu (videoda kraliyet mavisi).
  final Color secondary;

  /// Güncelleme hızı. Takılırsa 30'a indir.
  final double maxFps;

  /// Işık sütunlarının şiddeti (0.7 daha sönük, 1.3 daha parlak).
  final double intensity;

  /// Sütunların S şeklinde kıvrılma miktarı (0 = düz sütun).
  final double waviness;

  /// Tam salınım süresi. Hız için bunu değiştir.
  final Duration loop;

  @override
  State<AtmosphereBackdrop> createState() => _AtmosphereBackdropState();
}

class _AtmosphereBackdropState extends State<AtmosphereBackdrop>
    with SingleTickerProviderStateMixin {
  final ValueNotifier<double> _phase = ValueNotifier<double>(0.0);
  late final Ticker _ticker;
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // "Hareketi azalt" açıksa sahne sabit kalır.
    if (MediaQuery.of(context).disableAnimations) {
      if (_ticker.isActive) _ticker.stop();
      _phase.value = 0.0;
    } else if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  void _onTick(Duration elapsed) {
    final gap = Duration(
      microseconds: (1000000 / widget.maxFps).round() - 3000,
    );
    if (elapsed - _last < gap) return;
    _last = elapsed;
    final loopUs = widget.loop.inMicroseconds;
    _phase.value = (elapsed.inMicroseconds % loopUs) / loopUs;
  }

  @override
  void dispose() {
    _ticker.dispose();
    _phase.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        painter: _SilkPainter(
          phase: _phase,
          accent: widget.accent,
          secondary: widget.secondary,
          intensity: widget.intensity,
          waviness: widget.waviness,
        ),
        size: Size.infinite,
      ),
    );
  }
}

/// Döngüde kusursuz tekrar eden dalga: k tam sayı olmalı.
double _sw(double p, num k, double ph) =>
    math.sin(2 * math.pi * (k * p + ph));

double _smooth(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0).toDouble();
  return t * t * (3 - 2 * t);
}

/// Işık sütununun dikey profili: üstte güçlü, aşağıda yumuşakça sönen.
/// [t] ekran yüksekliğine oranla konum (0 üst, 1 alt).
double _vProfile(double t, double v0, double v1) {
  return (1 - _smooth(v0, v1, t)) * (0.85 + 0.15 * _smooth(0, 0.08, t));
}

/// Tek bir tonu videodaki koyuluk ve doygunluk değerlerine oturtan palet.
class _Pal {
  const _Pal({
    required this.top,
    required this.c2,
    required this.c3,
    required this.c4,
    required this.bottom,
    required this.veil,
    required this.glow,
    required this.glow2,
  });

  final Color top;
  final Color c2;
  final Color c3;
  final Color c4;
  final Color bottom;
  final Color veil;
  final Color glow;
  final Color glow2;

  factory _Pal.from(Color accent, Color secondary) {
    final hs = HSLColor.fromColor(secondary).hue;
    final ha = HSLColor.fromColor(accent).hue;
    Color base(double s, double l) => HSLColor.fromAHSL(1, hs, s, l).toColor();
    return _Pal(
      top: base(0.90, 0.205),
      c2: base(0.90, 0.165),
      c3: base(0.81, 0.125),
      c4: base(0.87, 0.088),
      bottom: base(0.79, 0.057),
      veil: base(0.80, 0.060),
      glow: HSLColor.fromAHSL(1, ha, 0.72, 0.42).toColor(),
      glow2: HSLColor.fromAHSL(1, hs, 1.0, 0.58).toColor(),
    );
  }
}

class _SilkPainter extends CustomPainter {
  _SilkPainter({
    required this.phase,
    required this.accent,
    required this.secondary,
    required this.intensity,
    required this.waviness,
  })  : pal = _Pal.from(accent, secondary),
        super(repaint: phase);

  final ValueListenable<double> phase;
  final Color accent;
  final Color secondary;
  final double intensity;
  final double waviness;
  final _Pal pal;

  // Gauss çanı: -3σ ... +3σ arası 13 durak, uçlar tam saydam.
  static final List<double> _bellStops =
      List<double>.generate(13, (i) => i / 12);
  static final List<double> _bellAlpha = List<double>.generate(13, (i) {
    if (i == 0 || i == 12) return 0.0;
    final u = (i - 6) / 2.0;
    return math.exp(-0.5 * u * u);
  });

  @override
  void paint(Canvas canvas, Size size) {
    final p = phase.value;
    final w = size.width;
    final h = size.height;
    final rect = Offset.zero & size;

    // 1) Zemin: üstte kraliyet mavisi, aşağıya doğru derin laciverte erir.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, h),
          [pal.top, pal.c2, pal.c3, pal.c4, pal.bottom],
          const [0.0, 0.30, 0.48, 0.76, 1.0],
        ),
    );

    // 2) Sol kenarda koyu perde (videodaki gibi sol taraf daha karanlık).
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(w, 0),
          [
            pal.veil.withValues(alpha: 0.92),
            pal.veil.withValues(alpha: 0.60),
            pal.veil.withValues(alpha: 0),
          ],
          const [0.0, 0.15, 0.45],
        ),
    );

    final breathe = 0.92 + 0.08 * _sw(p, 2, 0.30);

    // 3) Sağda soluk, ters yönde salınan ikincil mavi sütun.
    _pillar(
      canvas,
      size,
      p,
      color: pal.glow2,
      alpha: 0.20,
      cx0: 0.80,
      sway: 0.10,
      sigma: 0.11,
      ph: 0.50,
      v0: 0.08,
      v1: 0.46,
      curve: 0.04 * waviness,
    );

    // 4) Ana ışık sütunu: yatayda salınır, aşağı indikçe S şeklinde kıvrılır.
    _pillar(
      canvas,
      size,
      p,
      color: pal.glow,
      alpha: 0.52 * breathe,
      cx0: 0.46,
      sway: 0.18,
      sigma: 0.15,
      ph: 0.0,
      v0: 0.12,
      v1: 0.52,
      curve: 0.05 * waviness,
    );

    // 5) Çok hafif dikey kaburga dokusu.
    _ribs(canvas, rect, p);
  }

  /// Yatayda Gauss çanı, dikeyde yumuşak sönen tek bir ışık sütunu.
  ///
  /// Sütun yatay şeritlerden kurulur; her şeridin merkezi biraz farklı
  /// kaydırıldığı için sütun kıvrılır. Dikey sönme tek bir gradyan maskeyle
  /// uygulandığı için şerit izi oluşmaz.
  void _pillar(
    Canvas canvas,
    Size size,
    double p, {
    required Color color,
    required double alpha,
    required double cx0,
    required double sway,
    required double sigma,
    required double ph,
    required double v0,
    required double v1,
    required double curve,
  }) {
    final w = size.width;
    final h = size.height;
    final bottom = h * v1;
    final layerRect = Rect.fromLTWH(0, 0, w, bottom + 1);
    final sg = w * sigma * (0.94 + 0.06 * _sw(p, 1, ph + 0.20));
    final center = cx0 + sway * _sw(p, 1, ph);

    final bell = <Color>[
      for (final a in _bellAlpha) color.withValues(alpha: a),
    ];

    canvas.saveLayer(layerRect, Paint());

    final rows = (bottom / 10).ceil().clamp(16, 60);
    final rh = bottom / rows;
    for (var i = 0; i < rows; i++) {
      final yf = (i + 0.5) / rows * v1;
      final cx = w * center +
          w * curve * math.sin(math.pi * 1.3 * yf + 2 * math.pi * (p + ph));
      canvas.drawRect(
        Rect.fromLTWH(0, i * rh, w, rh + 1),
        Paint()
          ..blendMode = BlendMode.src
          ..shader = ui.Gradient.linear(
            Offset(cx - 3 * sg, 0),
            Offset(cx + 3 * sg, 0),
            bell,
            _bellStops,
          ),
      );
    }

    // Dikey maske: üstte güçlü, aşağıda sönük.
    const n = 16;
    final maskColors = <Color>[
      for (var k = 0; k <= n; k++)
        const Color(0xFFFFFFFF).withValues(
          alpha: (_vProfile(v1 * k / n, v0, v1) * alpha * intensity)
              .clamp(0.0, 1.0)
              .toDouble(),
        ),
    ];
    final maskStops = <double>[for (var k = 0; k <= n; k++) k / n];
    canvas.drawRect(
      layerRect,
      Paint()
        ..blendMode = BlendMode.dstIn
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, bottom),
          maskColors,
          maskStops,
        ),
    );

    canvas.restore();
  }

  /// İki farklı aralıkta, zıt yönlerde ve çok yavaş kayan ince dikey çizgiler.
  /// Kayma miktarı döngüde tam sayı periyot olduğu için başlangıç görünmez.
  void _ribs(Canvas canvas, Rect rect, double p) {
    const p1 = 9.5;
    const p2 = 15.5;
    final x1 = p1 * 3 * p;
    final x2 = -p2 * 2 * p;

    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(x1, 0),
          Offset(x1 + p1, 0),
          const [Color(0x06000000), Color(0x00000000), Color(0x06000000)],
          const [0.0, 0.5, 1.0],
          TileMode.repeated,
        ),
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(x2, 0),
          Offset(x2 + p2, 0),
          const [Color(0x03FFFFFF), Color(0x00FFFFFF), Color(0x03FFFFFF)],
          const [0.0, 0.5, 1.0],
          TileMode.repeated,
        ),
    );
  }

  @override
  bool shouldRepaint(_SilkPainter old) =>
      old.accent != accent ||
      old.secondary != secondary ||
      old.intensity != intensity ||
      old.waviness != waviness;
}