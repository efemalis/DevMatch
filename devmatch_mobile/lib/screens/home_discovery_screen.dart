import 'dart:io';
import 'dart:ui' show ImageFilter;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/sample_matches.dart';
import '../models/match_models.dart';
import '../services/api_service.dart';
import '../widgets/calendar_day_card.dart';
import '../widgets/profile_tab.dart';
import 'login_screen.dart';

const String _kFont = 'Outfit';

const Color _bg = Color(0xFF050608);
const Color _text = Color(0xFFF3F4F6);
const Color _textMuted = Color(0xFF9CA3AF);

const Color _surfaceCard = Color(0x9E0B0C0E);
const Color _surfaceDeep = Color(0x80060708);
const Color _surfaceChip = Color(0x6618181B);

const Color _hrAccent = Color(0xFFFF4D6D);
const Color _devAccent = Color(0xFF22C55E);

const Color _cGreen = Color(0xFF22C55E);
const Color _cAmber = Color(0xFFF59E0B);
const Color _cRed = Color(0xFFFF4D6D);

TextStyle _t(
  double size, {
  FontWeight w = FontWeight.w400,
  Color c = _text,
  double? ls,
  double? h,
}) =>
    TextStyle(
      fontFamily: _kFont,
      fontSize: size,
      fontWeight: w,
      color: c,
      letterSpacing: ls,
      height: h,
    );

class HomeDiscoveryScreen extends StatefulWidget {
  final bool isCompany;

  const HomeDiscoveryScreen({super.key, this.isCompany = true});

  @override
  State<HomeDiscoveryScreen> createState() => _HomeDiscoveryScreenState();
}

class _HomeDiscoveryScreenState extends State<HomeDiscoveryScreen> {
  int _navIndex = 0;
  String _selectedFilter = 'Tümü';
  String _searchQuery = '';

  List<MatchProfileItem> _remoteItems = [];

  List<InterviewInvite> _invites = [];
  bool _isLoadingInvites = false;

  List<dynamic> _analysisHistory = [];
  bool _isLoadingHistory = false;

  final Set<String> _applying = {};

  final List<String> _filters = ['Tümü', '%75+ Uyum', 'C#', 'Flutter', 'Go'];

  Color get _accent => widget.isCompany ? _hrAccent : _devAccent;

  String get _activeUserId =>
      ApiService.currentUser?['id']?.toString() ??
      '00000000-0000-0000-0000-000000000001';

  @override
  void initState() {
    super.initState();
    _loadDiscoveryItems();
    _loadInvites();
    _loadAnalysisHistory();
  }

  Future<void> _loadDiscoveryItems() async {
    final raw = widget.isCompany
        ? await ApiService.getDiscoveryCandidates()
        : await ApiService.getDiscoveryJobs();

    if (!mounted) return;

    if (raw.isNotEmpty) {
      final parsed = raw.map((e) {
        final rawClaims = (e['claims'] as List<dynamic>? ?? []);
        final claims = rawClaims.map((c) {
          return TruthClaimItem(
            claim: c['claim']?.toString() ?? '',
            cvQuote: c['cvQuote']?.toString() ?? '',
            state: _parseState(c['state']?.toString()),
            filePath: c['filePath']?.toString(),
            explanation: c['explanation']?.toString() ?? '',
          );
        }).toList();

        return MatchProfileItem(
          id: e['id']?.toString() ?? '',
          name: e['name']?.toString() ?? '',
          role: e['role']?.toString() ?? '',
          location: e['location']?.toString() ?? 'Türkiye',
          langScore: (e['langScore'] as num?)?.toInt() ?? 75,
          archScore: (e['archScore'] as num?)?.toInt() ?? 75,
          actScore: (e['actScore'] as num?)?.toInt() ?? 75,
          matchedCriteria: (e['matchedCriteria'] as num?)?.toInt() ?? 1,
          totalCriteria: (e['totalCriteria'] as num?)?.toInt() ?? 1,
          topStack: List<String>.from(e['topStack'] ?? const []),
          summary: e['summary']?.toString() ?? '',
          claims: claims,
        );
      }).toList();

      setState(() => _remoteItems = parsed);
    }

    await _loadShortlists();
  }

  Future<void> _loadAnalysisHistory() async {
    setState(() => _isLoadingHistory = true);
    final history = await ApiService.getAnalysisHistory(
      userId: ApiService.currentUser?['id']?.toString(),
    );
    if (!mounted) return;
    setState(() {
      _analysisHistory = history;
      _isLoadingHistory = false;
    });
  }

  Future<void> _loadShortlists() async {
    // Geliştiricide bu liste kaydedilenler değil, gönderilmiş başvurulardır.
    final ids = widget.isCompany
        ? await ApiService.getShortlistIds(_activeUserId)
        : await ApiService.getAppliedJobIds();
    if (!mounted || ids.isEmpty) return;
    setState(() {
      for (final item in _sourceList) {
        item.shortlisted = ids.contains(item.id);
      }
    });
  }

  Future<void> _loadInvites() async {
    setState(() => _isLoadingInvites = true);
    try {
      final rawList = await ApiService.getInvites();
      if (!mounted) return;
      setState(() {
        _invites = rawList.map((e) {
          return InterviewInvite(
            id: e['id'].toString(),
            companyName: e['companyName']?.toString() ?? '',
            candidateName: e['candidateName']?.toString() ?? '',
            roleTitle: e['roleTitle']?.toString() ?? '',
            availableSlots: List<String>.from(e['availableSlots'] ?? const []),
            selectedSlot: e['selectedSlot']?.toString(),
          );
        }).toList();
      });
    } catch (_) {
      // Sunucu kapalıysa ekranı kırmadan devam et
    } finally {
      if (mounted) setState(() => _isLoadingInvites = false);
    }
  }

  List<MatchProfileItem> get _sourceList => _remoteItems.isNotEmpty
      ? _remoteItems
      : (widget.isCompany ? sampleCandidates : sampleJobs);

