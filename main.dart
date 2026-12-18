import 'dart:async';
import 'dart:convert';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/app_data.dart';
import 'services/shield_channel.dart';

// ألوان هوية سكينة (زمردي داكن + ذهبي دافئ)
const Color kBgDeep = Color(0xFF051D16);
const Color kCard = Color(0xFF0B3126);
const Color kCardElevated = Color(0xFF104032);
const Color kGold = Color(0xFFD4AF37);
const Color kGoldLight = Color(0xFFE8C868);
const Color kBorderGold = Color(0x38D4AF37);
const Color kTextMain = Color(0xFFF4F7F5);
const Color kTextMuted = Color(0xFFA9C2B9);
const Color kEmeraldGlow = Color(0xFF10B981);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SakeenahApp());
}

class SakeenahApp extends StatelessWidget {
  const SakeenahApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'سكينة',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: kBgDeep,
        colorScheme: const ColorScheme.dark(
          primary: kGold,
          secondary: kEmeraldGlow,
          surface: kCard,
        ),
        useMaterial3: true,
        fontFamily: 'sans-serif',
      ),
      home: const HomeShell(),
    );
  }
}

class _SurahMeta {
  final int number;
  final String name;
  final int ayahs;
  final bool meccan;
  const _SurahMeta(this.number, this.name, this.ayahs, this.meccan);
}

const List<_SurahMeta> kQuickSurahs = [
  _SurahMeta(1, 'الفاتحة', 7, true),
  _SurahMeta(18, 'الكهف', 110, true),
  _SurahMeta(36, 'يس', 83, true),
  _SurahMeta(55, 'الرحمن', 78, false),
  _SurahMeta(56, 'الواقعة', 96, true),
  _SurahMeta(67, 'الملك', 30, true),
  _SurahMeta(87, 'الأعلى', 19, true),
  _SurahMeta(93, 'الضحى', 11, true),
  _SurahMeta(94, 'الشرح', 8, true),
  _SurahMeta(97, 'القدر', 5, true),
  _SurahMeta(103, 'العصر', 3, true),
  _SurahMeta(108, 'الكوثر', 3, true),
  _SurahMeta(109, 'الكافرون', 6, true),
  _SurahMeta(112, 'الإخلاص', 4, true),
  _SurahMeta(113, 'الفلق', 5, true),
  _SurahMeta(114, 'الناس', 6, true),
];

const Map<int, List<String>> kOfflineSurahs = {
  1: [
    'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
    'الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ',
    'الرَّحْمَٰنِ الرَّحِيمِ',
    'مَالِكِ يَوْمِ الدِّينِ',
    'إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ',
    'اهْدِنَا الصِّرَاطَ الْمُسْتَقِيمَ',
    'صِرَاطَ الَّذِينَ أَنْعَمْتَ عَلَيْهِمْ غَيْرِ الْمَغْضُوبِ عَلَيْهِمْ وَلَا الضَّالِّينَ',
  ],
  103: [
    'وَالْعَصْرِ',
    'إِنَّ الْإِنسَانَ لَفِي خُسْرٍ',
    'إِلَّا الَّذِينَ آمَنُوا وَعَمِلُوا الصَّالِحَاتِ وَتَوَاصَوْا بِالْحَقِّ وَتَوَاصَوْا بِالصَّبْرِ',
  ],
  112: [
    'قُلْ هُوَ اللَّهُ أَحَدٌ',
    'اللَّهُ الصَّمَدُ',
    'لَمْ يَلِدْ وَلَمْ يُولَدْ',
    'وَلَمْ يَكُن لَّهُ كُفُوًا أَحَدٌ',
  ],
  113: [
    'قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ',
    'مِن شَرِّ مَا خَلَقَ',
    'وَمِن شَرِّ غَاسِقٍ إِذَا وَقَبَ',
    'وَمِن شَرِّ النَّفَّاثَاتِ فِي الْعُقَدِ',
    'وَمِن شَرِّ حَاسِدٍ إِذَا حَسَدَ',
  ],
  114: [
    'قُلْ أَعُوذُ بِرَبِّ النَّاسِ',
    'مَلِكِ النَّاسِ',
    'إِلَٰهِ النَّاسِ',
    'مِن شَرِّ الْوَسْوَاسِ الْخَنَّاسِ',
    'الَّذِي يُوَسْوِسُ فِي صُدُورِ النَّاسِ',
    'مِنَ الْجِنَّةِ وَالنَّاسِ',
  ],
};

class _ShieldSampleItem {
  final String id;
  final String type; // 'scene', 'song', 'clean'
  final String title;
  final String source;
  final String reason;
  final String reminder;
  final List<Color> gradient;

  const _ShieldSampleItem({
    required this.id,
    required this.type,
    required this.title,
    required this.source,
    required this.reason,
    required this.reminder,
    required this.gradient,
  });
}

