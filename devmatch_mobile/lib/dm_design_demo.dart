import 'dart:math' as math;
import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const String kSerif = 'Newsreader';
const String kMono = 'IBMPlexMono';

void main() => runApp(const DmDemoApp());

// ───────────────────────── Tokenlar ─────────────────────────

enum ProofStatus { verified, partial, missing, unverifiable }

String statusLabel(ProofStatus s) => switch (s) {
      ProofStatus.verified => 'Kanıtlı',
      ProofStatus.partial => 'Dolaylı kanıt',
      ProofStatus.missing => 'Kanıt bulunamadı',
      ProofStatus.unverifiable => 'Doğrulanamaz',
    };

@immutable
class DmTokens extends ThemeExtension<DmTokens> {
  const DmTokens({
    required this.desk,
    required this.page,
    required this.ink,
    required this.inkSoft,
    required this.hairline,
    required this.verified,
    required this.partial,
    required this.missing,
    required this.unverifiable,
  });

  final Color desk;
  final Color page;
  final Color ink;
  final Color inkSoft;
  final Color hairline;
  final Color verified;
  final Color partial;
  final Color missing;
  final Color unverifiable;

  static const DmTokens light = DmTokens(
    desk: Color(0xFFE9ECEF),
    page: Color(0xFFFFFFFF),
    ink: Color(0xFF12161C),
    inkSoft: Color(0xFF5A6472),
    hairline: Color(0xFFD9DDE3),
    verified: Color(0xFF17794F),
    partial: Color(0xFF9A5F00),
    missing: Color(0xFFB3372B),
    unverifiable: Color(0xFF6B7280),
  );

  static const DmTokens dark = DmTokens(
    desk: Color(0xFF101722),
    page: Color(0xFF171F2D),
    ink: Color(0xFFE8EAEE),
    inkSoft: Color(0xFF98A2B3),
    hairline: Color(0xFF263041),
    verified: Color(0xFF4CC38A),
    partial: Color(0xFFE3A93B),
    missing: Color(0xFFF0705F),
    unverifiable: Color(0xFF8B94A5),
  );

  Color of(ProofStatus s) => switch (s) {
        ProofStatus.verified => verified,
        ProofStatus.partial => partial,
        ProofStatus.missing => missing,
        ProofStatus.unverifiable => unverifiable,
      };

  @override
  DmTokens copyWith({
    Color? desk,
    Color? page,
    Color? ink,
    Color? inkSoft,
    Color? hairline,
    Color? verified,
    Color? partial,
    Color? missing,
    Color? unverifiable,
  }) {
    return DmTokens(
      desk: desk ?? this.desk,
      page: page ?? this.page,
      ink: ink ?? this.ink,
      inkSoft: inkSoft ?? this.inkSoft,
      hairline: hairline ?? this.hairline,
      verified: verified ?? this.verified,
      partial: partial ?? this.partial,
      missing: missing ?? this.missing,
      unverifiable: unverifiable ?? this.unverifiable,
    );
  }

  @override
  DmTokens lerp(ThemeExtension<DmTokens>? other, double t) {
    if (other is! DmTokens) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return DmTokens(
      desk: l(desk, other.desk),
      page: l(page, other.page),
      ink: l(ink, other.ink),
      inkSoft: l(inkSoft, other.inkSoft),
      hairline: l(hairline, other.hairline),
      verified: l(verified, other.verified),
      partial: l(partial, other.partial),
      missing: l(missing, other.missing),
      unverifiable: l(unverifiable, other.unverifiable),
    );
  }
}

extension DmContext on BuildContext {
  DmTokens get dm => Theme.of(this).extension<DmTokens>()!;
}

class DmType {
  static TextStyle title(Color c) => TextStyle(
        fontFamily: kSerif,
        fontSize: 30,
        height: 1.13,
        fontWeight: FontWeight.w500,
        letterSpacing: -0.4,
        color: c,
      );

  static TextStyle lead(Color c) => TextStyle(
        fontFamily: kSerif,
        fontSize: 20,
        height: 1.3,
        color: c,
      );

  static TextStyle claim(Color c) => TextStyle(
        fontFamily: kSerif,
        fontSize: 17,
        height: 1.4,
        color: c,
      );

  static TextStyle label(Color c) => TextStyle(
        fontFamily: kSerif,
        fontSize: 15,
        height: 1.2,
        fontWeight: FontWeight.w600,
        color: c,
      );

  static TextStyle note(Color c) => TextStyle(
        fontFamily: kSerif,
        fontSize: 14,
        height: 1.4,
        color: c,
      );