  List<MatchProfileItem> get _filteredItems {
    return _sourceList.where((c) {
      if (_selectedFilter == '%75+ Uyum' && c.totalScore < 75) return false;
      if (_selectedFilter != 'Tümü' && _selectedFilter != '%75+ Uyum') {
        final hasTech = c.topStack.any(
          (t) => t.toLowerCase().contains(_selectedFilter.toLowerCase()),
        );
        if (!hasTech) return false;
      }
      if (_searchQuery.trim().isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        return c.name.toLowerCase().contains(q) ||
            c.role.toLowerCase().contains(q) ||
            c.topStack.any((t) => t.toLowerCase().contains(q));
      }
      return true;
    }).toList();
  }

  List<MatchProfileItem> get _savedItems =>
      _sourceList.where((c) => c.shortlisted).toList();

  Future<void> _toggleSaved(MatchProfileItem item) async {
    HapticFeedback.selectionClick();
    final previous = item.shortlisted;
    setState(() => item.shortlisted = !previous);

    final result = await ApiService.toggleShortlist(
      userId: _activeUserId,
      targetId: item.id,
      targetName: item.name,
      targetRole: item.role,
      isCompanyAction: widget.isCompany,
    );

    if (!mounted) return;
    if (result != null && result != item.shortlisted) {
      setState(() => item.shortlisted = result);
    }
  }

  /// Gönderilen başvuru geri alınmaz.
  Future<void> _apply(MatchProfileItem item) async {
    if (item.shortlisted || _applying.contains(item.id)) return;
    HapticFeedback.selectionClick();
    _applying.add(item.id);
    final (ok, message) = await ApiService.applyToJob(item.id);
    _applying.remove(item.id);
    if (!mounted) return;
    if (ok) setState(() => item.shortlisted = true);
    _showActionSnackBar(
      ok ? '${item.name} ilanına başvurunuz iletildi.' : message,
      error: !ok,
    );
  }