const List<_ShieldSampleItem> kShieldFeed = [
  _ShieldSampleItem(
    id: 'f1',
    type: 'scene',
    title: 'مشهد ترفيهي غير محتشم',
    source: 'مقطع فيديو مقترح',
    reason: 'تم رصد مشهد مخالف للآداب وغضّ البصر',
    reminder: '«قُل لِّلْمُؤْمِنِينَ يَغُضُّوا مِنْ أَبْصَارِهِمْ»',
    gradient: [Color(0xFF6B1D2C), Color(0xFF3E1824)],
  ),
  _ShieldSampleItem(
    id: 'f2',
    type: 'song',
    title: 'أغنية جديدة — فيديو كليب وموسيقى',
    source: 'تطبيق صوتيات',
    reason: 'تم اكتشاف مقطع غنائي وكتمه تلقائياً',
    reminder: 'استبدل سمعك بطمأنينة القرآن الكريم',
    gradient: [Color(0xFF4C1D6B), Color(0xFF23183E)],
  ),
  _ShieldSampleItem(
    id: 'f3',
    type: 'clean',
    title: 'تأملات في سورة الكهف وفضلها يوم الجمعة',
    source: 'منصة إسلامية موثوقة',
    reason: '',
    reminder: '',
    gradient: [Color(0xFF0E4D3B), Color(0xFF082E23)],
  ),
  _ShieldSampleItem(
    id: 'f4',
    type: 'song',
    title: 'قائمة طرب وحفلة غنائية مباشرة',
    source: 'بث مباشر مقترح',
    reason: 'تم حجب البث الغنائي وفق قواعد درع سكينة',
    reminder: 'اضغط للتحويل فوراً إلى تلاوة هادئة',
    gradient: [Color(0xFF2D2568), Color(0xFF1A163D)],
  ),
];

