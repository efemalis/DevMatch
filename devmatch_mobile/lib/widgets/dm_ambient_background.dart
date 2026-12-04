import 'package:flutter/material.dart';
import '../theme/dm_tokens.dart';

/// Performanslı, yumuşak ışık küreli dark-mode arka plan.
class DmAmbientBackground extends StatelessWidget {
  final bool isCompany;
  final Widget child;

  const DmAmbientBackground({
    super.key,
    required this.isCompany,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final accent = DmColors.accentFor(isCompany);

    return Container(
      color: DmColors.bgMain,
      child: Stack(
        children: [
          // Sol üst yumuşak ışık küresi
          Positioned(
            top: -120,
            left: -100,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 350),
              width: 340,
              height: 340,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    accent.withValues(alpha: 0.22),
                    accent.withValues(alpha: 0.04),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          // Sağ alt ikincil küre
          Positioned(
            bottom: -140,
            right: -100,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 350),
              width: 380,
              height: 380,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    accent.withValues(alpha: 0.14),
                    const Color(0xFF3B82F6).withValues(alpha: 0.06),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}