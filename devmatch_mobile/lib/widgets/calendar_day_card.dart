import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class CalendarMeetingItem {
  final String title;
  final String timeRange;
  final String location;
  final Color color;
  final List<String> attendeeInitials;

  const CalendarMeetingItem({
    required this.title,
    required this.timeRange,
    required this.location,
    required this.color,
    this.attendeeInitials = const [],
  });
}

class CalendarDayData {
  final int id;
  final String shortDow;
  final String fullDay;
  final String dayNum;
  final String dateLabel;
  final List<CalendarMeetingItem> meetings;

  const CalendarDayData({
    required this.id,
    required this.shortDow,
    required this.fullDay,
    required this.dayNum,
    required this.dateLabel,
    required this.meetings,
  });
}

class CalendarDayCard extends StatefulWidget {
  final bool isCompany;

  const CalendarDayCard({super.key, this.isCompany = true});

  @override
  State<CalendarDayCard> createState() => _CalendarDayCardState();
}

class _CalendarDayCardState extends State<CalendarDayCard> {
  static const Curve _easeSmooth = Cubic(0.22, 1, 0.36, 1);

  int _selectedIndex = 3; // Varsayılan: Perşembe (4. gün)
  int _previousIndex = 3;

  List<CalendarDayData> get _days => [
        CalendarDayData(
          id: 1,
          shortDow: 'Pzt',
          fullDay: 'Pazartesi',
          dayNum: '30',
          dateLabel: '30 Kasım',
          meetings: [
            CalendarMeetingItem(
              title: widget.isCompany
                  ? 'Ahmet Yılmaz — Teknik Mülakat'
                  : 'TGS Teknoloji — Ön Görüşme',
              timeRange: '09:30 – 10:15',
              location: 'Google Meet',
              color: const Color(0xFF1C5FFB),
              attendeeInitials: const ['AY'],
            ),
            CalendarMeetingItem(
              title: widget.isCompany
                  ? 'İK & Tech Lead Senkron'
                  : 'FinPay — Sistem Tasarımı',
              timeRange: '14:00 – 15:00',
              location: 'Zoom',
              color: const Color(0xFFB01CFB),
              attendeeInitials: const ['ES', 'MA'],
            ),
          ],
        ),
        CalendarDayData(
          id: 2,
          shortDow: 'Sal',
          fullDay: 'Salı',
          dayNum: '1',
          dateLabel: '1 Aralık',
          meetings: [
            CalendarMeetingItem(
              title: widget.isCompany
                  ? 'Elif Soylu — Live Coding'
                  : 'PixelCraft — Flutter Demo',
              timeRange: '10:00 – 11:00',
              location: 'Zoom',
              color: const Color(0xFFEF8121),
              attendeeInitials: const ['ES', 'ZK', 'SA'],
            ),
            CalendarMeetingItem(
              title: 'Mimari & SBOM Değerlendirme',
              timeRange: '14:00 – 14:45',
              location: 'Oda 2',
              color: const Color(0xFF1EBB26),
              attendeeInitials: const ['MA'],
            ),
          ],
        ),
        CalendarDayData(
          id: 3,
          shortDow: 'Çar',
          fullDay: 'Çarşamba',
          dayNum: '2',
          dateLabel: '2 Aralık',
          meetings: [
            CalendarMeetingItem(
              title: widget.isCompany
                  ? 'Mert Aydın — Go / gRPC Mülakatı'
                  : 'CloudScale AI — Teknik Sohbet',
              timeRange: '11:00 – 11:45',
              location: 'Google Meet',
              color: const Color(0xFFEC4A4A),
              attendeeInitials: const ['MA', 'AY'],
            ),
            CalendarMeetingItem(
              title: 'Kısa Liste Final Kararı',
              timeRange: '15:00 – 16:00',
              location: 'Stüdyo',
              color: const Color(0xFFB01CFB),
            ),
          ],
        ),
        CalendarDayData(
          id: 4,
          shortDow: 'Per',
          fullDay: 'Perşembe',
          dayNum: '3',
          dateLabel: '3 Aralık',
          meetings: [
            const CalendarMeetingItem(
              title: 'Haftalık İşe Alım Standup',
              timeRange: '09:00 – 09:15',
              location: 'Zoom',
              color: Color(0xFF1C5FFB),
            ),
            CalendarMeetingItem(
              title: widget.isCompany
                  ? 'Selin Arslan — Flutter Mülakatı'
                  : 'TGS Teknoloji — Final Mülakat',
              timeRange: '11:30 – 12:30',
              location: 'Oda 2',
              color: const Color(0xFFB01CFB),
              attendeeInitials: const ['SA', 'AY', 'ES'],
            ),
            const CalendarMeetingItem(
              title: 'Teklif & Kültür Görüşmesi',
              timeRange: '16:00 – 16:30',
              location: 'Google Meet',
              color: Color(0xFF1EBB26),
              attendeeInitials: ['ZK'],
            ),
          ],
        ),
        CalendarDayData(
          id: 5,
          shortDow: 'Cum',
          fullDay: 'Cuma',
          dayNum: '4',
          dateLabel: '4 Aralık',
          meetings: [
            const CalendarMeetingItem(
              title: 'Haftalık Mülakat Retrosu',
              timeRange: '10:00 – 10:45',
              location: 'Stüdyo',
              color: Color(0xFFEF8121),
              attendeeInitials: ['AY', 'MA', 'SA'],
            ),
            const CalendarMeetingItem(
              title: 'Aday Geri Bildirimleri',
              timeRange: '15:30 – 16:15',
              location: 'Zoom',
              color: Color(0xFF1EBB26),
            ),
          ],
        ),
      ];