const List<String> kRamadanTasks = [
  'أداء الصلوات الخمس في وقتها',
  'قراءة ورد القرآن اليومي',
  'صلاة التراويح / قيام الليل',
  'أذكار الصباح والمساء',
  'الصدقة اليومية ولو بالقليل',
  'حفظ البصر والسمع وتفعيل درع سكينة',
  'السحور والدعاء قبل الإفطار',
];

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  // حالة درع الحجب
  bool _shieldActive = false;
  bool _blockScenes = true;
  bool _blockSongs = true;
  bool _blockKeywords = true;
  double _blurStrength = 18;
  final Set<String> _revealedIds = {};
  final Set<String> _replacedIds = {};
  final List<String> _blockedKeywords = ['أغنية', 'موسيقى', 'طرب', 'فيديو كليب', 'رقص'];
  final TextEditingController _kwController = TextEditingController();
  final TextEditingController _scanController = TextEditingController();
  String _scanText = '';

  // حالة القرآن والقراء والتحفيظ
  String _selectedReciter = AppData.reciters.first.id;
  int _currentSurah = 1;
  List<String> _surahAyahs = kOfflineSurahs[1]!;
  bool _loadingSurah = false;
  double _readerFontSize = 24;
  bool _hifzBlind = false;
  final Set<int> _revealedAyahs = {};
  int _repeatCount = 1;
  int _currentRep = 1;
  int _rangeFrom = 1;
  int _rangeTo = 7;

  // مشغل الصوت
  final AudioPlayer _audioPlayer = AudioPlayer();
  List<String> _playlist = [];
  int _audioIndex = 0;
  bool _isPlaying = false;
  bool _loadingAudio = false;
  String _nowPlayingLabel = '';
  StreamSubscription<PlayerState>? _playerSub;

  // الأذكار والمسبحة
  String _selectedCategory = AppData.adhkar.keys.first;
  final Map<String, int> _adhkarProgress = {};
  int _tasbeehCount = 0;
  int _tasbeehTotal = 0;
  int _tasbeehTarget = 33;
  String _tasbeehPhrase = 'سُبْحَانَ اللَّهِ';

  // مواقيت الصلاة
  String _selectedCity = 'Riyadh';
  Map<String, String> _prayerTimes = {};
  String _hijriLabel = 'تقويم أم القرى';
  bool _loadingPrayer = false;

  // رمضان
  final Set<int> _ramadanDone = {};
  int _khatmaCount = 1;
  Timer? _countdownTimer;
  Duration _ramadanRemaining = Duration.zero;

  @override
  void initState() {
    super.initState();
    _loadSavedData();
    _fetchPrayerTimes(_selectedCity);
    _updateCountdown();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) => _updateCountdown());
    _playerSub = _audioPlayer.playerStateStream.listen((ps) {
      if (!mounted) return;
      setState(() => _isPlaying = ps.playing);
      if (ps.processingState == ProcessingState.completed) {
        _onAyahFinished();
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _playerSub?.cancel();
    _audioPlayer.dispose();
    _kwController.dispose();
    _scanController.dispose();
    super.dispose();
  }

  Future<void> _loadSavedData() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _tasbeehTotal = prefs.getInt('tasbeeh_total') ?? 0;
      _selectedReciter = prefs.getString('reciter') ?? AppData.reciters.first.id;
      final savedRamadan = prefs.getStringList('ramadan_done') ?? [];
      _ramadanDone.addAll(savedRamadan.map((e) => int.tryParse(e) ?? -1).where((e) => e >= 0));
    });
  }

  Future<void> _saveInt(String key, int val) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(key, val);
  }

  Future<void> _saveString(String key, String val) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, val);
  }

  Future<void> _saveRamadan() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('ramadan_done', _ramadanDone.map((e) => e.toString()).toList());
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: kCardElevated,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: kBorderGold)),
      ),
    );
  }

  void _updateCountdown() {
    final diff = AppData.ramadan1448Start.difference(DateTime.now());
    if (!mounted) return;
    setState(() => _ramadanRemaining = diff.isNegative ? Duration.zero : diff);
  }

  Future<void> _fetchPrayerTimes(String city) async {
    setState(() => _loadingPrayer = true);
    try {
      final url = Uri.parse(
        'https://api.aladhan.com/v1/timingsByCity?city=${Uri.encodeComponent(city)}&country=Saudi%20Arabia&method=4',
      );
      final res = await http.get(url).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final json = jsonDecode(res.body) as Map<String, dynamic>;
        final data = json['data'] as Map<String, dynamic>;
        final timings = data['timings'] as Map<String, dynamic>;
        final hijri = data['date']?['hijri'] as Map<String, dynamic>?;
        if (mounted) {
          setState(() {
            _prayerTimes = {
              'الفجر': '${timings['Fajr']}',
              'الشروق': '${timings['Sunrise']}',
              'الظهر': '${timings['Dhuhr']}',
              'العصر': '${timings['Asr']}',
              'المغرب': '${timings['Maghrib']}',
              'العشاء': '${timings['Isha']}',
            };
            if (hijri != null) {
              _hijriLabel = '${hijri['day']} ${hijri['month']['ar']} ${hijri['year']} هـ';
            }
          });
        }
      }
    } catch (_) {
      // نبقي على واجهة نظيفة دون أرقام وهمية
    } finally {
      if (mounted) setState(() => _loadingPrayer = false);
    }
  }

  Future<void> _loadSurah(int num) async {
    final meta = kQuickSurahs.firstWhere((s) => s.number == num, orElse: () => kQuickSurahs.first);
    setState(() {
      _currentSurah = num;
      _revealedAyahs.clear();
      _rangeFrom = 1;
      _rangeTo = meta.ayahs;
    });

    if (kOfflineSurahs.containsKey(num)) {
      setState(() {
        _surahAyahs = kOfflineSurahs[num]!;
        _loadingSurah = false;
      });
      return;
    }

    setState(() => _loadingSurah = true);
    try {
      final url = Uri.parse('https://api.alquran.cloud/v1/surah/$num/quran-uthmani');
      final res = await http.get(url).timeout(const Duration(seconds: 12));
      if (res.statusCode == 200) {
        final json = jsonDecode(res.body) as Map<String, dynamic>;
        final ayahs = (json['data']['ayahs'] as List)
            .map((a) => '${a['text']}'.trim())
            .toList();
        if (mounted) {
          setState(() {
            _surahAyahs = ayahs;
            _rangeTo = ayahs.length;
          });
        }
      } else {
        _toast('تعذر تحميل السورة، تحقق من الإنترنت');
      }
    } catch (_) {
      _toast('تعذر الاتصال لجلب السورة الآن');
    } finally {
      if (mounted) setState(() => _loadingSurah = false);
    }
  }

  Future<void> _startSurahAudio(int surahNum, {int from = 1, int? to}) async {
    final meta = kQuickSurahs.firstWhere((s) => s.number == surahNum, orElse: () => kQuickSurahs.first);
    final reciterName = AppData.reciters.firstWhere((r) => r.id == _selectedReciter, orElse: () => AppData.reciters.first).name;
    setState(() {
      _loadingAudio = true;
      _nowPlayingLabel = 'سورة ${meta.name} — $reciterName';
      _rangeFrom = from.clamp(1, meta.ayahs);
      _rangeTo = (to ?? meta.ayahs).clamp(_rangeFrom, meta.ayahs);
      _currentRep = 1;
    });
    try {
      final url = Uri.parse('https://api.alquran.cloud/v1/surah/$surahNum/$_selectedReciter');
      final res = await http.get(url).timeout(const Duration(seconds: 12));
      if (res.statusCode == 200) {
        final json = jsonDecode(res.body) as Map<String, dynamic>;
        final list = (json['data']['ayahs'] as List)
            .map((a) => '${a['audio'] ?? ''}')
            .where((u) => u.isNotEmpty)
            .toList();
        if (list.isNotEmpty) {
          _playlist = list;
          _audioIndex = (_rangeFrom - 1).clamp(0, _playlist.length - 1);
          await _playCurrentAyah();
        }
      } else {
        _toast('تعذر جلب التلاوة الصوتية');
      }
    } catch (_) {
      _toast('تحقق من الاتصال بالإنترنت لتشغيل التلاوة');
    } finally {
      if (mounted) setState(() => _loadingAudio = false);
    }
  }

  Future<void> _playCurrentAyah() async {
    if (_playlist.isEmpty) return;
    await _audioPlayer.setUrl(_playlist[_audioIndex]);
    await _audioPlayer.play();
    if (mounted) setState(() {});
  }

  void _onAyahFinished() {
    if (_currentRep < _repeatCount) {
      setState(() => _currentRep++);
      _playCurrentAyah();
      return;
    }
    _currentRep = 1;
    final endIdx = (_rangeTo - 1).clamp(0, _playlist.length - 1);
    if (_audioIndex < endIdx) {
      setState(() => _audioIndex++);
      _playCurrentAyah();
    } else {
      _toast('تمت تلاوة المقطع');
    }
  }

  Future<void> _toggleBackgroundShield() async {
    if (!ShieldChannel.supportsBackgroundOverlay) {
      _toast('البلور الحي فوق التطبيقات الأخرى يعمل على أندرويد فقط');
      return;
    }
    if (!_shieldActive) {
      final hasPerm = await ShieldChannel.hasOverlayPermission();
      if (!hasPerm) {
        _toast('اسمح بصلاحية الظهور فوق التطبيقات ثم اضغط مرة أخرى');
        await ShieldChannel.requestOverlayPermission();
        return;
      }
      await ShieldChannel.startShield(blurStrength: _blurStrength);
      setState(() => _shieldActive = true);
      _toast('تم تفعيل درع سكينة في الخلفية');
    } else {
      await ShieldChannel.stopShield();
      setState(() => _shieldActive = false);
      _toast('تم إيقاف درع الخلفية مؤقتاً');
    }
  }

  BoxDecoration _cardDecoration({Color? color, Color? border}) {
    return BoxDecoration(
      color: color ?? kCard,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: border ?? kBorderGold, width: 1),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildHomeTab(),
      _buildShieldTab(),
      _buildQuranTab(),
      _buildAdhkarTab(),
      _buildRamadanTab(),
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: kCard,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [kGoldLight, kGold]),
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(Icons.shield_outlined, color: kBgDeep, size: 20),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('سَكِينَة', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: kTextMain)),
                Text('القرآن • الأذكار • رمضان • الحجب الذكي', style: TextStyle(fontSize: 10, color: kTextMuted)),
              ],
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: InkWell(
              onTap: _toggleBackgroundShield,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: _shieldActive ? const Color(0x2E10B981) : const Color(0x26D4AF37),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _shieldActive ? kEmeraldGlow : kGold),
                ),
                child: Row(
                  children: [
                    Icon(Icons.circle, size: 8, color: _shieldActive ? kEmeraldGlow : kGold),
                    const SizedBox(width: 5),
                    Text(
                      _shieldActive ? 'الحجب مفعّل' : 'تفعيل الدرع',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: _shieldActive ? kEmeraldGlow : kGoldLight),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(child: pages[_index]),
          if (_playlist.isNotEmpty || _loadingAudio) _buildMiniPlayer(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: kCard,
          border: Border(top: BorderSide(color: kBorderGold, width: 0.8)),
        ),
        child: NavigationBar(
          height: 66,
          backgroundColor: kCard,
          indicatorColor: const Color(0x33D4AF37),
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home, color: kGold), label: 'الرئيسية'),
            NavigationDestination(icon: Icon(Icons.shield_outlined), selectedIcon: Icon(Icons.shield, color: kGold), label: 'الحجب'),
            NavigationDestination(icon: Icon(Icons.menu_book_outlined), selectedIcon: Icon(Icons.menu_book, color: kGold), label: 'القرآن'),
            NavigationDestination(icon: Icon(Icons.auto_awesome_outlined), selectedIcon: Icon(Icons.auto_awesome, color: kGold), label: 'الأذكار'),
            NavigationDestination(icon: Icon(Icons.nightlight_outlined), selectedIcon: Icon(Icons.nightlight_round, color: kGold), label: 'رمضان'),
          ],
        ),
      ),
    );
  }

  Widget _buildMiniPlayer() {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: _cardDecoration(color: kCardElevated, border: kGold),
      child: Row(
        children: [
          InkWell(
            onTap: () {
              if (_loadingAudio) return;
              if (_isPlaying) {
                _audioPlayer.pause();
              } else {
                _audioPlayer.play();
              }
            },
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [kGoldLight, kGold]),
                borderRadius: BorderRadius.circular(11),
              ),
              child: _loadingAudio
                  ? const Padding(padding: EdgeInsets.all(9), child: CircularProgressIndicator(strokeWidth: 2, color: kBgDeep))
                  : Icon(_isPlaying ? Icons.pause : Icons.play_arrow, color: kBgDeep),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_nowPlayingLabel, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                Text(
                  _playlist.isEmpty ? 'جاري التحميل...' : 'آية ${_audioIndex + 1} / ${_playlist.length}${_repeatCount > 1 ? ' • تكرار $_currentRep/$_repeatCount' : ''}',
                  style: const TextStyle(fontSize: 10, color: kGoldLight),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 18, color: kTextMuted),
            onPressed: () {
              _audioPlayer.stop();
              setState(() => _playlist = []);
            },
          ),
        ],
      ),
    );
  }

  // ==================== TAB 1: HOME ====================
  Widget _buildHomeTab() {
    final daysLeft = _ramadanRemaining.inDays;
    final blockedCount = kShieldFeed.where((i) => i.type != 'clean').length;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        // Hero Banner
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [Color(0xFF0E4938), Color(0xFF06231B)],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0x55D4AF37)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0x2ED4AF37),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0x66D4AF37)),
                ),
                child: const Text('آية اليوم', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: kGoldLight)),
              ),
              const SizedBox(height: 14),
              const Text(
                'أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, height: 1.7, color: Colors.white),
              ),
              const SizedBox(height: 4),
              const Text('سورة الرعد • الآية 28', style: TextStyle(fontSize: 12, color: kTextMuted)),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kGold,
                        foregroundColor: kBgDeep,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                      ),
                      onPressed: () => setState(() => _index = 1),
                      icon: const Icon(Icons.shield, size: 18),
                      label: const Text('درع الحجب', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: kBorderGold),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                      ),
                      onPressed: () {
                        setState(() => _index = 2);
                        _startSurahAudio(1);
                      },
                      icon: const Icon(Icons.play_arrow, size: 18, color: kGoldLight),
                      label: const Text('استمع للقرآن', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // KPI Row
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1.65,
          children: [
            _kpiCard('عناصر الحجب بالدرع', '$blockedCount', 'مشاهد وأغاني', Icons.shield_outlined),
            _kpiCard('تسبيحات اليوم', '$_tasbeehTotal', 'المسبحة الإلكترونية', Icons.radio_button_checked),
            _kpiCard('المتبقي لرمضان', '$daysLeft يوم', '8 فبراير 2027', Icons.nightlight_round),
            _kpiCard('حالة درع الخلفية', _shieldActive ? 'نشط' : 'متوقف', 'أندرويد', Icons.lock_outline),
          ],
        ),
        const SizedBox(height: 14),

        // Prayer Times Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: _cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.access_time, color: kGold, size: 18),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('مواقيت الصلاة اليوم', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                        Text(_hijriLabel, style: const TextStyle(fontSize: 11, color: kTextMuted)),
                      ],
                    ),
                  ),
                  DropdownButton<String>(
                    value: _selectedCity,
                    underline: const SizedBox(),
                    dropdownColor: kCardElevated,
                    style: const TextStyle(fontSize: 12, color: kGoldLight, fontWeight: FontWeight.bold),
                    items: const [
                      DropdownMenuItem(value: 'Riyadh', child: Text('الرياض')),
                      DropdownMenuItem(value: 'Makkah', child: Text('مكة المكرمة')),
                      DropdownMenuItem(value: 'Madinah', child: Text('المدينة')),
                      DropdownMenuItem(value: 'Jeddah', child: Text('جدة')),
                      DropdownMenuItem(value: 'Dammam', child: Text('الدمام')),
                    ],
                    onChanged: (v) {
                      if (v == null) return;
                      setState(() => _selectedCity = v);
                      _fetchPrayerTimes(v);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_loadingPrayer)
                const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator(color: kGold)))
              else if (_prayerTimes.isEmpty)
                const Center(child: Padding(padding: EdgeInsets.all(12), child: Text('تعذر جلب المواقيت الآن — تحقق من الإنترنت', style: TextStyle(color: kTextMuted, fontSize: 12))))
              else
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  childAspectRatio: 1.5,
                  children: _prayerTimes.entries.map((e) {
                    return Container(
                      decoration: _cardDecoration(color: kCardElevated, border: const Color(0x22FFFFFF)),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(e.key, style: const TextStyle(fontSize: 11, color: kTextMuted)),
                          const SizedBox(height: 3),
                          Text(e.value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: kGoldLight)),
                        ],
                      ),
                    );
                  }).toList(),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _kpiCard(String label, String value, String sub, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: kTextMuted))),
              Icon(icon, size: 16, color: kGold),
            ],
          ),
          Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: kTextMain)),
          Text(sub, style: const TextStyle(fontSize: 10, color: kEmeraldGlow)),
        ],
      ),
    );
  }

  // ==================== TAB 2: SMART BLUR SHIELD ====================
  Widget _buildShieldTab() {
    final matchedKws = _scanText.trim().isEmpty
        ? <String>[]
        : _blockedKeywords.where((k) => _scanText.contains(k)).toList();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: _cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('درع الحجب الذكي بالبلور', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: kGoldLight)),
              const SizedBox(height: 4),
              const Text(
                'يربط خدمة الخلفية على أندرويد لعرض طبقة حماية فوق التطبيقات الأخرى، مع محاكي بلور تفاعلي بالأسفل.',
                style: TextStyle(fontSize: 12, color: kTextMuted),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _shieldActive ? kEmeraldGlow : kGold,
                    foregroundColor: kBgDeep,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _toggleBackgroundShield,
                  icon: Icon(_shieldActive ? Icons.shield : Icons.shield_outlined),
                  label: Text(
                    _shieldActive ? 'إيقاف درع الخلفية' : 'تفعيل درع الخلفية الحقيقي (أندرويد)',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('حجب المشاهد المخالفة بالبلور', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                value: _blockScenes,
                activeColor: kGold,
                onChanged: (v) => setState(() => _blockScenes = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('كتم وحجب الأغاني والموسيقى', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                value: _blockSongs,
                activeColor: kGold,
                onChanged: (v) => setState(() => _blockSongs = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('فلترة الكلمات المخصصة', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                value: _blockKeywords,
                activeColor: kGold,
                onChanged: (v) => setState(() => _blockKeywords = v),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('شدة البلور:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                  Text('${_blurStrength.round()}px', style: const TextStyle(color: kGoldLight, fontWeight: FontWeight.bold)),
                ],
              ),
              Slider(
                value: _blurStrength,
                min: 2,
                max: 30,
                activeColor: kGold,
                onChanged: (v) => setState(() => _blurStrength = v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const Text('محاكي التصفح المحمي بالبلور', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        ...kShieldFeed.map((item) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _buildShieldCard(item),
            )),
        const SizedBox(height: 8),

        // الكلمات المخصصة + الفاحص
        Container(
          padding: const EdgeInsets.all(16),
          decoration: _cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('قائمة الكلمات المحجوبة', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _kwController,
                      decoration: InputDecoration(
                        hintText: 'أضف كلمة للحجب...',
                        filled: true,
                        fillColor: kCardElevated,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: kGold, foregroundColor: kBgDeep),
                    onPressed: () {
                      final t = _kwController.text.trim();
                      if (t.isNotEmpty && !_blockedKeywords.contains(t)) {
                        setState(() {
                          _blockedKeywords.insert(0, t);
                          _kwController.clear();
                        });
                      }
                    },
                    child: const Text('إضافة', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _blockedKeywords.map((kw) {
                  return Chip(
                    label: Text(kw, style: const TextStyle(fontSize: 11)),
                    backgroundColor: kCardElevated,
                    onDeleted: () => setState(() => _blockedKeywords.remove(kw)),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _scanController,
                onChanged: (v) => setState(() => _scanText = v),
                decoration: InputDecoration(
                  hintText: 'اختبر أي عنوان فيديو أو نص هنا...',
                  filled: true,
                  fillColor: kCardElevated,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
              if (_scanText.trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: matchedKws.isNotEmpty && _blockKeywords ? const Color(0x33EF4444) : const Color(0x2E10B981),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    matchedKws.isNotEmpty && _blockKeywords
                        ? '⚠️ سيتم حجبه بالبلور — كلمات مطابقة: ${matchedKws.join("، ")}'
                        : '✅ النص آمن ولم يطابق أي قاعدة حجب.',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildShieldCard(_ShieldSampleItem item) {
    final isReplaced = _replacedIds.contains(item.id);
    final isRevealed = _revealedIds.contains(item.id);
    final shouldBlur = !isReplaced &&
        !isRevealed &&
        ((item.type == 'scene' && _blockScenes) || (item.type == 'song' && _blockSongs));

    if (isReplaced) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: _cardDecoration(color: kCardElevated, border: kGold),
        child: Row(
          children: [
            const Icon(Icons.auto_awesome, color: kGold),
            const SizedBox(width: 10),
            const Expanded(child: Text('تم استبدال الأغنية بسورة الفاتحة', style: TextStyle(fontWeight: FontWeight.bold))),
            TextButton(
              onPressed: () => setState(() => _replacedIds.remove(item.id)),
              child: const Text('إعادة', style: TextStyle(color: kGoldLight)),
            ),
          ],
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: SizedBox(
        height: 155,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ImageFiltered(
              imageFilter: ImageFilter.blur(
                sigmaX: shouldBlur ? _blurStrength : 0,
                sigmaY: shouldBlur ? _blurStrength : 0,
              ),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(gradient: LinearGradient(colors: item.gradient)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(item.source, style: const TextStyle(fontSize: 11, color: Colors.white70)),
                    Text(item.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                  ],
                ),
              ),
            ),
            if (shouldBlur)
              Container(
                color: const Color(0xCC06231B),
                padding: const EdgeInsets.all(14),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(item.type == 'song' ? Icons.volume_off : Icons.visibility_off, color: kGold, size: 28),
                    const SizedBox(height: 6),
                    Text(item.reason, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    Text(item.reminder, textAlign: TextAlign.center, style: const TextStyle(fontSize: 10, color: kTextMuted)),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (item.type == 'song')
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: kGold,
                              foregroundColor: kBgDeep,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              minimumSize: Size.zero,
                            ),
                            onPressed: () {
                              setState(() => _replacedIds.add(item.id));
                              _startSurahAudio(1);
                            },
                            child: const Text('بدّل بتلاوة', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                          ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white38),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            minimumSize: Size.zero,
                          ),
                          onPressed: () => setState(() => _revealedIds.add(item.id)),
                          child: const Text('كشف مؤقت', style: TextStyle(fontSize: 11)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            if (isRevealed && item.type != 'clean')
              Positioned(
                top: 8,
                left: 8,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kBgDeep,
                    foregroundColor: kGoldLight,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    minimumSize: Size.zero,
                  ),
                  onPressed: () => setState(() => _revealedIds.remove(item.id)),
                  icon: const Icon(Icons.lock, size: 14),
                  label: const Text('إعادة الحجب', style: TextStyle(fontSize: 11)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ==================== TAB 3: QURAN & RECITERS & HIFZ ====================
  Widget _buildQuranTab() {
    final currentMeta = kQuickSurahs.firstWhere((s) => s.number == _currentSurah, orElse: () => kQuickSurahs.first);

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: _cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('اختيار القارئ (الشيخ)', style: TextStyle(fontSize: 12, color: kGoldLight, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                value: _selectedReciter,
                dropdownColor: kCardElevated,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: kCardElevated,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                items: AppData.reciters
                    .map((r) => DropdownMenuItem(value: r.id, child: Text('${r.name} — ${r.style}', style: const TextStyle(fontSize: 13))))
                    .toList(),
                onChanged: (v) {
                  if (v == null) return;
                  setState(() => _selectedReciter = v);
                  _saveString('reciter', v);
                },
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: kQuickSurahs.map((s) {
                    final active = s.number == _currentSurah;
                    return Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: ChoiceChip(
                        label: Text(s.name, style: TextStyle(color: active ? kBgDeep : kTextMain, fontWeight: FontWeight.bold, fontSize: 12)),
                        selected: active,
                        selectedColor: kGold,
                        backgroundColor: kCardElevated,
                        onSelected: (_) => _loadSurah(s.number),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // أدوات التحفيظ
        Container(
          padding: const EdgeInsets.all(14),
          decoration: _cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('أدوات التحفيظ والتكرار', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: kGoldLight)),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.text_decrease, size: 18),
                        onPressed: () => setState(() => _readerFontSize = (_readerFontSize - 2).clamp(16, 38)),
                      ),
                      IconButton(
                        icon: const Icon(Icons.text_increase, size: 18),
                        onPressed: () => setState(() => _readerFontSize = (_readerFontSize + 2).clamp(16, 38)),
                      ),
                    ],
                  ),
                ],
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('إخفاء الآيات للاختبار (اضغط على الآية لإظهارها)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                value: _hifzBlind,
                activeColor: kGold,
                onChanged: (v) => setState(() {
                  _hifzBlind = v;
                  if (!v) _revealedAyahs.clear();
                }),
              ),
              Row(
                children: [
                  const Text('التكرار:', style: TextStyle(fontSize: 12)),
                  const SizedBox(width: 8),
                  DropdownButton<int>(
                    value: _repeatCount,
                    dropdownColor: kCardElevated,
                    items: const [
                      DropdownMenuItem(value: 1, child: Text('1×')),
                      DropdownMenuItem(value: 3, child: Text('3×')),
                      DropdownMenuItem(value: 5, child: Text('5×')),
                      DropdownMenuItem(value: 10, child: Text('10×')),
                    ],
                    onChanged: (v) => setState(() => _repeatCount = v ?? 1),
                  ),
                  const Spacer(),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: kGold, foregroundColor: kBgDeep),
                    onPressed: () => _startSurahAudio(_currentSurah, from: _rangeFrom, to: _rangeTo),
                    icon: const Icon(Icons.play_arrow, size: 18),
                    label: Text('استمع لسورة ${currentMeta.name}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // عرض الآيات
        Container(
          padding: const EdgeInsets.all(18),
          decoration: _cardDecoration(color: const Color(0xFF08271E)),
          child: _loadingSurah
              ? const Center(child: Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator(color: kGold)))
              : Column(
                  children: [
                    Text('سورة ${currentMeta.name}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: kGoldLight)),
                    const SizedBox(height: 12),
                    ...List.generate(_surahAyahs.length, (i) {
                      final ayahNum = i + 1;
                      final blurred = _hifzBlind && !_revealedAyahs.contains(ayahNum);
                      return InkWell(
                        onTap: () {
                          if (!_hifzBlind) return;
                          setState(() {
                            if (_revealedAyahs.contains(ayahNum)) {
                              _revealedAyahs.remove(ayahNum);
                            } else {
                              _revealedAyahs.add(ayahNum);
                            }
                          });
                        },
                        child: Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: _playlist.isNotEmpty && _audioIndex == i ? const Color(0x33D4AF37) : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: ImageFiltered(
                            imageFilter: ImageFilter.blur(sigmaX: blurred ? 7 : 0, sigmaY: blurred ? 7 : 0),
                            child: Text(
                              '${_surahAyahs[i]}  ﴿$ayahNum﴾',
                              textAlign: TextAlign.justify,
                              style: TextStyle(fontSize: _readerFontSize, height: 1.9, color: kTextMain),
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
        ),
      ],
    );
  }

  // ==================== TAB 4: ADHKAR & TASBEEH ====================
  Widget _buildAdhkarTab() {
    final items = AppData.adhkar[_selectedCategory] ?? [];
    final completed = items.where((i) => (_adhkarProgress[i.id] ?? 0) >= i.count).length;
    final pct = items.isEmpty ? 0.0 : completed / items.length;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: AppData.adhkar.keys.map((cat) {
            final active = _selectedCategory == cat;
            return ChoiceChip(
              label: Text(cat, style: TextStyle(color: active ? kBgDeep : kTextMain, fontWeight: FontWeight.bold, fontSize: 12)),
              selected: active,
              selectedColor: kGold,
              backgroundColor: kCardElevated,
              onSelected: (_) => setState(() => _selectedCategory = cat),
            );
          }).toList(),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: _cardDecoration(color: kCardElevated),
          child: Row(
            children: [
              Text('أتممت $completed / ${items.length}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: kGoldLight)),
              const SizedBox(width: 12),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(value: pct, minHeight: 7, backgroundColor: Colors.black26, color: kGold),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.refresh, size: 18, color: kTextMuted),
                onPressed: () => setState(() {
                  for (final i in items) {
                    _adhkarProgress.remove(i.id);
                  }
                }),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        ...items.map((item) {
          final cur = _adhkarProgress[item.id] ?? 0;
          final done = cur >= item.count;
          return GestureDetector(
            onTap: () {
              if (!done) setState(() => _adhkarProgress[item.id] = cur + 1);
            },
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(15),
              decoration: _cardDecoration(
                color: done ? const Color(0x1F10B981) : kCard,
                border: done ? kEmeraldGlow : kBorderGold,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.text, style: const TextStyle(fontSize: 16, height: 1.7)),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(child: Text(item.benefit, style: const TextStyle(fontSize: 11, color: kTextMuted))),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: done ? kEmeraldGlow : const Color(0x33D4AF37),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          done ? 'اكتمل ✓' : '$cur / ${item.count}',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: done ? kBgDeep : kGoldLight),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 8),

        // المسبحة الإلكترونية
        Container(
          padding: const EdgeInsets.all(20),
          decoration: _cardDecoration(),
          child: Column(
            children: [
              const Text('المسبحة الإلكترونية', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: kGoldLight)),
              const SizedBox(height: 8),
              DropdownButton<String>(
                value: _tasbeehPhrase,
                dropdownColor: kCardElevated,
                items: const [
                  DropdownMenuItem(value: 'سُبْحَانَ اللَّهِ', child: Text('سُبْحَانَ اللَّهِ')),
                  DropdownMenuItem(value: 'الْحَمْدُ لِلَّهِ', child: Text('الْحَمْدُ لِلَّهِ')),
                  DropdownMenuItem(value: 'اللَّهُ أَكْبَرُ', child: Text('اللَّهُ أَكْبَرُ')),
                  DropdownMenuItem(value: 'لَا إِلَٰهَ إِلَّا اللَّهُ', child: Text('لَا إِلَٰهَ إِلَّا اللَّهُ')),
                  DropdownMenuItem(value: 'أَسْتَغْفِرُ اللَّهَ', child: Text('أَسْتَغْفِرُ اللَّهَ')),
                ],
                onChanged: (v) => setState(() => _tasbeehPhrase = v ?? _tasbeehPhrase),
              ),
              const SizedBox(height: 14),
              GestureDetector(
                onTap: () {
                  setState(() {
                    _tasbeehCount++;
                    _tasbeehTotal++;
                    if (_tasbeehTarget > 0 && _tasbeehCount >= _tasbeehTarget) {
                      _toast('ما شاء الله! أتممت $_tasbeehTarget تسبيحة');
                      _tasbeehCount = 0;
                    }
                  });
                  _saveInt('tasbeeh_total', _tasbeehTotal);
                },
                child: Container(
                  width: 148,
                  height: 148,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(colors: [kCardElevated, kBgDeep]),
                    border: Border.all(color: kGold, width: 3.5),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('$_tasbeehCount', style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800, color: kGoldLight)),
                      Text('من $_tasbeehTarget', style: const TextStyle(fontSize: 12, color: kTextMuted)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('الإجمالي: $_tasbeehTotal', style: const TextStyle(fontSize: 12, color: kTextMuted)),
                  TextButton(onPressed: () => setState(() => _tasbeehCount = 0), child: const Text('تصفير', style: TextStyle(color: kGoldLight))),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ==================== TAB 5: RAMADAN HUB ====================
  Widget _buildRamadanTab() {
    final d = _ramadanRemaining.inDays;
    final h = _ramadanRemaining.inHours % 24;
    final m = _ramadanRemaining.inMinutes % 60;
    final s = _ramadanRemaining.inSeconds % 60;
    final totalPages = 604 * _khatmaCount;
    final perDay = (totalPages / 29).ceil();
    final perPrayer = (perDay / 5).ceil();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: _cardDecoration(color: const Color(0xFF0D3E30)),
          child: Column(
            children: [
              const Icon(Icons.nightlight_round, color: kGold, size: 36),
              const SizedBox(height: 6),
              const Text('العدّ التنازلي لرمضان 1448 هـ', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              const Text('المتوقع: الإثنين 8 فبراير 2027 (تقويم أم القرى)', style: TextStyle(fontSize: 11, color: kTextMuted)),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _cdBox('$d', 'يوم'),
                  _cdBox('$h', 'ساعة'),
                  _cdBox('$m', 'دقيقة'),
                  _cdBox('$s', 'ثانية'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // جدول العبادات
        Container(
          padding: const EdgeInsets.all(16),
          decoration: _cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('جدول العبادات اليومي (${((_ramadanDone.length / kRamadanTasks.length) * 100).round()}%)',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: kGoldLight)),
              const SizedBox(height: 8),
              ...List.generate(kRamadanTasks.length, (i) {
                final checked = _ramadanDone.contains(i);
                return CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: checked,
                  activeColor: kGold,
                  checkColor: kBgDeep,
                  title: Text(kRamadanTasks[i], style: TextStyle(fontSize: 13, decoration: checked ? TextDecoration.lineThrough : null)),
                  onChanged: (v) {
                    setState(() {
                      if (v == true) {
                        _ramadanDone.add(i);
                      } else {
                        _ramadanDone.remove(i);
                      }
                    });
                    _saveRamadan();
                  },
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // حاسبة الختمة
        Container(
          padding: const EdgeInsets.all(16),
          decoration: _cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('حاسبة ختم القرآن في رمضان (29 يوماً)', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: kGoldLight)),
              const SizedBox(height: 10),
              Row(
                children: [1, 2, 3].map((k) {
                  final active = _khatmaCount == k;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: active ? kGold : kCardElevated,
                          foregroundColor: active ? kBgDeep : kTextMain,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                        ),
                        onPressed: () => setState(() => _khatmaCount = k),
                        child: Text(k == 1 ? 'ختمة' : k == 2 ? 'ختمتان' : '3 ختمات', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _cdBox('$totalPages', 'صفحة كلي'),
                  _cdBox('$perDay', 'يومياً'),
                  _cdBox('$perPrayer', 'بعد كل صلاة'),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _cdBox(String value, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: _cardDecoration(color: kCardElevated, border: const Color(0x22FFFFFF)),
      child: Column(
        children: [
          Text(value, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: kGoldLight)),
          Text(label, style: const TextStyle(fontSize: 10, color: kTextMuted)),
        ],
      ),
    );
  }
}
