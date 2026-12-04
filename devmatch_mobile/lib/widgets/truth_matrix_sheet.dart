import 'package:flutter/material.dart';
import '../models/match_models.dart';
import '../theme/devmatch_theme.dart';
import 'proof_widgets.dart';

class TruthMatrixSheet extends StatefulWidget {
  final MatchProfileItem item;
  final bool isCompany;
  final VoidCallback onPrimaryAction;

  const TruthMatrixSheet({
    super.key,
    required this.item,
    required this.isCompany,
    required this.onPrimaryAction,
  });

  @override
  State<TruthMatrixSheet> createState() => _TruthMatrixSheetState();
}

class _TruthMatrixSheetState extends State<TruthMatrixSheet> {
  bool _showNotFound = false;
  bool _showScoreBreakdown = false;
  int? _activeSquare;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final claims = widget.item.claims;

    final verified = claims
        .where((c) =>
            c.state == VerificationState.verified ||
            c.state == VerificationState.partial)
        .toList();
    final notFound = claims
        .where((c) =>
            c.state == VerificationState.noEvidence ||
            c.state == VerificationState.unverifiable)
        .toList();

    final verifiedCount =
        claims.where((c) => c.state == VerificationState.verified).length;
    final denominatorLabel = widget.isCompany ? 'gereksinimin' : 'iddianın';

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: t.page,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(DevMatchRadius.sheet),
            ),
            border: Border(top: BorderSide(color: t.hairline)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 8),
                child: Container(
                  width: 36,
                  height: 3,
                  color: t.hairline,
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.item.name, style: context.type.headlineLarge),
                      const SizedBox(height: 4),
                      Text(
                        '${widget.item.role}, ${widget.item.location}',
                        style: context.type.bodyMedium,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        '${claims.length} $denominatorLabel $verifiedCount\'i kodla kanıtlı.',
                        style: context.type.bodyLarge,
                      ),
                      const SizedBox(height: 10),
                      ProofStrip(
                        states: claims.map((c) => c.state).toList(),
                        caption: 'Her kare bir kanıt satırını gösterir.',
                        activeIndex: _activeSquare,
                        onSquareTap: (i) => setState(() => _activeSquare = i),
                      ),
                      const SizedBox(height: 20),
                      if (verified.isNotEmpty) ...[
                        _groupHeader(
                          context,
                          title: 'Kanıtlı ve dolaylı',
                          count: verified.length,
                        ),
                        ...verified.map((c) => ClaimRow(item: c)),
                        const SizedBox(height: 16),
                      ],
                      if (notFound.isNotEmpty) ...[
                        GestureDetector(
                          onTap: () =>
                              setState(() => _showNotFound = !_showNotFound),
                          behavior: HitTestBehavior.opaque,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Kanıt bulunamadı',
                                    style: context.type.labelLarge,
                                  ),
                                ),
                                Text(
                                  '${notFound.length}',
                                  style: context.type.labelMedium,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  _showNotFound ? 'gizle' : 'göster',
                                  style: context.type.bodySmall,
                                ),
                                Icon(
                                  _showNotFound
                                      ? Icons.keyboard_arrow_up
                                      : Icons.keyboard_arrow_down,
                                  size: 18,
                                  color: t.mutedInk,
                                ),
                              ],
                            ),
                          ),
                        ),
                        Text(
                          'Public repolarda yok, private repoda olabilir.',
                          style: context.type.bodySmall,
                        ),
                        if (_showNotFound) ...[
                          const SizedBox(height: 6),
                          ...notFound.map((c) => ClaimRow(item: c)),
                        ],
                        const SizedBox(height: 16),
                      ],
                      Divider(color: t.hairline),
                      GestureDetector(
                        onTap: () => setState(
                            () => _showScoreBreakdown = !_showScoreBreakdown),
                        behavior: HitTestBehavior.opaque,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Skor nasıl hesaplandı',
                                  style: context.type.labelLarge,
                                ),
                              ),
                              Text(
                                '${widget.item.totalScore}',
                                style: context.type.labelMedium,
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                _showScoreBreakdown
                                    ? Icons.keyboard_arrow_up
                                    : Icons.keyboard_arrow_down,
                                size: 18,
                                color: t.mutedInk,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_showScoreBreakdown) ...[
                        _metricLine(context, 'Dil ve bağımlılık',
                            '${widget.item.langScore}'),
                        _metricLine(
                            context, 'Mimari yapı', '${widget.item.archScore}'),
                        _metricLine(context, 'Güncel aktiflik',
                            '${widget.item.actScore}'),
                        const SizedBox(height: 8),
                      ],
                    ],
                  ),
                ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
                decoration: BoxDecoration(
                  color: t.page,
                  border: Border(top: BorderSide(color: t.hairline)),
                ),
                child: Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: TextButton(
                        onPressed: widget.onPrimaryAction,
                        style: TextButton.styleFrom(
                          backgroundColor: t.ink,
                          foregroundColor: t.page,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              DevMatchRadius.control,
                            ),
                          ),
                        ),
                        child: Text(
                          widget.isCompany
                              ? (widget.item.shortlisted
                                  ? 'Mülakat daveti gönderildi'
                                  : 'Mülakat daveti gönder')
                              : (widget.item.shortlisted
                                  ? 'Başvuru iletildi'
                                  : 'Başvur'),
                          style: context.type.labelLarge
                              ?.copyWith(color: t.page),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.isCompany
                          ? 'Adaya yalnızca doğrulama özeti ve uygun saatler iletilir.'
                          : 'Doğrulama raporun şirketle paylaşılır.',
                      style: context.type.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _groupHeader(
    BuildContext context, {
    required String title,
    required int count,
  }) {
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: t.hairline)),
      ),
      child: Row(
        children: [
          Expanded(child: Text(title, style: context.type.labelLarge)),
          Text('$count', style: context.type.labelMedium),
        ],
      ),
    );
  }

  Widget _metricLine(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: context.type.bodyMedium)),
          Text(value, style: context.type.labelMedium),
        ],
      ),
    );
  }
}