  static TextStyle code(Color c) => TextStyle(
        fontFamily: kMono,
        fontSize: 12.5,
        height: 1.45,
        color: c,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
}

// ───────────────────────── StatusGlyph ─────────────────────────

class StatusGlyph extends StatelessWidget {
  const StatusGlyph(this.status, {super.key, this.size = 18});

  final ProofStatus status;
  final double size;

  @override
  Widget build(BuildContext context) {
    final t = context.dm;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _GlyphPainter(status, t.of(status), t.page)),
    );
  }
}

class _GlyphPainter extends CustomPainter {
  _GlyphPainter(this.status, this.color, this.paper);

  final ProofStatus status;
  final Color color;
  final Color paper;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final r = size.width / 2 - 1.2;
    final ring = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    final solid = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    switch (status) {
      case ProofStatus.verified:
        canvas.drawCircle(center, r, solid);
        final tick = Path()
          ..moveTo(center.dx - r * 0.42, center.dy + r * 0.02)
          ..lineTo(center.dx - r * 0.1, center.dy + r * 0.36)
          ..lineTo(center.dx + r * 0.46, center.dy - r * 0.3);
        canvas.drawPath(
          tick,
          Paint()
            ..color = paper
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      case ProofStatus.partial:
        canvas.drawCircle(center, r, ring);
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: r),
          math.pi / 2,
          math.pi,
          true,
          solid,
        );
      case ProofStatus.missing:
        canvas.drawCircle(center, r, ring);
      case ProofStatus.unverifiable:
        const dashes = 10;
        for (var d = 0; d < dashes; d++) {
          canvas.drawArc(
            Rect.fromCircle(center: center, radius: r),
            d * 2 * math.pi / dashes,
            math.pi / dashes,
            false,
            ring,
          );
        }
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter old) =>
      old.status != status || old.color != color || old.paper != paper;
}

// ───────────────────────── ProofStrip ─────────────────────────

class ProofStrip extends StatefulWidget {
  const ProofStrip({
    super.key,
    required this.statuses,
    this.onTap,
    this.height = 8,
    this.animate = true,
  });

  final List<ProofStatus> statuses;
  final ValueChanged<int>? onTap;
  final double height;
  final bool animate;

  @override
  State<ProofStrip> createState() => _ProofStripState();
}

class _ProofStripState extends State<ProofStrip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!widget.animate || MediaQuery.of(context).disableAnimations) {
      _c.value = 1;
    } else if (!_c.isAnimating && _c.value == 0) {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.dm;
    final n = widget.statuses.length;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        return Row(
          children: [
            for (var i = 0; i < n; i++) ...[
              if (i > 0) const SizedBox(width: 3),
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onTap == null ? null : () => widget.onTap!(i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: _segment(t, i, n),
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _segment(DmTokens t, int i, int n) {
    final start = n <= 1 ? 0.0 : (i / n) * 0.6;
    final p = Curves.easeOutCubic
        .transform(((_c.value - start) / 0.4).clamp(0.0, 1.0));
    final status = widget.statuses[i];
    final target = t.of(status);
    final hollow = status == ProofStatus.unverifiable;
    return Container(
      height: widget.height,
      decoration: BoxDecoration(
        color: Color.lerp(t.hairline, hollow ? t.page : target, p),
        borderRadius: BorderRadius.circular(2),
        border: hollow
            ? Border.all(color: Color.lerp(t.hairline, target, p)!, width: 1.2)
            : null,
      ),
    );
  }
}

// ───────────────────────── ClaimRow ─────────────────────────

class Claim {
  const Claim({
    required this.text,
    required this.status,
    this.path,
    this.reason,
    this.excerpt,
    this.firstLine = 1,
    this.hitLine,
  });

  final String text;
  final ProofStatus status;
  final String? path;
  final String? reason;
  final List<String>? excerpt;
  final int firstLine;
  final int? hitLine;
}

class ClaimRow extends StatefulWidget {
  const ClaimRow(this.claim, {super.key});

  final Claim claim;

  @override
  State<ClaimRow> createState() => _ClaimRowState();
}

class _ClaimRowState extends State<ClaimRow> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final t = context.dm;
    final c = widget.claim;
    final color = t.of(c.status);
    final expandable = c.reason != null || c.excerpt != null;

    return Semantics(
      button: expandable,
      label: '${c.text}, ${statusLabel(c.status)}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: expandable
            ? () {
                HapticFeedback.selectionClick();
                setState(() => _open = !_open);
              }
            : null,
        child: Padding(
          padding: const EdgeInsets.only(left: 20),
          child: Container(
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: color, width: 3)),
            ),
            padding: const EdgeInsets.fromLTRB(14, 14, 20, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: Text(c.text, style: DmType.claim(t.ink))),
                    const SizedBox(width: 12),
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: StatusGlyph(c.status),
                    ),
                  ],
                ),
                if (c.path != null) ...[
                  const SizedBox(height: 4),
                  Text(c.path!, style: DmType.code(t.inkSoft)),
                ],
                AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: _open
                      ? _detail(t, c, color)
                      : const SizedBox(width: double.infinity),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _detail(DmTokens t, Claim c, Color color) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (c.reason != null) Text(c.reason!, style: DmType.note(t.inkSoft)),
          if (c.excerpt != null) ...[
            const SizedBox(height: 10),
            _Excerpt(
              lines: c.excerpt!,
              firstLine: c.firstLine,
              hit: c.hitLine,
              color: color,
            ),
          ],
        ],
      ),
    );
  }
}