  Future<void> _logout() async {
    await ApiService.logout();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  Color _scoreColor(int score) {
    if (score >= 80) return _cGreen;
    if (score >= 60) return _cAmber;
    return _cRed;
  }

  VerificationState _parseState(String? state) {
    switch (state?.toLowerCase()) {
      case 'verified':
        return VerificationState.verified;
      case 'partial':
        return VerificationState.partial;
      case 'noevidence':
        return VerificationState.noEvidence;
      default:
        return VerificationState.unverifiable;
    }
  }

  (Color, String, IconData) _stateMeta(VerificationState state) {
    switch (state) {
      case VerificationState.verified:
        return (_cGreen, 'Doğrulandı', Icons.check_circle_rounded);
      case VerificationState.partial:
        return (_cAmber, 'Kısmen', Icons.warning_amber_rounded);
      case VerificationState.noEvidence:
        return (_cRed, 'Kanıt Yok', Icons.cancel_rounded);
      case VerificationState.unverifiable:
        return (_textMuted, 'Doğrulanamaz', Icons.help_outline_rounded);
    }
  }

  void _showActionSnackBar(String message, {bool error = false}) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              error ? Icons.error_outline_rounded : Icons.check_circle_rounded,
              color: error ? _cRed : _accent,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(message, style: _t(13, w: FontWeight.w500)),
            ),
          ],
        ),
        backgroundColor: const Color(0xF2121418),
        behavior: SnackBarBehavior.floating,
        elevation: 12,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 96),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // =========================================================================
  // YENİ İŞ İLANI AÇ SHEET (ŞİRKET)
  // =========================================================================
  void _openCreateJobSheet() {
    final titleCtrl = TextEditingController();
    final locationCtrl = TextEditingController(text: 'İstanbul / Hibrit');
    final stackCtrl = TextEditingController(text: 'C#, .NET 8, SQL Server');
    final summaryCtrl = TextEditingController();
    bool isSaving = false;
    String? errorText;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            return ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(28)),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                child: Container(
                  color: const Color(0xE81C1E24),
                  padding: EdgeInsets.fromLTRB(
                    22,
                    14,
                    22,
                    MediaQuery.of(sheetCtx).viewInsets.bottom + 26,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 38,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 18),
                          decoration: BoxDecoration(
                            color: Colors.white24,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      Text(
                        'Yeni İş İlanı Yayınla',
                        style: _t(20, w: FontWeight.w600, ls: -0.3),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'İlan SQL Server\'a kaydedilir ve geliştirici keşfet ekranında görünür.',
                        style: _t(12.5, c: _textMuted),
                      ),
                      const SizedBox(height: 16),
                      _sheetInput(
                        controller: titleCtrl,
                        label: 'Pozisyon Başlığı (Örn: Senior .NET Developer)',
                      ),
                      const SizedBox(height: 10),
                      _sheetInput(
                        controller: locationCtrl,
                        label: 'Konum / Çalışma Modeli',
                      ),
                      const SizedBox(height: 10),
                      _sheetInput(
                        controller: stackCtrl,
                        label: 'Aranan Teknolojiler (virgülle ayır)',
                      ),
                      const SizedBox(height: 10),
                      _sheetInput(
                        controller: summaryCtrl,
                        label: 'İlan Özeti & Beklentiler',
                        maxLines: 3,
                      ),
                      if (errorText != null) ...[
                        const SizedBox(height: 10),
                        Text(errorText!, style: _t(12, c: _cRed)),
                      ],
                      const SizedBox(height: 18),
                      GestureDetector(
                        onTap: isSaving
                            ? null
                            : () async {
                                final title = titleCtrl.text.trim();
                                if (title.isEmpty) {
                                  setSheetState(() => errorText =
                                      'Pozisyon başlığı zorunludur.');
                                  return;
                                }

                                setSheetState(() {
                                  isSaving = true;
                                  errorText = null;
                                });

                                final stackList = stackCtrl.text
                                    .split(',')
                                    .map((e) => e.trim())
                                    .where((e) => e.isNotEmpty)
                                    .toList();

                                final companyName = ApiService
                                        .currentUser?['fullName']
                                        ?.toString() ??
                                    'DevMatch Kurumsal İK';

                                final (ok, msg) =
                                    await ApiService.createJobPosting(
                                  companyId: _activeUserId,
                                  companyName: companyName,
                                  title: title,
                                  location: locationCtrl.text.trim(),
                                  summary: summaryCtrl.text.trim().isEmpty
                                      ? '$companyName bünyesinde $title pozisyonu.'
                                      : summaryCtrl.text.trim(),
                                  requiredStack: stackList,
                                );

                                if (!sheetCtx.mounted) return;
                                setSheetState(() => isSaving = false);

                                if (!ok) {
                                  setSheetState(() => errorText = msg);
                                  return;
                                }

                                Navigator.of(ctx).pop();
                                _showActionSnackBar(
                                    '"$title" ilanı SQL Server\'da yayınlandı.');
                              },
                        child: Container(
                          width: double.infinity,
                          height: 48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (isSaving)
                                const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Color(0xFF0A0B0E),
                                  ),
                                )
                              else
                                const Icon(Icons.publish_rounded,
                                    size: 18, color: Color(0xFF0A0B0E)),
                              const SizedBox(width: 8),
                              Text(
                                isSaving
                                    ? 'Yayınlanıyor...'
                                    : 'İlanı Yayınla',
                                style: _t(14,
                                    w: FontWeight.w600,
                                    c: const Color(0xFF0A0B0E)),
                              ),
                            ],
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
      },
    );
  }

  // =========================================================================
  // CANLI TARAMA SHEET
  // =========================================================================
  void _openLiveScanSheet() {
    final githubCtrl = TextEditingController(
      text: ApiService.currentUser?['gitHubUsername']?.toString() ?? 'efemalis',
    );
    final cvCtrl = TextEditingController(
      text:
          'C#, ASP.NET Core, Flutter, Dart, SQL Server ve Docker ile full-stack projeler geliştirdim.',
    );
    bool isScanning = false;
    String? errorText;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            return ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(28)),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                child: Container(
                  color: const Color(0xE81C1E24),
                  padding: EdgeInsets.fromLTRB(
                    22,
                    14,
                    22,
                    MediaQuery.of(sheetCtx).viewInsets.bottom + 26,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 38,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 18),
                          decoration: BoxDecoration(
                            color: Colors.white24,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      Text(
                        'Canlı GitHub + CV Doğrulama',
                        style: _t(20, w: FontWeight.w600, ls: -0.3),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Public repolar taranır, skor C# backend\'de hesaplanır.',
                        style: _t(12.5, c: _textMuted),
                      ),
                      const SizedBox(height: 18),
                      _sheetInput(
                        controller: githubCtrl,
                        label: 'GitHub Kullanıcı Adı',
                      ),
                      const SizedBox(height: 12),
                      _sheetInput(
                        controller: cvCtrl,
                        label: 'CV / Teknik İddia Metni',
                        maxLines: 3,
                      ),
                      if (errorText != null) ...[
                        const SizedBox(height: 10),
                        Text(errorText!, style: _t(12, c: _cRed)),
                      ],
                      const SizedBox(height: 20),
                      GestureDetector(
                        onTap: isScanning
                            ? null
                            : () async {
                                setSheetState(() {
                                  isScanning = true;
                                  errorText = null;
                                });

                                final (ok, data, msg) =
                                    await ApiService.runAnalysis(
                                  gitHubUsername: githubCtrl.text.trim(),
                                  cvText: cvCtrl.text.trim(),
                                );

                                if (!sheetCtx.mounted) return;
                                setSheetState(() => isScanning = false);

                                if (!ok || data == null) {
                                  setSheetState(() => errorText = msg);
                                  return;
                                }

                                final scores =
                                    data['scores'] as Map<String, dynamic>;
                                final rawClaims =
                                    (data['claims'] as List<dynamic>? ?? []);
                                final parsedClaims = rawClaims.map((c) {
                                  return TruthClaimItem(
                                    claim: c['claim']?.toString() ?? '',
                                    cvQuote: c['cvQuote']?.toString() ?? '',
                                    state: _parseState(c['state']?.toString()),
                                    filePath: c['filePath']?.toString(),
                                    explanation:
                                        c['explanation']?.toString() ?? '',
                                  );
                                }).toList();

                                final liveItem = MatchProfileItem(
                                  id: data['jobId']?.toString() ?? 'live',
                                  name: '@${data['gitHubUsername']}',
                                  role:
                                      'Canlı GitHub Doğrulaması (${data['reposScanned']} Repo)',
                                  location: 'GitHub Public API',
                                  langScore:
                                      (scores['langScore'] as num).toInt(),
                                  archScore:
                                      (scores['archScore'] as num).toInt(),
                                  actScore: (scores['actScore'] as num).toInt(),
                                  matchedCriteria: parsedClaims
                                      .where((c) =>
                                          c.state == VerificationState.verified)
                                      .length,
                                  totalCriteria: parsedClaims.isEmpty
                                      ? 1
                                      : parsedClaims.length,
                                  topStack: List<String>.from(
                                      data['topStack'] ?? const []),
                                  summary: data['summary']?.toString() ?? '',
                                  claims: parsedClaims,
                                );

                                _loadAnalysisHistory();
                                Navigator.of(ctx).pop();
                                _openTruthMatrixSheet(liveItem);
                              },
                        child: Container(
                          width: double.infinity,
                          height: 48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (isScanning)
                                const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Color(0xFF0A0B0E),
                                  ),
                                )
                              else
                                const Icon(Icons.radar_rounded,
                                    size: 18, color: Color(0xFF0A0B0E)),
                              const SizedBox(width: 8),
                              Text(
                                isScanning
                                    ? 'GitHub Taranıyor...'
                                    : 'Canlı Taramayı Başlat',
                                style: _t(14,
                                    w: FontWeight.w600,
                                    c: const Color(0xFF0A0B0E)),
                              ),
                            ],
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
      },
    );
  }

  Widget _sheetInput({
    required TextEditingController controller,
    required String label,
    int maxLines = 1,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: _surfaceDeep,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: _t(11.5, c: _textMuted)),
          const SizedBox(height: 4),
          TextField(
            controller: controller,
            maxLines: maxLines,
            cursorColor: Colors.white,
            style: _t(14),
            decoration: const InputDecoration.collapsed(hintText: ''),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // KANIT MATRİSİ SHEET
  // =========================================================================
  void _openTruthMatrixSheet(MatchProfileItem item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.82,
              maxChildSize: 0.94,
              minChildSize: 0.5,
              builder: (_, scrollController) {
                final scoreCol = _scoreColor(item.totalScore);
                return ClipRRect(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(28)),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                    child: Container(
                      color: const Color(0xEA1B1D23),
                      child: Column(
                        children: [
                          Expanded(
                            child: ListView(
                              controller: scrollController,
                              padding:
                                  const EdgeInsets.fromLTRB(22, 14, 22, 20),
                              children: [
                                Center(
                                  child: Container(
                                    width: 38,
                                    height: 4,
                                    margin: const EdgeInsets.only(bottom: 20),
                                    decoration: BoxDecoration(
                                      color: Colors.white24,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.name,
                                            style: _t(22,
                                                w: FontWeight.w600, ls: -0.5),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${item.role} • ${item.location}',
                                            style: _t(13, c: _textMuted),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: scoreCol.withValues(alpha: 0.16),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        '%${item.totalScore} Uyum',
                                        style: _t(13,
                                            w: FontWeight.w600, c: scoreCol),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    _miniMetricBox(
                                        'Dil & SBOM', '%${item.langScore}'),
                                    const SizedBox(width: 8),
                                    _miniMetricBox(
                                        'Mimari', '%${item.archScore}'),
                                    const SizedBox(width: 8),
                                    _miniMetricBox(
                                        'Aktiflik', '%${item.actScore}'),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: _surfaceCard,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text(
                                    item.summary,
                                    style: _t(12.5, c: _textMuted, h: 1.45),
                                  ),
                                ),
                                const SizedBox(height: 20),
                                Text(
                                  widget.isCompany
                                      ? 'Kanıt Matrisi (Truth Matrix)'
                                      : 'İlan Kriter Eşleşme Detayı',
                                  style: _t(15, w: FontWeight.w600, ls: -0.2),
                                ),
                                const SizedBox(height: 12),
                                ...item.claims.map((claim) {
                                  final (badgeColor, badgeText, icon) =
                                      _stateMeta(claim.state);
                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 10),
                                    padding: const EdgeInsets.all(15),
                                    decoration: BoxDecoration(
                                      color: _surfaceCard,
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Icon(icon,
                                                color: badgeColor, size: 17),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                claim.claim,
                                                style:
                                                    _t(14, w: FontWeight.w600),
                                              ),
                                            ),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 9,
                                                      vertical: 3),
                                              decoration: BoxDecoration(
                                                color: badgeColor.withValues(
                                                    alpha: 0.16),
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                              child: Text(
                                                badgeText,
                                                style: _t(11,
                                                    w: FontWeight.w600,
                                                    c: badgeColor),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          '"${claim.cvQuote}"',
                                          style: _t(12, c: Colors.white70)
                                              .copyWith(
                                                  fontStyle: FontStyle.italic),
                                        ),
                                        if (claim.filePath != null) ...[
                                          const SizedBox(height: 6),
                                          Text(
                                            claim.filePath!,
                                            style: TextStyle(
                                              color: _accent,
                                              fontFamily: 'monospace',
                                              fontSize: 11,
                                            ),
                                          ),
                                        ],
                                        const SizedBox(height: 6),
                                        Text(
                                          claim.explanation,
                                          style: _t(12, c: _textMuted),
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                          // Canlı tarama sonucu bir ilan veya kayıtlı aday değildir.
                          if (_sourceList.contains(item))
                            Padding(
                              padding: const EdgeInsets.fromLTRB(22, 10, 22, 24),
                              child: GestureDetector(
                                onTap: () async {
                                  if (!widget.isCompany) {
                                    if (item.shortlisted) return;
                                    await _apply(item);
                                    if (ctx.mounted) Navigator.of(ctx).pop();
                                    return;
                                  }
                                  if (!item.shortlisted) {
                                    await _toggleSaved(item);
                                    setSheetState(() {});
                                  }
                                  if (widget.isCompany) {
                                    final alreadyExists = _invites.any(
                                      (inv) => inv.candidateName == item.name,
                                    );
                                    if (!alreadyExists) {
                                      final companyId = _activeUserId;
                                      final companyName = ApiService
                                              .currentUser?['fullName']
                                              ?.toString() ??
                                          'DevMatch Kurumsal İK';

                                      final ok = await ApiService.createInvite(
                                        companyId: companyId,
                                        developerId:
                                            'item.id,',
                                        companyName: companyName,
                                        candidateName: item.name,
                                        roleTitle: item.role,
                                        availableSlots: const [
                                          '1 Aralık Salı • 14:00',
                                          '2 Aralık Çarşamba • 11:00',
                                          '3 Aralık Perşembe • 16:00',
                                        ],
                                      );
                                      if (ok) {
                                        await _loadInvites();
                                      }
                                    }
                                  }
                                  if (!ctx.mounted) return;
                                  Navigator.of(ctx).pop();
                                  _showActionSnackBar(
                                    '${item.name} için mülakat daveti SQL Server\'a kaydedildi.',
                                  );
                                },
                                child: Container(
                                  width: double.infinity,
                                  height: 48,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        item.shortlisted
                                            ? Icons.check_rounded
                                            : (widget.isCompany
                                                ? Icons.calendar_month_rounded
                                                : Icons.send_rounded),
                                        size: 18,
                                        color: const Color(0xFF0A0B0E),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        widget.isCompany
                                            ? (item.shortlisted
                                                ? 'Mülakat Daveti Gönderildi'
                                                : 'Mülakat Daveti Gönder')
                                            : (item.shortlisted
                                                ? 'Başvuru İletildi'
                                                : 'Tek Tıkla Başvur'),
                                        style: _t(14,
                                            w: FontWeight.w600,
                                            c: const Color(0xFF0A0B0E)),
                                      ),
                                    ],
                                  ),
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
          },
        );
      },
    );
  }

  Widget _miniMetricBox(String label, String val) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
        decoration: BoxDecoration(
          color: _surfaceCard,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: _t(11, c: _textMuted)),
            const SizedBox(height: 4),
            Text(val, style: _t(17, w: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  Widget _buildSegmentedBar(int score) {
    const int totalSegments = 12;
    final int activeSegments = ((score / 100) * totalSegments).round();
    final Color color = _scoreColor(score);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(totalSegments, (i) {
        final bool active = i < activeSegments;
        return Container(
          width: 4.5,
          height: 14,
          margin: const EdgeInsets.only(right: 3),
          decoration: BoxDecoration(
            color: active ? color : const Color(0x26FFFFFF),
            borderRadius: BorderRadius.circular(2.5),
          ),
        );
      }),
    );
  }

  // =========================================================================
  // SEKME 1: KEŞFET / İLANLAR
  // =========================================================================
  Widget _buildDiscoveryTab() {
    final items = _filteredItems;
    final avgScore = _sourceList.isEmpty
        ? 0
        : (_sourceList.map((e) => e.totalScore).reduce((a, b) => a + b) /
                _sourceList.length)
            .round();

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 108),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.isCompany
                      ? 'DevMatch • İK Portalı'
                      : 'DevMatch • Geliştirici Portalı',
                  style: _t(12, w: FontWeight.w500, c: _textMuted),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.isCompany ? 'Aday Keşfi' : 'İş İlanları',
                  style: _t(26, w: FontWeight.w600, ls: -0.6),
                ),
              ],
            ),
            Row(
              children: [
                if (widget.isCompany) ...[
                  GestureDetector(
                    onTap: _openCreateJobSheet,
                    child: Container(
                      height: 38,
                      padding: const EdgeInsets.symmetric(horizontal: 11),
                      decoration: BoxDecoration(
                        color: _surfaceDeep,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                            color: _accent.withValues(alpha: 0.45)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.work_outline_rounded,
                              size: 15, color: _accent),
                          const SizedBox(width: 5),
                          Text(
                            'İlan Aç',
                            style: _t(12, w: FontWeight.w600, c: _text),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                GestureDetector(
                  onTap: _openLiveScanSheet,
                  child: Container(
                    height: 38,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.add_rounded,
                            size: 16, color: Color(0xFF0A0B0E)),
                        const SizedBox(width: 3),
                        Text(
                          'Canlı Tara',
                          style: _t(12,
                              w: FontWeight.w600, c: const Color(0xFF0A0B0E)),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: _logout,
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: _surfaceDeep,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(color: const Color(0x14FFFFFF)),
                    ),
                    child: const Icon(Icons.logout_rounded,
                        size: 16, color: _textMuted),
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Arama Çubuğu
        Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: _surfaceDeep,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0x14FFFFFF)),
          ),
          child: Row(
            children: [
              const Icon(Icons.search_rounded, size: 17, color: _textMuted),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  onChanged: (v) => setState(() => _searchQuery = v),
                  cursorColor: Colors.white,
                  style: _t(13.5),
                  decoration: InputDecoration(
                    hintText: widget.isCompany
                        ? 'Aday, pozisyon veya teknoloji ara...'
                        : 'Şirket, pozisyon veya teknoloji ara...',
                    hintStyle: _t(13, c: const Color(0x809CA3AF)),
                    border: InputBorder.none,
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Filtre Kapsülleri
        SizedBox(
          height: 34,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _filters.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (_, i) {
              final f = _filters[i];
              final active = _selectedFilter == f;
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _selectedFilter = f);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: active ? const Color(0xE608090C) : _surfaceChip,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: active
                          ? const Color(0x33FFFFFF)
                          : const Color(0x12FFFFFF),
                    ),
                  ),
                  child: Text(
                    f,
                    style: _t(
                      12.5,
                      w: active ? FontWeight.w600 : FontWeight.w400,
                      c: active ? Colors.white : _textMuted,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 16),

        // 2'li KPI Kartları
        Row(
          children: [
            Expanded(
              child: _TonalCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        SizedBox(
                          width: 36,
                          height: 36,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              CircularProgressIndicator(
                                value: avgScore / 100,
                                strokeWidth: 3,
                                backgroundColor: const Color(0x1FFFFFFF),
                                valueColor: AlwaysStoppedAnimation(_accent),
                              ),
                              Text(
                                '${items.length}',
                                style: _t(12.5, w: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.tune_rounded,
                            size: 15, color: _textMuted),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      widget.isCompany ? 'Aktif Aday' : 'Eşleşen İlan',
                      style: _t(14.5, w: FontWeight.w500),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.isCompany
                          ? 'GitHub doğrulamalı'
                          : 'Repolarınıza göre',
                      style: _t(11.5, c: _textMuted),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _TonalCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          '$avgScore',
                          style: _t(32, w: FontWeight.w600, ls: -1, h: 1.1),
                        ),
                        const SizedBox(width: 2),
                        Text('%', style: _t(15, w: FontWeight.w500, c: _accent)),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text('Ort. Uyum', style: _t(14.5, w: FontWeight.w500)),
                    const SizedBox(height: 2),
                    Text(
                      widget.isCompany
                          ? '${_savedItems.length} kişi kısa listede'
                          : '${_savedItems.length} ilana başvuruldu',
                      style: _t(11.5, c: _textMuted),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Text(
                  widget.isCompany
                      ? 'Doğrulanmış Profiller'
                      : 'Sana Uygun İlanlar',
                  style: _t(15, w: FontWeight.w500),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: _surfaceDeep,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${items.length}',
                    style: _t(11, w: FontWeight.w600, c: _textMuted),
                  ),
                ),
              ],
            ),
            Text('Detay için dokun', style: _t(11.5, c: _textMuted)),
          ],
        ),
        const SizedBox(height: 10),

        ...items.map((item) => _buildModernCard(item)),
      ],
    );
  }

  Widget _buildModernCard(MatchProfileItem item) {
    final score = item.totalScore;
    final scoreCol = _scoreColor(score);
    final initials = item.name
        .split(' ')
        .map((e) => e.isNotEmpty ? e[0] : '')
        .take(2)
        .join();

    final String actionText = widget.isCompany
        ? (item.shortlisted ? 'Listede' : 'Kaydet')
        : (item.shortlisted ? 'Başvuruldu' : 'Başvur');

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onTap: () => _openTruthMatrixSheet(item),
        child: _TonalCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: const BoxDecoration(
                      color: Color(0xFF23262E),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(initials, style: _t(13, w: FontWeight.w600)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          style: _t(15.5, w: FontWeight.w500, ls: -0.2),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.isCompany
                              ? item.role
                              : '${item.role} • ${item.location}',
                          style: _t(12, c: _textMuted),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: scoreCol.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '%$score',
                      style: _t(12.5, w: FontWeight.w600, c: scoreCol),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: _surfaceDeep,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${item.matchedCriteria}/${item.totalCriteria} Kriter Eşleşti',
                      style: _t(11.5, w: FontWeight.w500, c: _textMuted),
                    ),
                    _buildSegmentedBar(score),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: item.topStack
                          .take(3)
                          .map(
                            (tech) => Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 9, vertical: 4),
                              decoration: BoxDecoration(
                                color: _surfaceChip,
                                borderRadius: BorderRadius.circular(7),
                              ),
                              child: Text(
                                tech,
                                style: _t(11,
                                    w: FontWeight.w500, c: Colors.white70),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () =>
                        widget.isCompany ? _toggleSaved(item) : _apply(item),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: item.shortlisted
                            ? Colors.white
                            : const Color(0xFF23262E),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        actionText,
                        style: _t(
                          12,
                          w: FontWeight.w600,
                          c: item.shortlisted
                              ? const Color(0xFF0A0B0E)
                              : _text,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =========================================================================
  // SEKME 2: KISA LİSTE / BAŞVURULAR + TAKVİM + MÜLAKAT DAVETLERİ
  // =========================================================================
  Widget _buildSavedTab() {
    final list = _savedItems;
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 108),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              widget.isCompany
                  ? 'Kısa Liste & Davetler'
                  : 'Başvurular & Davetler',
              style: _t(24, w: FontWeight.w600, ls: -0.5),
            ),
            IconButton(
              onPressed: _isLoadingInvites ? null : _loadInvites,
              icon: _isLoadingInvites
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: _accent,
                      ),
                    )
                  : const Icon(Icons.refresh_rounded, color: Colors.white70),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          widget.isCompany
              ? '${_invites.length} aktif mülakat daveti • ${list.length} kısa liste'
              : '${_invites.length} gelen mülakat daveti • ${list.length} başvuru',
          style: _t(12.5, c: _textMuted),
        ),
        const SizedBox(height: 16),

        CalendarDayCard(isCompany: widget.isCompany),
        const SizedBox(height: 18),

        if (_invites.isNotEmpty) ...[
          Text(
            widget.isCompany
                ? 'Gönderilen Mülakat Davetleri'
                : 'Gelen Mülakat Davetleri (Gün/Saat Seçin)',
            style: _t(14.5, w: FontWeight.w500),
          ),
          const SizedBox(height: 10),
          ..._invites.map((invite) => _buildInviteCard(invite)),
          const SizedBox(height: 18),
        ],

        Text(
          widget.isCompany ? 'Kısa Listedeki Adaylar' : 'Başvurduğum İlanlar',
          style: _t(14.5, w: FontWeight.w500),
        ),
        const SizedBox(height: 10),

        if (list.isEmpty)
          _TonalCard(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: Text(
                widget.isCompany
                    ? 'Henüz aday kaydetmediniz.'
                    : 'Henüz bir ilana başvurmadınız.',
                style: _t(13, c: _textMuted),
              ),
            ),
          )
        else
          ...list.map((item) => _buildModernCard(item)),
      ],
    );
  }

  Widget _buildInviteCard(InterviewInvite invite) {
    final bool isConfirmed = invite.selectedSlot != null;
    final Color statusColor = isConfirmed ? _cGreen : _accent;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: _TonalCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.isCompany
                            ? invite.candidateName
                            : invite.companyName,
                        style: _t(15, w: FontWeight.w600),
                      ),
                      const SizedBox(height: 2),
                      Text(invite.roleTitle, style: _t(12, c: _textMuted)),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    isConfirmed ? 'Onaylandı' : 'Saat Bekliyor',
                    style: _t(11, w: FontWeight.w600, c: statusColor),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (isConfirmed)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _surfaceDeep,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.event_available_rounded,
                        color: _cGreen, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Mülakat Tarihi: ${invite.selectedSlot}',
                        style: _t(12.5, w: FontWeight.w500),
                      ),
                    ),
                  ],
                ),
              )
            else if (widget.isCompany)
              Text(
                'Adayın uygun gün ve saati seçmesi bekleniyor...',
                style: _t(12, c: _textMuted),
              )
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Size uygun mülakat saatini seçin:',
                    style: _t(12, c: _textMuted),
                  ),
                  const SizedBox(height: 8),
                  ...invite.availableSlots.map((slot) {
                    return GestureDetector(
                      onTap: () async {
                        final ok =
                            await ApiService.selectInviteSlot(invite.id, slot);
                        if (!mounted) return;
                        if (ok) {
                          setState(() => invite.selectedSlot = slot);
                          _showActionSnackBar(
                            '${invite.companyName} mülakatı ($slot) onaylandı!',
                          );
                        } else {
                          _showActionSnackBar(
                            'Saat güncellenemedi, sunucuyu kontrol edin.',
                          );
                        }
                      },
                      child: Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: _surfaceDeep,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(slot, style: _t(12.5)),
                            Text('Seç →',
                                style: _t(11.5, w: FontWeight.w600, c: _accent)),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
          ],
        ),
      ),
    );
  }

  // =========================================================================
  // SEKME 3: ANALİZ / PROFİL ÖZETİ
  // =========================================================================
  Widget _buildStatsTab() {
    final avgScore = _sourceList.isEmpty
        ? 0
        : (_sourceList.map((e) => e.totalScore).reduce((a, b) => a + b) /
                _sourceList.length)
            .round();

    final allClaims = _sourceList.expand((e) => e.claims).toList();
    final totalClaims = allClaims.isEmpty ? 1 : allClaims.length;
    final verifiedCount =
        allClaims.where((c) => c.state == VerificationState.verified).length;
    final partialCount =
        allClaims.where((c) => c.state == VerificationState.partial).length;
    final noEvidenceCount =
        allClaims.where((c) => c.state == VerificationState.noEvidence).length;
    final unverifiableCount = allClaims
        .where((c) => c.state == VerificationState.unverifiable)
        .length;

    final Map<String, int> techCounts = {};
    for (final item in _sourceList) {
      for (final tech in item.topStack) {
        techCounts[tech] = (techCounts[tech] ?? 0) + 1;
      }
    }
    final topTechs = techCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 108),
      children: [
        Text(
          widget.isCompany ? 'Havuz Analizi' : 'Profil Özeti',
          style: _t(26, w: FontWeight.w600, ls: -0.6),
        ),
        const SizedBox(height: 4),
        Text(
          'Deterministik SBOM & GitHub doğrulama özeti',
          style: _t(12.5, c: _textMuted),
        ),
        const SizedBox(height: 18),

        _statRowCard(
          widget.isCompany ? 'Taranan Toplam Aday' : 'Eşleşen Açık İlan',
          '${_sourceList.length}',
          'GitHub Public API',
        ),
        _statRowCard(
          widget.isCompany ? 'Kısa Listeye Alınan' : 'Aktif Başvurularım',
          '${_savedItems.length}',
          widget.isCompany ? 'Mülakata hazır' : 'İncelemede',
        ),
        _statRowCard('Ortalama Kanıt Uyumu', '%$avgScore', 'Ağırlıklı skor'),
        const SizedBox(height: 4),

        _TonalCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('4 Durumlu Kanıt Dağılımı',
                  style: _t(15, w: FontWeight.w600)),
              const SizedBox(height: 4),
              Text(
                'Toplam ${allClaims.length} CV / ilan kriteri incelendi',
                style: _t(12, c: _textMuted),
              ),
              const SizedBox(height: 16),
              _buildDistributionBar(
                  'Doğrulandı', verifiedCount, totalClaims, _cGreen),
              const SizedBox(height: 12),
              _buildDistributionBar(
                  'Kısmen Doğrulandı', partialCount, totalClaims, _cAmber),
              const SizedBox(height: 12),
              _buildDistributionBar(
                  'Public Kanıt Yok', noEvidenceCount, totalClaims, _cRed),
              const SizedBox(height: 12),
              _buildDistributionBar('Doğrulanamaz (Private/Nicel)',
                  unverifiableCount, totalClaims, _textMuted),
            ],
          ),
        ),
        const SizedBox(height: 12),

        _TonalCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('En Çok Eşleşen Teknolojiler',
                  style: _t(15, w: FontWeight.w600)),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: topTechs.take(6).map((entry) {
                  return Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: _surfaceDeep,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(entry.key, style: _t(12.5, w: FontWeight.w500)),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: _accent.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '${entry.value}',
                            style: _t(11, w: FontWeight.w600, c: _accent),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        _TonalCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Son Canlı Taramalar', style: _t(15, w: FontWeight.w600)),
                  GestureDetector(
                    onTap: _isLoadingHistory ? null : _loadAnalysisHistory,
                    child: _isLoadingHistory
                        ? SizedBox(
                            width: 15,
                            height: 15,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: _accent,
                            ),
                          )
                        : const Icon(Icons.refresh_rounded,
                            size: 18, color: _textMuted),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'SQL Server • AnalysisJobs geçmişi',
                style: _t(12, c: _textMuted),
              ),
              const SizedBox(height: 14),
              if (_analysisHistory.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _surfaceDeep,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Henüz canlı tarama yapılmadı. Sağ üstten "+ Canlı Tara" ile başlatabilirsin.',
                    style: _t(12, c: _textMuted),
                  ),
                )
              else
                ..._analysisHistory.take(5).map((job) {
                  final status = job['status']?.toString() ?? 'Done';
                  final isDone = status.toLowerCase() == 'done';
                  final isFailed = status.toLowerCase() == 'failed';
                  final statusColor =
                      isDone ? _cGreen : (isFailed ? _cRed : _cAmber);

                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: _surfaceDeep,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isDone
                              ? Icons.check_circle_rounded
                              : (isFailed
                                  ? Icons.error_outline_rounded
                                  : Icons.hourglass_top_rounded),
                          size: 17,
                          color: statusColor,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '@${job['gitHubUsername'] ?? ''}',
                                style: _t(13, w: FontWeight.w600),
                              ),
                              if (job['errorMessage'] != null)
                                Text(
                                  job['errorMessage'].toString(),
                                  style: _t(11, c: _cRed),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            status,
                            style: _t(11, w: FontWeight.w600, c: statusColor),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDistributionBar(String label, int count, int total, Color color) {
    final ratio = count / total;
    final pct = (ratio * 100).round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: _t(12.5, c: Colors.white70)),
            Text('$count (%$pct)', style: _t(12, w: FontWeight.w600, c: color)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 6,
            backgroundColor: _surfaceDeep,
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ],
    );
  }

  Widget _statRowCard(String title, String value, String sub) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: _TonalCard(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: _t(14.5, w: FontWeight.w500)),
                const SizedBox(height: 2),
                Text(sub, style: _t(12, c: _textMuted)),
              ],
            ),
            Text(value, style: _t(24, w: FontWeight.w600, ls: -0.6)),
          ],
        ),
      ),
    );
  }

  // =========================================================================
  // YÜZEN ALT NAVİGASYON BARI
  // =========================================================================
  Widget _buildFloatingNavBar() {
    final navItems = [
      (
        widget.isCompany ? Icons.grid_view_rounded : Icons.work_outline_rounded,
        widget.isCompany ? 'Keşfet' : 'İlanlar'
      ),
      (
        widget.isCompany ? Icons.favorite_rounded : Icons.send_rounded,
        widget.isCompany ? 'Kısa Liste' : 'Başvurular'
      ),
      (Icons.bar_chart_rounded, 'Analiz'),
      (Icons.person_rounded, 'Profil'),
    ];

    return Positioned(
      left: 16,
      right: 16,
      bottom: 16,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Container(
            height: 60,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              color: const Color(0xD90A0B0E),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0x14FFFFFF)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x88000000),
                  blurRadius: 24,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(navItems.length, (i) {
                final active = _navIndex == i;
                return GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _navIndex = i);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    padding: EdgeInsets.symmetric(
                      horizontal: active ? 15 : 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: active ? Colors.white : Colors.transparent,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          navItems[i].$1,
                          size: 19,
                          color:
                              active ? const Color(0xFF0A0B0E) : _textMuted,
                        ),
                        if (active) ...[
                          const SizedBox(width: 6),
                          Text(
                            navItems[i].$2,
                            style: _t(12.5,
                                w: FontWeight.w600,
                                c: const Color(0xFF0A0B0E)),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWindows = !kIsWeb && Platform.isWindows;
    final size = MediaQuery.sizeOf(context);
    final isMobile = size.width <= 500;
    final radius = isMobile ? 0.0 : 38.0;

    final phoneFrame = Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border: isMobile
            ? null
            : Border.all(color: const Color(0x22FFFFFF), width: 1),
        boxShadow: isMobile
            ? null
            : const [
                BoxShadow(
                  color: Color(0x88000000),
                  blurRadius: 48,
                  offset: Offset(0, 22),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(
          children: [
            if (!isWindows) ...[
              const Positioned.fill(
                child: _SmokyGlassBackdrop(),
              ),
              Positioned.fill(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                  child: Container(
                    color: const Color(0x451D1D1F),
                  ),
                ),
              ),
            ] else
              Positioned.fill(
                child: Container(
                  color: const Color(0x33121214),
                ),
              ),
            IndexedStack(
              index: _navIndex,
              children: [
                _buildDiscoveryTab(),
                _buildSavedTab(),
                _buildStatsTab(),
                ProfileTab(
                  isCompany: widget.isCompany,
                  onLogout: _logout,
                  onOpenLiveScan: _openLiveScanSheet,
                ),
              ],
            ),
            _buildFloatingNavBar(),
          ],
        ),
      ),
    );

    return Scaffold(
      backgroundColor: isWindows ? Colors.transparent : _bg,
      body: SafeArea(
        child: isMobile
            ? phoneFrame
            : Center(
                child: SizedBox(
                  width: size.width * 0.82,
                  height: size.height * 0.82,
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: SizedBox(
                      width: 404,
                      height: 852,
                      child: phoneFrame,
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

class _TonalCard extends StatelessWidget {
  const _TonalCard({
    required this.child,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: _surfaceCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x14FFFFFF), width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _SmokyGlassBackdrop extends StatefulWidget {
  const _SmokyGlassBackdrop();

  @override
  State<_SmokyGlassBackdrop> createState() => _SmokyGlassBackdropState();
}

class _SmokyGlassBackdropState extends State<_SmokyGlassBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          final t = Curves.easeInOut.transform(_ctrl.value);
          return CustomPaint(
            painter: _SmokyPainter(t),
            size: Size.infinite,
          );
        },
      ),
    );
  }
}

class _SmokyPainter extends CustomPainter {
  _SmokyPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Offset.zero & size;

    canvas.drawRect(rect, Paint()..color = const Color(0xFF1A1A1C));

    _blob(
      canvas,
      Offset(w * (0.78 - 0.16 * t), h * (0.20 + 0.10 * t)),
      w * 0.95,
      const Color(0xFF6B6763),
      0.55,
    );

    _blob(
      canvas,
      Offset(w * (0.55 + 0.22 * t), h * (0.68 - 0.12 * t)),
      w * 0.90,
      const Color(0xFF575552),
      0.42,
    );

    _blob(
      canvas,
      Offset(w * 0.12, h * (0.45 + 0.08 * t)),
      w * 0.85,
      const Color(0xFF09090B),
      0.82,
    );
  }

  void _blob(Canvas canvas, Offset c, double r, Color color, double alpha) {
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: alpha),
            color.withValues(alpha: alpha * 0.35),
            color.withValues(alpha: 0),
          ],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
  }

  @override
  bool shouldRepaint(_SmokyPainter old) => old.t != t;
}