  void _selectDay(int index) {
    if (index == _selectedIndex) return;
    setState(() {
      _previousIndex = _selectedIndex;
      _selectedIndex = index;
    });
  }

  // Başlık metinleri için yumuşak cross-blur geçişi (200ms ease-in-out)
  Widget _softSwapText(
    String text, {
    required TextStyle style,
    required bool reduceMotion,
  }) {
    final dur = reduceMotion ? Duration.zero : const Duration(milliseconds: 200);
    return AnimatedSwitcher(
      duration: dur,
      switchInCurve: Curves.easeInOut,
      switchOutCurve: Curves.easeInOut,
      transitionBuilder: (child, animation) {
        if (reduceMotion) return child;
        return AnimatedBuilder(
          animation: animation,
          builder: (_, __) {
            final blur = (1.0 - animation.value) * 2.0;
            return ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
              child: Opacity(opacity: animation.value, child: child),
            );
          },
        );
      },
      child: Text(
        text,
        key: ValueKey<String>(text),
        style: style,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool reduceMotion = MediaQuery.of(context).disableAnimations;
    final Duration tabsDur =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 250);
    final Duration slideDur =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 250);

    final day = _days[_selectedIndex];
    final bool goingRight = _selectedIndex >= _previousIndex;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Üst Başlık: Gün + Tarih + Toplantı Sayısı
          _softSwapText(
            day.fullDay,
            reduceMotion: reduceMotion,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.6,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              _softSwapText(
                day.dateLabel,
                reduceMotion: reduceMotion,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppTheme.textSecondary,
                ),
              ),
              const Text(
                '  ·  ',
                style: TextStyle(fontSize: 12.5, color: AppTheme.textMuted),
              ),
              _softSwapText(
                '${day.meetings.length} görüşme',
                reduceMotion: reduceMotion,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppTheme.textSecondary,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Hafta Şeridi + Kayan Hap (Sliding Pill)
          Container(
            height: 60,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(16),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final tabWidth = constraints.maxWidth / _days.length;
                return Stack(
                  children: [
                    AnimatedPositioned(
                      duration: tabsDur,
                      curve: _easeSmooth,
                      left: _selectedIndex * tabWidth,
                      top: 0,
                      bottom: 0,
                      width: tabWidth,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.11),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.08),
                          ),
                        ),
                      ),
                    ),
                    Row(
                      children: List.generate(_days.length, (i) {
                        final item = _days[i];
                        final active = i == _selectedIndex;
                        return Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => _selectDay(i),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  item.shortDow,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: active
                                        ? Colors.white
                                        : AppTheme.textSecondary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  item.dayNum,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: active
                                        ? FontWeight.w700
                                        : FontWeight.w400,
                                    color: active
                                        ? Colors.white
                                        : AppTheme.textPrimary
                                            .withValues(alpha: 0.8),
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 16),

          // Yönlü Kayan Toplantı Listesi (250ms, 8px slide + fade)
          AnimatedSwitcher(
            duration: slideDur,
            switchInCurve: _easeSmooth,
            switchOutCurve: _easeSmooth,
            layoutBuilder: (currentChild, previousChildren) {
              return Stack(
                alignment: Alignment.topCenter,
                children: [
                  ...previousChildren,
                  if (currentChild != null) currentChild,
                ],
              );
            },
            transitionBuilder: (child, animation) {
              if (reduceMotion) return child;
              final isIncoming = child.key == ValueKey<int>(day.id);
              final double dx = isIncoming
                  ? (goingRight ? 0.04 : -0.04)
                  : (goingRight ? -0.04 : 0.04);

              return FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: Offset(dx, 0),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              );
            },
            child: Column(
              key: ValueKey<int>(day.id),
              children: day.meetings
                  .map((m) => _buildMeetingTile(m))
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMeetingTile(CalendarMeetingItem m) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(8, 10, 12, 10),
      decoration: BoxDecoration(
        color: m.color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Container(
              width: 3,
              decoration: BoxDecoration(
                color: m.color,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    m.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${m.timeRange} · ${m.location}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.textSecondary,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            if (m.attendeeInitials.isNotEmpty) ...[
              const SizedBox(width: 8),
              SizedBox(
                height: 26,
                width: (m.attendeeInitials.length * 18.0) + 8,
                child: Stack(
                  children: List.generate(m.attendeeInitials.length, (idx) {
                    return Positioned(
                      left: idx * 18.0,
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceElevated,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppTheme.surface,
                            width: 1.5,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          m.attendeeInitials[idx],
                          style: const TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}