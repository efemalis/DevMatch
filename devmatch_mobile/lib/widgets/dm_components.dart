import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/dm_tokens.dart';

/// Sadece floating nav, modal, hero ve özel üst panellerde kullanılır.
class DmGlassPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double blurSigma;
  final Color? borderColor;

  const DmGlassPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(DmSpacing.md),
    this.radius = DmRadius.lg,
    this.blurSigma = 14,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: DmColors.glass.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: borderColor ?? DmColors.borderSubtle,
              width: 1,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Liste kartları, Truth Matrix ve okunabilirlik öncelikli alanlar için sade koyu kart.
class DmSurfaceCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;
  final bool selected;
  final Color? accentColor;

  const DmSurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(DmSpacing.md),
    this.radius = DmRadius.md,
    this.onTap,
    this.selected = false,
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = selected
        ? (accentColor ?? DmColors.devAccent).withValues(alpha: 0.7)
        : DmColors.borderSubtle;

    final box = AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      padding: padding,
      decoration: BoxDecoration(
        color: selected ? DmColors.surfaceElevated : DmColors.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor, width: selected ? 1.2 : 1),
      ),
      child: child,
    );

    if (onTap == null) return box;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(radius),
      child: box,
    );
  }
}

/// Dashboard ve Keşfet üst KPI kartı.
class DmStatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color accent;
  final String? subtext;

  const DmStatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
    this.subtext,
  });

  @override
  Widget build(BuildContext context) {
    return DmSurfaceCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 16, color: accent),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: DmText.caption,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(value, style: DmText.kpi),
          if (subtext != null) ...[
            const SizedBox(height: 4),
            Text(subtext!, style: DmText.caption),
          ],
        ],
      ),
    );
  }
}

/// Truth Matrix kanıt durumu rozeti (Verified / Partial / NoEvidence / Unverifiable).
class DmVerificationBadge extends StatelessWidget {
  final String state;

  const DmVerificationBadge({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final lower = state.toLowerCase();
    final (Color color, String text, IconData icon) = switch (lower) {
      'verified' => (DmColors.verified, 'Doğrulandı', Icons.verified_rounded),
      'partial' => (DmColors.partial, 'Kısmi Kanıt', Icons.timelapse_rounded),
      'noevidence' => (DmColors.noEvidence, 'Kanıt Yok', Icons.cancel_outlined),
      _ => (DmColors.unverifiable, 'Doğrulanamaz', Icons.help_outline_rounded),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(DmRadius.pill),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              fontFamily: DmText.fontFamily,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// Teknoloji / yetenek etiketi.
class DmSkillChip extends StatelessWidget {
  final String label;
  final bool highlighted;
  final Color? accent;
  final VoidCallback? onTap;

  const DmSkillChip({
    super.key,
    required this.label,
    this.highlighted = false,
    this.accent,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = accent ?? DmColors.devAccent;
    final chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: highlighted ? c.withValues(alpha: 0.16) : DmColors.bgSecondary,
        borderRadius: BorderRadius.circular(DmRadius.sm),
        border: Border.all(
          color: highlighted ? c.withValues(alpha: 0.5) : DmColors.borderSubtle,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: DmText.fontFamily,
          fontSize: 12,
          fontWeight: highlighted ? FontWeight.w600 : FontWeight.w500,
          color: highlighted ? c : DmColors.textPrimary,
        ),
      ),
    );

    if (onTap == null) return chip;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(DmRadius.sm),
      child: chip,
    );
  }
}

/// Bölüm başlığı + opsiyonel sağ aksiyon.
class DmSectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;

  const DmSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: DmText.h2),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(subtitle!, style: DmText.caption),
              ],
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}