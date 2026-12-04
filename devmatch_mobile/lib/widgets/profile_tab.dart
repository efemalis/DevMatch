import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../theme/app_theme.dart';

const Color _cardBg = Color(0x45090B0F);
const Color _deepBg = Color(0x3D050608);
const Color _cardBorder = Color(0x14FFFFFF);

const Color _hrAccent = Color(0xFFFF4D6D);
const Color _devAccent = Color(0xFF22C55E);

class ProfileTab extends StatefulWidget {
  final bool isCompany;
  final VoidCallback onLogout;
  final VoidCallback onOpenLiveScan;

  const ProfileTab({
    super.key,
    required this.isCompany,
    required this.onLogout,
    required this.onOpenLiveScan,
  });

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  int _subTab = 0;

  late String _fullName;
  late String _email;
  late String _handleOrWeb;
  late String _title;
  String _location = 'İstanbul, TR';
  late String _bio;

  late List<String> _skills;
  int _totalScore = 0;
  int _activeJobsCount = 0;
  int _shortlistCount = 0;
  List<dynamic> _myJobs = [];

  Color get _accent => widget.isCompany ? _hrAccent : _devAccent;
  String? get _activeUserId => ApiService.currentUser?['id']?.toString();

  @override
  void initState() {
    super.initState();
    _applyUserData(ApiService.currentUser);
    _syncProfileFromServer();
    if (widget.isCompany) _loadMyJobs();
  }

  void _applyUserData(Map<String, dynamic>? user) {
    _totalScore = (user?['totalScore'] as num?)?.toInt() ?? 0;
    _activeJobsCount = (user?['activeJobsCount'] as num?)?.toInt() ?? 0;
    _shortlistCount = (user?['shortlistCount'] as num?)?.toInt() ?? 0;

    final rawStack = user?['topStack'];
    final List<String> serverStack = rawStack is List
        ? rawStack.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
        : [];

    if (widget.isCompany) {
      _fullName = user?['fullName']?.toString().isNotEmpty == true
          ? user!['fullName'].toString()
          : 'DevMatch Kurumsal İK';
      _email = user?['email']?.toString().isNotEmpty == true
          ? user!['email'].toString()
          : 'ik@devmatch.io';
      _handleOrWeb = user?['gitHubUsername']?.toString().isNotEmpty == true
          ? user!['gitHubUsername'].toString()
          : 'devmatch.io';
      _title = user?['roleTitle']?.toString().isNotEmpty == true
          ? user!['roleTitle'].toString()
          : 'Teknik İşe Alım & İK Yönetimi';
      _location = user?['location']?.toString().isNotEmpty == true
          ? user!['location'].toString()
          : 'İstanbul, TR';
      _bio = user?['summary']?.toString().isNotEmpty == true
          ? user!['summary'].toString()
          : 'GitHub kanıt matrisi ile doğrulanmış yazılım mühendislerini keşfediyor ve hızlı teknik mülakat süreçleri yürütüyoruz.';
      _skills = serverStack.isNotEmpty
          ? serverStack
          : [
              '.NET 8 / C#',
              'Flutter & Dart',
              'SQL Server',
              'PostgreSQL',
              'Docker',
              'Microservices',
            ];
    } else {
      _fullName = user?['fullName']?.toString().isNotEmpty == true
          ? user!['fullName'].toString()
          : 'Ali Efe Malış';
      _email = user?['email']?.toString().isNotEmpty == true
          ? user!['email'].toString()
          : 'efemalis@devmatch.io';
      _handleOrWeb = user?['gitHubUsername']?.toString().isNotEmpty == true
          ? user!['gitHubUsername'].toString()
          : 'efemalis';
      _title = user?['roleTitle']?.toString().isNotEmpty == true
          ? user!['roleTitle'].toString()
          : 'Full-Stack Software Engineer';
      _location = user?['location']?.toString().isNotEmpty == true
          ? user!['location'].toString()
          : 'İstanbul, TR';
      _bio = user?['summary']?.toString().isNotEmpty == true
          ? user!['summary'].toString()
          : 'ASP.NET Core, Flutter ve SQL Server ile uçtan uca ölçeklenebilir uygulamalar geliştiriyorum. Temiz mimari ve doğrulanabilir kod üretimine odaklanıyorum.';
      _skills = serverStack.isNotEmpty
          ? serverStack
          : [
              'C# / .NET 8',
              'Flutter & Dart',
              'SQL Server',
              'TypeScript',
              'Next.js',
              'Docker',
            ];
    }
  }