class _Excerpt extends StatelessWidget {
  const _Excerpt({
    required this.lines,
    required this.firstLine,
    required this.hit,
    required this.color,
  });

  final List<String> lines;
  final int firstLine;
  final int? hit;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final t = context.dm;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: t.desk,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < lines.length; i++)
            Container(
              color: i == hit ? color.withAlpha(36) : null,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  SizedBox(
                    width: 24,
                    child: Text(
                      '${firstLine + i}',
                      textAlign: TextAlign.right,
                      style: DmType.code(t.inkSoft),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      lines[i],
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      style: DmType.code(i == hit ? t.ink : t.inkSoft),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ───────────────────────── Küçük parçalar ─────────────────────────

class GroupHeader extends StatelessWidget {
  const GroupHeader({
    super.key,
    required this.title,
    this.count,
    this.collapsed,
    this.onToggle,
  });

  final String title;
  final int? count;
  final bool? collapsed;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final t = context.dm;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onToggle,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 10),
        child: Row(
          children: [
            Text(title, style: DmType.label(t.ink)),
            if (count != null) ...[
              const SizedBox(width: 10),
              Text('$count', style: DmType.code(t.inkSoft)),
            ],
            const Spacer(),
            if (collapsed != null)
              Text(
                collapsed! ? 'göster' : 'gizle',
                style: DmType.note(t.inkSoft).copyWith(
                  decoration: TextDecoration.underline,
                  decorationColor: t.hairline,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class DmButton extends StatefulWidget {
  const DmButton({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  State<DmButton> createState() => _DmButtonState();
}

class _DmButtonState extends State<DmButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final t = context.dm;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onPressed,
      child: AnimatedScale(
        scale: _down ? 0.98 : 1,
        duration: const Duration(milliseconds: 90),
        child: Container(
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: t.ink,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(widget.label, style: DmType.label(t.page)),
        ),
      ),
    );
  }
}

// ───────────────────────── Eşleşme detayı ─────────────────────────

class MatchScreen extends StatefulWidget {
  const MatchScreen({super.key});

  @override
  State<MatchScreen> createState() => _MatchScreenState();
}

class _MatchScreenState extends State<MatchScreen> {
  bool _showMissing = false;
  bool _showMethod = false;

  static const _claims = <Claim>[
    Claim(
      text: 'TypeScript geliştirme deneyimi',
      status: ProofStatus.verified,
      path: 'TourDesk/package.json : 14',
      reason:
          'package.json içinde typescript bağımlılığı ve .ts dosyaları bulundu.',
      excerpt: [
        '  "devDependencies": {',
        '    "@types/node": "^22.0.0",',
        '    "typescript": "^5.6.0",',
        '    "vite": "^6.0.0"',
        '  }',
      ],
      firstLine: 12,
      hitLine: 2,
    ),
    Claim(
      text: 'JavaScript geliştirme deneyimi',
      status: ProofStatus.partial,
      path: 'dolaylı: TypeScript projesi',
      reason:
          'Doğrudan .js dosyası yok ama TypeScript kullanımı JavaScript bilgisini gösterir.',
    ),
    Claim(
      text: 'C# geliştirme deneyimi',
      status: ProofStatus.missing,
      reason:
          'Public repolarda .cs veya .csproj bulunamadı. Kod private bir repoda olabilir.',
    ),
    Claim(
      text: 'Dart geliştirme deneyimi',
      status: ProofStatus.missing,
      reason:
          'Public repolarda .dart dosyası bulunamadı. Kod private bir repoda olabilir.',
    ),
    Claim(
      text: 'Flutter geliştirme deneyimi',
      status: ProofStatus.missing,
      reason:
          'pubspec.yaml içinde flutter bağımlılığı bulunamadı. Kod private bir repoda olabilir.',
    ),
    Claim(
      text: 'SQL geliştirme deneyimi',
      status: ProofStatus.missing,
      reason:
          'Public repolarda .sql dosyası veya şema bulunamadı. Kod private bir repoda olabilir.',
    ),
    Claim(
      text: 'Docker geliştirme deneyimi',
      status: ProofStatus.missing,
      reason:
          'Public repolarda Dockerfile bulunamadı. Kod private bir repoda olabilir.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final t = context.dm;
    List<Claim> by(ProofStatus s) =>
        _claims.where((c) => c.status == s).toList();
    final verified = by(ProofStatus.verified);
    final partial = by(ProofStatus.partial);
    final missing = by(ProofStatus.missing);
    final strip =
        [...verified, ...partial, ...missing].map((c) => c.status).toList();

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Senior .NET Backend ilanına eşleşme',
                      style: DmType.note(t.inkSoft),
                    ),
                    const SizedBox(height: 6),
                    Text('@efemalis', style: DmType.title(t.ink)),
                    const SizedBox(height: 14),
                    Text(
                      '${verified.length} kanıtlı, ${partial.length} dolaylı, '
                      '${missing.length} bulunamadı.',
                      style: DmType.lead(t.ink),
                    ),
                    const SizedBox(height: 6),
                    ProofStrip(
                      statuses: strip,
                      onTap: (i) {
                        if (strip[i] == ProofStatus.missing) {
                          setState(() => _showMissing = true);
                        }
                      },
                    ),
                  ],
                ),
              ),
              _group(t, 'Kanıtlı', verified),
              _group(t, 'Dolaylı kanıt', partial),
              _group(
                t,
                'Kanıt bulunamadı',
                missing,
                collapsed: !_showMissing,
                hint: 'Public repolarda yok, private repoda olabilir.',
                onToggle: () => setState(() => _showMissing = !_showMissing),
              ),
              _method(t),
              const SizedBox(height: 16),
            ],
          ),
        ),
        Container(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: t.hairline)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DmButton(label: 'Başvur', onPressed: () {}),
              const SizedBox(height: 10),
              Text(
                'Doğrulama raporun şirketle paylaşılır.',
                textAlign: TextAlign.center,
                style: DmType.note(t.inkSoft),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _group(
    DmTokens t,
    String title,
    List<Claim> items, {
    bool? collapsed,
    String? hint,
    VoidCallback? onToggle,
  }) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GroupHeader(
          title: title,
          count: items.length,
          collapsed: collapsed,
          onToggle: onToggle,
        ),
        Container(height: 1, color: t.hairline),
        if (collapsed == true && hint != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
            child: Text(hint, style: DmType.note(t.inkSoft)),
          ),
        if (collapsed != true)
          for (final c in items) ...[
            ClaimRow(c),
            Container(
              height: 1,
              margin: const EdgeInsets.only(left: 20),
              color: t.hairline,
            ),
          ],
      ],
    );
  }

  Widget _method(DmTokens t) {
    Widget line(String label, int score, int weight) {
      final s = '$score'.padLeft(3);
      return Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Text(
          '${label.padRight(14)}$s   ağırlık %$weight',
          style: DmType.code(t.ink),
        ),
      );
    }

    final fit = (0.45 * 60 + 0.30 * 68 + 0.25 * 52).round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GroupHeader(
          title: 'Skor nasıl hesaplandı',
          collapsed: !_showMethod,
          onToggle: () => setState(() => _showMethod = !_showMethod),
        ),
        Container(height: 1, color: t.hairline),
        if (_showMethod)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                line('dil ve paket', 60, 45),
                line('mimari', 68, 30),
                line('aktiflik', 52, 25),
                const SizedBox(height: 6),
                Text('uyum $fit', style: DmType.code(t.inkSoft)),
              ],
            ),
          ),
      ],
    );
  }
}

