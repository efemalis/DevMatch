import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/match_models.dart';
import '../theme/devmatch_theme.dart';

/// 1. StatusGlyph: Dolu halka (Kanıtlı), yarım (Kısmen), boş (Kanıt bulunamadı), kesik çizgi (Doğrulanamaz)
class StatusGlyph extends StatelessWidget {
  final VerificationState state;
  final double size;

  const StatusGlyph({
    super.key,
    required this.state,
    this.size = 14,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final Color color = switch (state) {
      VerificationState.verified => t.verified,
      VerificationState.partial => t.partial,
      VerificationState.noEvidence => t.notFound,
      VerificationState.unverifiable => t.unverifiable,
    };

    return Semantics(
      label: switch (state) {
        VerificationState.verified => 'Kanıtlı',
        VerificationState.partial => 'Kısmen kanıtlı',
        VerificationState.noEvidence => 'Kanıt bulunamadı',
        VerificationState.unverifiable => 'Doğrulanamaz',
      },
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _StatusGlyphPainter(state: state, color: color),
        ),
      ),
    );
  }
}

class _StatusGlyphPainter extends CustomPainter {
  final VerificationState state;
  final Color color;

  _StatusGlyphPainter({required this.state, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 1.2;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    switch (state) {
      case VerificationState.verified:
        canvas.drawCircle(center, radius, fill);
      case VerificationState.partial:
        canvas.drawCircle(center, radius, stroke);
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: radius),
          math.pi / 2,
          math.pi,
          true,
          fill,
        );
      case VerificationState.noEvidence:
        canvas.drawCircle(center, radius, stroke);
      case VerificationState.unverifiable:
        final y = size.height / 2;
        canvas.drawLine(Offset(1, y), Offset(size.width * 0.42, y), stroke);
        canvas.drawLine(
            Offset(size.width * 0.58, y), Offset(size.width - 1, y), stroke);
    }
  }

  @override
  bool shouldRepaint(covariant _StatusGlyphPainter oldDelegate) =>
      oldDelegate.state != state || oldDelegate.color != color;
}

/// 2. ProofStrip: Her karesi bir iddia/gereksinim olan imza çubuk.
class ProofStrip extends StatelessWidget {
  final List<VerificationState> states;
  final String? caption;
  final ValueChanged<int>? onSquareTap;
  final int? activeIndex;

  const ProofStrip({
    super.key,
    required this.states,
    this.caption,
    this.onSquareTap,
    this.activeIndex,
  });

  Color _colorFor(DevMatchTokens t, VerificationState s) => switch (s) {
        VerificationState.verified => t.verified,
        VerificationState.partial => t.partial,
        VerificationState.noEvidence => t.notFound,
        VerificationState.unverifiable => t.unverifiable,
      };

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    if (states.isEmpty) {
      return Text('Henüz taranmadı', style: context.type.bodySmall);
    }

    final bool grouped = states.length > 24;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (grouped)
          _buildGroupedBar(context, t)
        else
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: List.generate(states.length, (i) {
              final s = states[i];
              final color = _colorFor(t, s);
              final isSelected = activeIndex == i;
              final isFilled = s == VerificationState.verified ||
                  s == VerificationState.partial;

              return GestureDetector(
                onTap: onSquareTap == null ? null : () => onSquareTap!(i),
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: isFilled ? color : t.page,
                    border: Border.all(
                      color: isSelected ? t.ink : color,
                      width: isSelected ? 1.8 : 1.2,
                    ),
                  ),
                ),
              );
            }),
          ),
        if (caption != null) ...[
          const SizedBox(height: 8),
          Text(caption!, style: context.type.bodySmall),
        ],
      ],
    );
  }

  Widget _buildGroupedBar(BuildContext context, DevMatchTokens t) {
    final v = states.where((e) => e == VerificationState.verified).length;
    final p = states.where((e) => e == VerificationState.partial).length;
    final n = states.where((e) => e == VerificationState.noEvidence).length;
    final u = states.where((e) => e == VerificationState.unverifiable).length;

    return Row(
      children: [
        if (v > 0)
          Expanded(flex: v, child: Container(height: 8, color: t.verified)),
        if (p > 0)
          Expanded(flex: p, child: Container(height: 8, color: t.partial)),
        if (n > 0)
          Expanded(flex: n, child: Container(height: 8, color: t.notFound)),
        if (u > 0)
          Expanded(flex: u, child: Container(height: 8, color: t.unverifiable)),
      ],
    );
  }
}

/// 3. ClaimRow: Yarıçap 0, kılcal çizgili iddia + kanıt satırı.
class ClaimRow extends StatelessWidget {
  final TruthClaimItem item;
  final String? impliedReason;
  final VoidCallback? onTap;

  const ClaimRow({
    super.key,
    required this.item,
    this.impliedReason,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final accent = switch (item.state) {
      VerificationState.verified => t.verified,
      VerificationState.partial => t.partial,
      VerificationState.noEvidence => t.notFound,
      VerificationState.unverifiable => t.unverifiable,
    };

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: t.hairline, width: 1)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 3,
              height: 44,
              margin: const EdgeInsets.only(top: 2, right: 12),
              color: accent,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      StatusGlyph(state: item.state, size: 13),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(item.claim, style: context.type.bodyLarge),
                      ),
                    ],
                  ),
                  if (item.filePath != null && item.filePath!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(item.filePath!, style: context.type.labelMedium),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    impliedReason ?? item.explanation,
                    style: context.type.bodySmall,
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