  Future<void> _syncProfileFromServer() async {
    final userId = _activeUserId;
    if (userId == null || userId.isEmpty) return;

    final data = await ApiService.getProfile(userId);
    if (!mounted || data == null) return;
    setState(() => _applyUserData(data));
  }

  Future<void> _loadMyJobs() async {
    final jobs = await ApiService.getMyJobs();
    if (!mounted) return;
    setState(() {
      _myJobs = jobs;
      _activeJobsCount = jobs.length;
    });
  }

  Future<(bool, String)> _persistProfile() async {
    final userId = _activeUserId;
    if (userId == null || userId.isEmpty) {
      return (true, 'Demo modunda yerel olarak güncellendi.');
    }

    return ApiService.updateProfile(
      userId: userId,
      fullName: _fullName,
      roleTitle: _title,
      location: _location,
      gitHubUsername: _handleOrWeb,
      summary: _bio,
      topStack: _skills,
    );
  }

  Future<void> _handleLogout() async {
    await ApiService.logout();
    widget.onLogout();
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_rounded,
              color: isError ? AppTheme.accentRed : _accent,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                msg,
                style: const TextStyle(color: Colors.white, fontSize: 13),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xF2121418),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: _cardBorder),
        ),
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 95),
      ),
    );
  }

  void _openEditProfileSheet() {
    final nameCtrl = TextEditingController(text: _fullName);
    final titleCtrl = TextEditingController(text: _title);
    final handleCtrl = TextEditingController(text: _handleOrWeb);
    final locationCtrl = TextEditingController(text: _location);
    final bioCtrl = TextEditingController(text: _bio);
    bool isSaving = false;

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
                filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
                child: Container(
                  color: const Color(0xE81C1E24),
                  padding: EdgeInsets.fromLTRB(
                    22,
                    16,
                    22,
                    MediaQuery.of(sheetCtx).viewInsets.bottom + 24,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sheetHandle(),
                      Text(
                        widget.isCompany
                            ? 'Şirket Profilini Düzenle'
                            : 'CV & Profil Bilgilerini Düzenle',
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 16),
                      _sheetInput(nameCtrl,
                          widget.isCompany ? 'Şirket / Ekip Adı' : 'Ad Soyad'),
                      const SizedBox(height: 10),
                      _sheetInput(
                          titleCtrl,
                          widget.isCompany
                              ? 'Departman / Alan'
                              : 'Unvan / Pozisyon'),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _sheetInput(handleCtrl,
                                widget.isCompany ? 'Web Sitesi' : 'GitHub'),
                          ),
                          const SizedBox(width: 10),
                          Expanded(child: _sheetInput(locationCtrl, 'Konum')),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _sheetInput(
                        bioCtrl,
                        widget.isCompany
                            ? 'Şirket Hakkında'
                            : 'Hakkımda (CV Özeti)',
                        maxLines: 3,
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: isSaving
                              ? null
                              : () async {
                                  setSheetState(() => isSaving = true);
                                  setState(() {
                                    _fullName = nameCtrl.text.trim();
                                    _title = titleCtrl.text.trim();
                                    _handleOrWeb = handleCtrl.text.trim();
                                    _location = locationCtrl.text.trim();
                                    _bio = bioCtrl.text.trim();
                                  });

                                  final (ok, msg) = await _persistProfile();
                                  if (!ctx.mounted) return;
                                  Navigator.of(ctx).pop();
                                  _showSnack(
                                    ok
                                        ? (widget.isCompany
                                            ? 'Şirket bilgileri kaydedildi.'
                                            : 'Profil ve CV bilgileri kaydedildi.')
                                        : msg,
                                    isError: !ok,
                                  );
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.black,
                            shape: const StadiumBorder(),
                          ),
                          child: isSaving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.black,
                                  ),
                                )
                              : const Text(
                                  'Değişiklikleri Kaydet',
                                  style: TextStyle(fontWeight: FontWeight.w700),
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

  void _openAddSkillSheet() {
    final skillCtrl = TextEditingController();
    bool isSaving = false;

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
                filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
                child: Container(
                  color: const Color(0xE81C1E24),
                  padding: EdgeInsets.fromLTRB(
                    22,
                    16,
                    22,
                    MediaQuery.of(sheetCtx).viewInsets.bottom + 24,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sheetHandle(),
                      Text(
                        widget.isCompany
                            ? 'Aranan Teknoloji Kriteri Ekle'
                            : 'Yeni Teknoloji / Yetenek Ekle',
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 14),
                      _sheetInput(skillCtrl, 'Örn: PostgreSQL, Redis, Go...'),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: ElevatedButton(
                          onPressed: isSaving
                              ? null
                              : () async {
                                  final val = skillCtrl.text.trim();
                                  if (val.isEmpty || _skills.contains(val)) {
                                    return;
                                  }
                                  setSheetState(() => isSaving = true);
                                  setState(() => _skills.add(val));

                                  final (ok, msg) = await _persistProfile();
                                  if (!ctx.mounted) return;
                                  Navigator.of(ctx).pop();
                                  _showSnack(
                                    ok ? '$val kaydedildi.' : msg,
                                    isError: !ok,
                                  );
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.black,
                            shape: const StadiumBorder(),
                          ),
                          child: isSaving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.black,
                                  ),
                                )
                              : const Text(
                                  'Ekle',
                                  style: TextStyle(fontWeight: FontWeight.w700),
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

  void _openChangePasswordSheet() {
    final oldCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    bool obscure = true;
    bool isSaving = false;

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
                filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
                child: Container(
                  color: const Color(0xE81C1E24),
                  padding: EdgeInsets.fromLTRB(
                    22,
                    16,
                    22,
                    MediaQuery.of(sheetCtx).viewInsets.bottom + 24,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sheetHandle(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Şifre Değiştir',
                            style: TextStyle(
                                fontSize: 18, fontWeight: FontWeight.w700),
                          ),
                          IconButton(
                            onPressed: () =>
                                setSheetState(() => obscure = !obscure),
                            icon: Icon(
                              obscure
                                  ? Icons.visibility_off_rounded
                                  : Icons.visibility_rounded,
                              size: 19,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _sheetInput(oldCtrl, 'Mevcut Şifre', obscure: obscure),
                      const SizedBox(height: 10),
                      _sheetInput(newCtrl, 'Yeni Şifre (en az 6 karakter)',
                          obscure: obscure),
                      const SizedBox(height: 10),
                      _sheetInput(confirmCtrl, 'Yeni Şifre (Tekrar)',
                          obscure: obscure),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: isSaving
                              ? null
                              : () async {
                                  if (newCtrl.text.length < 6) {
                                    _showSnack(
                                        'Yeni şifre en az 6 karakter olmalı.',
                                        isError: true);
                                    return;
                                  }
                                  if (newCtrl.text != confirmCtrl.text) {
                                    _showSnack('Yeni şifreler eşleşmiyor.',
                                        isError: true);
                                    return;
                                  }
                                  final uid = _activeUserId;
                                  if (uid == null || uid.isEmpty) {
                                    Navigator.of(ctx).pop();
                                    _showSnack(
                                        'Demo modunda şifre değiştirilemez.',
                                        isError: true);
                                    return;
                                  }
                                  setSheetState(() => isSaving = true);
                                  final (ok, msg) =
                                      await ApiService.changePassword(
                                    userId: uid,
                                    oldPassword: oldCtrl.text,
                                    newPassword: newCtrl.text,
                                  );
                                  if (!ctx.mounted) return;
                                  setSheetState(() => isSaving = false);
                                  if (ok) Navigator.of(ctx).pop();
                                  _showSnack(msg, isError: !ok);
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.black,
                            shape: const StadiumBorder(),
                          ),
                          child: isSaving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.black,
                                  ),
                                )
                              : const Text(
                                  'Şifreyi Güncelle',
                                  style: TextStyle(fontWeight: FontWeight.w700),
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

  Widget _sheetHandle() {
    return Center(
      child: Container(
        width: 40,
        height: 4,
        margin: const EdgeInsets.only(bottom: 18),
        decoration: BoxDecoration(
          color: Colors.white24,
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  Widget _sheetInput(
    TextEditingController ctrl,
    String label, {
    int maxLines = 1,
    bool obscure = false,
  }) {
    return TextField(
      controller: ctrl,
      maxLines: maxLines,
      obscureText: obscure,
      style: const TextStyle(color: Colors.white, fontSize: 13.5),
      decoration: InputDecoration(
        labelText: label,
        labelStyle:
            const TextStyle(color: AppTheme.textSecondary, fontSize: 12.5),
        filled: true,
        fillColor: _deepBg,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _cardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _cardBorder),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final initials = _fullName
        .split(' ')
        .where((e) => e.isNotEmpty)
        .map((e) => e[0])
        .take(2)
        .join()
        .toUpperCase();

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 112),
      children: [
        // 1. ÜST BAR
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: _accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _accent.withValues(alpha: 0.32)),
              ),
              child: Text(
                widget.isCompany ? 'PRO İK' : 'VERIFIED',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  color: _accent,
                ),
              ),
            ),
            Text(
              widget.isCompany ? 'KURUMSAL' : 'PROFİL',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                letterSpacing: 2.0,
                color: Colors.white,
              ),
            ),
            GestureDetector(
              onTap: _openChangePasswordSheet,
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: _cardBg,
                  shape: BoxShape.circle,
                  border: Border.all(color: _cardBorder),
                ),
                child: const Icon(Icons.settings_outlined,
                    size: 18, color: Colors.white70),
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),

        // 2. AVATAR + AD SOYAD / ŞİRKET ADI + EDIT
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Stack(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: _cardBg,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _accent.withValues(alpha: 0.75),
                      width: 2,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    initials,
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
                Positioned(
                  right: 2,
                  bottom: 2,
                  child: Container(
                    width: 15,
                    height: 15,
                    decoration: BoxDecoration(
                      color: AppTheme.accentGreen,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.black, width: 2.2),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _fullName,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    widget.isCompany
                        ? '$_handleOrWeb • $_location'
                        : '@$_handleOrWeb • $_location',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            GestureDetector(
              onTap: _openEditProfileSheet,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                decoration: BoxDecoration(
                  color: _cardBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _cardBorder),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.edit_outlined, size: 14, color: Colors.white),
                    SizedBox(width: 6),
                    Text(
                      'DÜZENLE',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.7,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Üyelik & Unvan İnce Şeridi
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: _cardBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _cardBorder),
          ),
          child: Row(
            children: [
              Icon(
                widget.isCompany
                    ? Icons.business_center_rounded
                    : Icons.verified_rounded,
                size: 16,
                color: _accent,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _title,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: Colors.white70,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                widget.isCompany ? 'Kurumsal' : 'Kasım 2026',
                style:
                    const TextStyle(fontSize: 11.5, color: AppTheme.textMuted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 3. 2'Lİ BENTO KARTLAR
        Row(
          children: [
            Expanded(
              child: Container(
                height: 152,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _cardBg,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: _cardBorder),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _accent.withValues(alpha: 0.14),
                        border: Border.all(
                          color: _accent.withValues(alpha: 0.55),
                          width: 1.5,
                        ),
                      ),
                      child: Icon(
                        widget.isCompany
                            ? Icons.work_outline_rounded
                            : Icons.terminal_rounded,
                        color: _accent,
                        size: 25,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      widget.isCompany
                          ? '$_activeJobsCount AKTİF İLAN'
                          : 'LEVEL 4 DEV',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      widget.isCompany
                          ? '$_shortlistCount Kısa Liste'
                          : '${_skills.length} Doğrulanmış Stack',
                      style: const TextStyle(
                          fontSize: 11.5, color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GestureDetector(
                onTap: widget.onOpenLiveScan,
                child: Container(
                  height: 152,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _cardBg,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: _cardBorder),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color:
                                  AppTheme.accentGreen.withValues(alpha: 0.24),
                              blurRadius: 16,
                              spreadRadius: 1,
                            ),
                          ],
                          border: Border.all(
                            color: AppTheme.accentGreen,
                            width: 2.2,
                          ),
                          color: _deepBg,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          _totalScore > 0
                              ? '%$_totalScore'
                              : (widget.isCompany ? '%86' : '%88'),
                          style: const TextStyle(
                            fontSize: 17.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        widget.isCompany ? 'HAVUZ UYUMU' : 'KANIT SKORU',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        widget.isCompany
                            ? 'Ort. Aday Skoru'
                            : 'Top %12 dilimde',
                        style: const TextStyle(
                            fontSize: 11.5, color: AppTheme.accentGreen),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // 4. TAM GENİŞLİKTE AKSİYON BARI
        GestureDetector(
          onTap: widget.onOpenLiveScan,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  _accent.withValues(alpha: 0.22),
                  _cardBg,
                ],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _accent.withValues(alpha: 0.38)),
            ),
            child: Row(
              children: [
                Icon(Icons.radar_rounded, color: _accent, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.isCompany
                        ? 'HIZLI ADAY DOĞRULAMA (GITHUB + CV)'
                        : 'CANLI GITHUB + CV TARAMASI',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: Colors.white,
                    ),
                  ),
                ),
                const Icon(Icons.chevron_right_rounded,
                    color: Colors.white70, size: 20),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // 5. BİYOGRAFİ + 2x2 BİLGİ IZGARASI
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _cardBg,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: _deepBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _cardBorder),
                ),
                child: Text(
                  _bio,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: Colors.white70,
                    height: 1.45,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _miniPill(
                      widget.isCompany
                          ? Icons.language_rounded
                          : Icons.code_rounded,
                      widget.isCompany ? _handleOrWeb : '@$_handleOrWeb',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _miniPill(Icons.mail_outline_rounded, _email),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _miniPill(Icons.location_on_outlined, _location),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: GestureDetector(
                      onTap: _openAddSkillSheet,
                      child: Container(
                        height: 38,
                        decoration: BoxDecoration(
                          color: _deepBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: _cardBorder),
                        ),
                        alignment: Alignment.center,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_rounded, size: 16, color: _accent),
                            const SizedBox(width: 4),
                            Text(
                              widget.isCompany ? 'Kriter Ekle' : 'Yetenek Ekle',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: _accent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 6. ALT SEKME SEÇİCİ
        Row(
          children: [
            _subTabChip(widget.isCompany ? 'Açık İlanlar' : 'Dijital CV', 0),
            const SizedBox(width: 8),
            _subTabChip(widget.isCompany ? 'Aranan Stack' : 'Yetenekler', 1),
            const SizedBox(width: 8),
            _subTabChip('Hesap & Şifre', 2),
          ],
        ),
        const SizedBox(height: 12),

        if (_subTab == 0)
          widget.isCompany ? _buildCompanyJobsSection() : _buildCvSection(),
        if (_subTab == 1) _buildSkillsSection(),
        if (_subTab == 2) _buildSecuritySection(),
      ],
    );
  }

  Widget _miniPill(IconData icon, String text) {
    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 11),
      decoration: BoxDecoration(
        color: _deepBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _cardBorder),
      ),
      child: Row(
        children: [
          Icon(icon, size: 14, color: AppTheme.textSecondary),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 11.5, color: Colors.white70),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _subTabChip(String label, int index) {
    final active = _subTab == index;
    return GestureDetector(
      onTap: () => setState(() => _subTab = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: active ? Colors.white : _cardBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: active ? Colors.white : _cardBorder,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            color: active ? Colors.black : AppTheme.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildCompanyJobsSection() {
    if (_myJobs.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: _cardBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _cardBorder),
        ),
        child: const Center(
          child: Text(
            'Henüz yayınlanmış aktif ilanınız yok.',
            style: TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _cardBorder),
      ),
      child: Column(
        children: List.generate(_myJobs.length, (index) {
          final job = _myJobs[index];
          final jobId = job['id'].toString();
          final stack = (job['requiredStack'] as List<dynamic>? ?? [])
              .map((e) => e.toString())
              .join(', ');

          return Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _timelineRow(
                      role: job['title']?.toString() ?? '',
                      org: job['location']?.toString() ?? 'Hibrit',
                      period: 'Aktif',
                      detail: stack.isNotEmpty
                          ? stack
                          : (job['summary']?.toString() ?? ''),
                    ),
                  ),
                  IconButton(
                    tooltip: 'İlanı Kapat',
                    onPressed: () async {
                      final ok = await ApiService.deleteJob(jobId);
                      if (!mounted) return;
                      if (ok) {
                        setState(() {
                          _myJobs.removeAt(index);
                          _activeJobsCount = _myJobs.length;
                        });
                        _showSnack('İlan kapatıldı.');
                      } else {
                        _showSnack('İlan silinemedi.', isError: true);
                      }
                    },
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      size: 19,
                      color: AppTheme.accentRed,
                    ),
                  ),
                ],
              ),
              if (index < _myJobs.length - 1)
                const Divider(color: _cardBorder, height: 22),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildCvSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _cardBorder),
      ),
      child: Column(
        children: [
          _timelineRow(
            role: 'Software Engineering Intern',
            org: 'Turkish Ground Services (TGS)',
            period: '2026 Yaz',
            detail: 'C# Windows Forms ve MSSQL ile operasyon uygulaması.',
          ),
          const Divider(color: _cardBorder, height: 22),
          _timelineRow(
            role: 'Bilgisayar Mühendisliği (Lisans)',
            org: 'İstanbul Beykent Üniversitesi',
            period: '2023 – 2027',
            detail: '4. Sınıf • Tam yığın yazılım & mobil uygulama projeleri.',
          ),
        ],
      ),
    );
  }

  Widget _buildSkillsSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _cardBorder),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: _skills.map((skill) {
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: _deepBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _accent.withValues(alpha: 0.35)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.verified_rounded, size: 13, color: _accent),
                const SizedBox(width: 6),
                Text(
                  skill,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSecuritySection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _cardBorder),
      ),
      child: Column(
        children: [
          _settingRow(
            icon: Icons.lock_reset_rounded,
            title: 'Şifre Değiştir',
            subtitle: 'Hesap güvenliğiniz için şifrenizi güncelleyin',
            onTap: _openChangePasswordSheet,
          ),
          const Divider(color: _cardBorder, height: 18),
          _settingRow(
            icon: Icons.person_outline_rounded,
            title: widget.isCompany
                ? 'Şirket Bilgilerini Düzenle'
                : 'CV Bilgilerini Düzenle',
            subtitle: widget.isCompany
                ? 'Şirket adı, departman, web ve açıklama'
                : 'Ad, unvan, GitHub ve biyografi',
            onTap: _openEditProfileSheet,
          ),
          const Divider(color: _cardBorder, height: 18),
          _settingRow(
            icon: Icons.logout_rounded,
            title: 'Çıkış Yap',
            subtitle: 'Oturumu sonlandır ve giriş ekranına dön',
            color: AppTheme.accentRed,
            onTap: _handleLogout,
          ),
        ],
      ),
    );
  }

  Widget _timelineRow({
    required String role,
    required String org,
    required String period,
    required String detail,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 4),
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: _accent,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      role,
                      style: const TextStyle(
                          fontSize: 13.5, fontWeight: FontWeight.w600),
                    ),
                  ),
                  Text(
                    period,
                    style: TextStyle(fontSize: 11, color: _accent),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                org,
                style: const TextStyle(
                    fontSize: 12, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 4),
              Text(
                detail,
                style: const TextStyle(fontSize: 12, color: Colors.white60),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _settingRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Color color = Colors.white,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 19, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                        fontSize: 11.5, color: AppTheme.textSecondary),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                size: 18, color: AppTheme.textMuted),
          ],
        ),
      ),
    );
  }
}