// ───────────────────────── Aday listesi ─────────────────────────

class _Candidate {
  const _Candidate(
    this.name,
    this.role,
    this.fit,
    this.verified,
    this.partial,
    this.missing,
    this.lastCommit,
  );

  final String name;
  final String role;
  final String lastCommit;
  final int fit;
  final int verified;
  final int partial;
  final int missing;

  int get total => verified + partial + missing;
}

class CandidateListScreen extends StatelessWidget {
  const CandidateListScreen({super.key});

  static const _rows = <_Candidate>[
    _Candidate('Ahmet Yılmaz', 'Sr. .NET Engineer, İstanbul', 93, 10, 1, 0,
        'son commit 4 saat önce'),
    _Candidate('Elif Soylu', 'Full-Stack ve Flutter, uzaktan', 86, 8, 2, 1,
        'son commit 1 gün önce'),
    _Candidate('Zeynep Kaya', 'Mid Backend, Ankara', 64, 5, 2, 4,
        'son commit 2 hafta önce'),
    _Candidate('Caner Demir', 'Full-Stack, İstanbul', 33, 2, 1, 7,
        'son commit 5 ay önce'),
  ];

  @override
  Widget build(BuildContext context) {
    final t = context.dm;
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Senior .NET Backend', style: DmType.title(t.ink)),
              const SizedBox(height: 6),
              Text('4 başvuru, uyuma göre sıralı.',
                  style: DmType.note(t.inkSoft)),
            ],
          ),
        ),
        Container(height: 1, color: t.hairline),
        for (final c in _rows) ...[
          _CandidateTile(c),
          Container(height: 1, color: t.hairline),
        ],
      ],
    );
  }
}

