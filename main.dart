import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'data/app_data.dart';
import 'services/shield_channel.dart';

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
        scaffoldBackgroundColor: const Color(0xFF051D16),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFD4AF37),
          secondary: Color(0xFF10B981),
          surface: Color(0xFF0B3126),
        ),
        useMaterial3: true,
      ),
      home: const HomeShell(),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  bool _shieldActive = false;
  double _blurStrength = 20;
  String _selectedReciter = AppData.reciters.first.id;
  String _selectedCategory = AppData.adhkar.keys.first;
  final Map<String, int> _adhkarProgress = {};
  int _tasbeehCount = 0;
  int _repeatCount = 3;
  bool _hifzBlind = false;

  Future<void> _toggleBackgroundShield() async {
    if (!ShieldChannel.supportsBackgroundOverlay) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('البلور فوق التطبيقات الأخرى يعمل على أندرويد فقط؛ على آيفون استخدم إضافة Safari أو DNS.'),
        ),
      );
      return;
    }

    if (!_shieldActive) {
      final hasPerm = await ShieldChannel.hasOverlayPermission();
      if (!hasPerm) {
        await ShieldChannel.requestOverlayPermission();
        return;
      }
      await ShieldChannel.startShield(blurStrength: _blurStrength);
    } else {
      await ShieldChannel.stopShield();
    }
    setState(() => _shieldActive = !_shieldActive);
  }

  @override
  Widget build(BuildContext context) {
    final daysLeft = AppData.ramadan1448Start.difference(DateTime.now()).inDays;

    final pages = [
      // 1. درع الحجب
      ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('درع الحجب الذكي بالبلور', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFFD4AF37))),
                  const SizedBox(height: 8),
                  Text(_shieldActive
                      ? 'الخدمة تعمل الآن في الخلفية فوق التطبيقات الأخرى.'
                      : 'اضغط لتفعيل الحماية في الخلفية (أندرويد).'),
                  const SizedBox(height: 12),
                  Slider(
                    value: _blurStrength,
                    min: 4,
                    max: 36,
                    divisions: 16,
                    label: '${_blurStrength.round()}px',
                    onChanged: (v) => setState(() => _blurStrength = v),
                  ),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _toggleBackgroundShield,
                      icon: Icon(_shieldActive ? Icons.shield : Icons.shield_outlined),
                      label: Text(_shieldActive ? 'إيقاف درع الخلفية' : 'تفعيل درع الخلفية الحقيقي'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),

      // 2. القرآن والقراء والتحفيظ
      ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('اختيار القارئ (الشيخ)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: _selectedReciter,
            items: AppData.reciters
                .map((r) => DropdownMenuItem(value: r.id, child: Text('${r.name} — ${r.style}')))
                .toList(),
            onChanged: (val) => setState(() => _selectedReciter = val ?? _selectedReciter),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('أدوات التحفيظ والتكرار', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFD4AF37))),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    title: const Text('إخفاء الآيات للاختبار'),
                    value: _hifzBlind,
                    onChanged: (v) => setState(() => _hifzBlind = v),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('تكرار كل آية:'),
                      DropdownButton<int>(
                        value: _repeatCount,
                        items: const [
                          DropdownMenuItem(value: 1, child: Text('1×')),
                          DropdownMenuItem(value: 3, child: Text('3×')),
                          DropdownMenuItem(value: 5, child: Text('5×')),
                          DropdownMenuItem(value: 10, child: Text('10×')),
                        ],
                        onChanged: (v) => setState(() => _repeatCount = v ?? 3),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),

      // 3. الأذكار والمسبحة
      ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: AppData.adhkar.keys.map((cat) {
              return ChoiceChip(
                label: Text(cat),
                selected: _selectedCategory == cat,
                onSelected: (_) => setState(() => _selectedCategory = cat),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          ...(AppData.adhkar[_selectedCategory] ?? []).map((item) {
            final cur = _adhkarProgress[item.id] ?? 0;
            final done = cur >= item.count;
            return Card(
              child: ListTile(
                title: Text(item.text),
                subtitle: Text(item.benefit),
                trailing: Chip(label: Text(done ? '✓' : '$cur/${item.count}')),
                onTap: () {
                  if (!done) setState(() => _adhkarProgress[item.id] = cur + 1);
                },
              ),
            );
          }),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text('المسبحة: $_tasbeehCount', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFFD4AF37))),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: () => setState(() => _tasbeehCount++),
                    child: const Text('سُبْحَانَ اللَّهِ'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),

      // 4. رمضان
      Center(
        child: Card(
          margin: const EdgeInsets.all(16),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.nightlight_round, size: 48, color: Color(0xFFD4AF37)),
                const SizedBox(height: 12),
                const Text('رمضان 1448 هـ', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text('المتبقي المتوقع: ${daysLeft > 0 ? daysLeft : 0} يوم', style: const TextStyle(fontSize: 18)),
                const SizedBox(height: 8),
                const Text('الإثنين 8 فبراير 2027 (حسب تقويم أم القرى)', textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('سكينة'), centerTitle: true),
      body: pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.shield), label: 'الحجب'),
          NavigationDestination(icon: Icon(Icons.menu_book), label: 'القرآن'),
          NavigationDestination(icon: Icon(Icons.auto_awesome), label: 'الأذكار'),
          NavigationDestination(icon: Icon(Icons.nightlight_round), label: 'رمضان'),
        ],
      ),
    );
  }
}