class _CandidateTile extends StatelessWidget {
  const _CandidateTile(this.c);

  final _Candidate c;

  @override
  Widget build(BuildContext context) {
    final t = context.dm;
    final statuses = <ProofStatus>[
      ...List.filled(c.verified, ProofStatus.verified),
      ...List.filled(c.partial, ProofStatus.partial),
      ...List.filled(c.missing, ProofStatus.missing),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  c.name,
                  style: DmType.lead(t.ink).copyWith(fontWeight: FontWeight.w500),
                ),
              ),
              Text('uyum ${c.fit}', style: DmType.code(t.ink)),
            ],
          ),
          const SizedBox(height: 2),
          Text(c.role, style: DmType.note(t.inkSoft)),
          const SizedBox(height: 6),
          ProofStrip(statuses: statuses, height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('${c.verified}/${c.total} kanıtlı',
                  style: DmType.code(t.inkSoft)),
              Text(c.lastCommit, style: DmType.code(t.inkSoft)),
            ],
          ),
        ],
      ),
    );
  }
}

// ───────────────────────── Demo kabuğu ─────────────────────────

class DmDemoApp extends StatefulWidget {
  const DmDemoApp({super.key});

  @override
  State<DmDemoApp> createState() => _DmDemoAppState();
}

class _DmDemoAppState extends State<DmDemoApp> {
  ThemeMode _mode = ThemeMode.light;

  ThemeData _theme(Brightness b) {
    final t = b == Brightness.light ? DmTokens.light : DmTokens.dark;
    return ThemeData(
      useMaterial3: true,
      brightness: b,
      scaffoldBackgroundColor: t.desk,
      splashFactory: NoSplash.splashFactory,
      highlightColor: const Color(0x00000000),
      colorScheme:
          ColorScheme.fromSeed(seedColor: t.ink, brightness: b).copyWith(
        surface: t.page,
      ),
      extensions: [t],
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      themeMode: _mode,
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      home: _Shell(
        dark: _mode == ThemeMode.dark,
        onToggleTheme: () => setState(() {
          _mode = _mode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
        }),
      ),
    );
  }
}

class _Shell extends StatefulWidget {
  const _Shell({required this.dark, required this.onToggleTheme});

  final bool dark;
  final VoidCallback onToggleTheme;

  @override
  State<_Shell> createState() => _ShellState();
}

class _ShellState extends State<_Shell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final t = context.dm;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
              child: Row(
                children: [
                  _TextTab('Eşleşme', _tab == 0, () => setState(() => _tab = 0)),
                  const SizedBox(width: 20),
                  _TextTab('Liste', _tab == 1, () => setState(() => _tab = 1)),
                  const Spacer(),
                  GestureDetector(
                    onTap: widget.onToggleTheme,
                    child: Text(
                      widget.dark ? 'açık tema' : 'koyu tema',
                      style: DmType.note(t.inkSoft),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: _Sheet(
                  child: _tab == 0
                      ? const MatchScreen()
                      : const CandidateListScreen(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TextTab extends StatelessWidget {
  const _TextTab(this.label, this.active, this.onTap);

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.dm;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: active ? t.ink : const Color(0x00000000),
              width: 2,
            ),
          ),
        ),
        child: Text(label, style: DmType.label(active ? t.ink : t.inkSoft)),
      ),
    );
  }
}

class _Sheet extends StatelessWidget {
  const _Sheet({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.dm;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: t.page,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: t.hairline),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(23),
        child: child,
      ),
    );
  }
}