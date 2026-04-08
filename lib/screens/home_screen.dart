import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/app_providers.dart';
import 'challenge_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  static const _gold  = Color(0xFFC9A84C);
  static const _goldL = Color(0xFFE8C97A);
  static const _bg    = Color(0xFF0F0F1A);
  static const _card  = Color(0xFF1A1A2E);
  static const _text  = Color(0xFFF0EAD6);
  static const _muted = Color(0xFF8A8AAA);
  static const _green = Color(0xFF2ECC71);
  static const _red   = Color(0xFFE74C3C);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats    = ref.watch(statsProvider);
    final settings = (
      maxNotes:   ref.watch(maxNotesProvider),
      aiMode:     ref.watch(aiModeProvider),
      tempo:      ref.watch(tempoProvider),
      showNames:  ref.watch(showNamesProvider),
      blackKeys:  ref.watch(blackKeysProvider),
      lockEnabled:ref.watch(lockEnabledProvider),
    );

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Header
            const Text('♪  EAR TRAINER',
                style: TextStyle(fontSize: 22, letterSpacing: 4, color: _gold, fontWeight: FontWeight.w300)),
            const Text('Trợ lý luyện cảm âm thông minh',
                style: TextStyle(fontSize: 12, color: _muted, letterSpacing: 0.5)),
            const SizedBox(height: 20),

            // Start practice button
            GestureDetector(
              onTap: () => Navigator.pushReplacement(context,
                  MaterialPageRoute(builder: (_) => const ChallengeScreen())),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: _card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _gold.withOpacity(0.5)),
                ),
                child: Row(children: [
                  Container(
                    width: 48, height: 48,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle, color: _gold.withOpacity(0.2),
                        border: Border.all(color: _gold.withOpacity(0.6))),
                    child: const Icon(Icons.play_arrow_rounded, color: _gold, size: 26),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('BẮT ĐẦU LUYỆN TẬP',
                        style: TextStyle(fontSize: 13, color: _goldL, letterSpacing: 2, fontWeight: FontWeight.w600)),
                    SizedBox(height: 3),
                    Text('Nghe nốt • Đọc nhạc • Mở khóa',
                        style: TextStyle(fontSize: 11, color: _muted)),
                  ])),
                  const Icon(Icons.arrow_forward_ios, color: _gold, size: 13),
                ]),
              ),
            ),
            const SizedBox(height: 14),

            // Stats grid
            GridView.count(
              crossAxisCount: 4, shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 8, mainAxisSpacing: 8, childAspectRatio: 0.95,
              children: [
                _statCard('${stats.sessionCount}', 'Sessions', '🎵'),
                _statCard(stats.totalAttempts > 0 ? '${stats.accuracy.toStringAsFixed(0)}%' : '—', 'Chính xác', '🎯'),
                _statCard('${stats.streak}', 'Streak', '🔥'),
                _statCard('${stats.bestStreak}', 'Kỷ lục', '⭐'),
              ],
            ),
            const SizedBox(height: 14),

            // Lock screen toggle
            _section('MÀN HÌNH KHÓA'),
            _card(child: SwitchListTile(
              secondary: Icon(settings.lockEnabled ? Icons.lock_open : Icons.lock, color: _gold, size: 20),
              title: const Text('Thử thách khi mở khóa', style: TextStyle(fontSize: 13, color: _text)),
              subtitle: Text(settings.lockEnabled ? 'Đang bật — mỗi lần mở máy là 1 bài tập' : 'Tắt',
                  style: const TextStyle(fontSize: 11, color: _muted)),
              value: settings.lockEnabled,
              activeColor: _gold,
              onChanged: (v) async {
                ref.read(lockEnabledProvider.notifier).state = v;
                final p = await SharedPreferences.getInstance();
                await p.setBool('lock_enabled', v);
              },
            )),
            const SizedBox(height: 14),

            // Settings
            _section('CÀI ĐẶT'),
            _card(child: Column(children: [
              _dropRow('Chế độ AI', Icons.psychology, settings.aiMode, {
                'adaptive': '🧠 Thích ứng thông minh',
                'progressive': '📈 Tăng dần',
                'fixed': '🎯 Cố định',
              }, (v) => ref.read(aiModeProvider.notifier).state = v),
              _divider(),
              _sliderRow('Số nốt tối đa', Icons.piano, settings.maxNotes, 1, 7,
                  (v) => ref.read(maxNotesProvider.notifier).state = v),
              _divider(),
              _dropRow('Tốc độ phát', Icons.speed, settings.tempo, {
                'slow': '🐢 Chậm', 'normal': '🎵 Bình thường', 'fast': '⚡ Nhanh',
              }, (v) => ref.read(tempoProvider.notifier).state = v),
              _divider(),
              _switchRow('Hiện tên nốt', Icons.label_outline, settings.showNames,
                  (v) => ref.read(showNamesProvider.notifier).state = v),
              _divider(),
              _switchRow('Bao gồm phím đen', Icons.music_note, settings.blackKeys,
                  (v) => ref.read(blackKeysProvider.notifier).state = v),
            ])),
            const SizedBox(height: 14),

            // History
            _section('LỊCH SỬ GẦN ĐÂY'),
            _card(child: Padding(
              padding: const EdgeInsets.all(12),
              child: stats.recentHistory.isEmpty
                  ? const Text('Chưa có dữ liệu', style: TextStyle(fontSize: 12, color: _muted))
                  : Wrap(spacing: 6, runSpacing: 6, children: [
                      for (final r in stats.recentHistory.reversed.take(20))
                        Container(
                          width: 28, height: 28,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: r ? _green.withOpacity(0.2) : _red.withOpacity(0.2),
                            border: Border.all(color: r ? _green : _red, width: 1),
                          ),
                          child: Icon(r ? Icons.check : Icons.close, size: 14,
                              color: r ? _green : _red),
                        ),
                    ]),
            )),
            const SizedBox(height: 14),

            // Reset
            Center(child: TextButton(
              onPressed: () async {
                final ok = await showDialog<bool>(context: context,
                    builder: (_) => AlertDialog(
                      backgroundColor: _card,
                      title: const Text('Xóa thống kê?', style: TextStyle(color: _text, fontSize: 15)),
                      content: const Text('Toàn bộ lịch sử sẽ bị xóa.',
                          style: TextStyle(color: _muted, fontSize: 12)),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(context, false),
                            child: const Text('Hủy', style: TextStyle(color: _muted))),
                        TextButton(onPressed: () => Navigator.pop(context, true),
                            child: const Text('Xóa', style: TextStyle(color: _red))),
                      ],
                    ));
                if (ok == true) ref.read(statsProvider.notifier).reset();
              },
              child: const Text('Xóa thống kê', style: TextStyle(color: _red, fontSize: 12)),
            )),
            const SizedBox(height: 8),
            const Center(child: Text('Ear Trainer v1.0 · Flutter',
                style: TextStyle(fontSize: 10, color: _muted))),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _section(String t) => Padding(
    padding: const EdgeInsets.only(left: 2, bottom: 8),
    child: Text(t, style: const TextStyle(fontSize: 9, color: _gold, letterSpacing: 2.5)),
  );

  Widget _card({required Widget child}) => Container(
    decoration: BoxDecoration(
      color: _card, borderRadius: BorderRadius.circular(12),
      border: Border.all(color: _gold.withOpacity(0.2)),
    ),
    child: child,
  );

  Widget _statCard(String v, String l, String icon) => Container(
    decoration: BoxDecoration(color: _card, borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _gold.withOpacity(0.2))),
    padding: const EdgeInsets.all(8),
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Text(icon, style: const TextStyle(fontSize: 16)),
      const SizedBox(height: 3),
      Text(v, style: const TextStyle(fontSize: 18, color: _goldL, fontWeight: FontWeight.w300)),
      Text(l, style: const TextStyle(fontSize: 9, color: _muted), textAlign: TextAlign.center),
    ]),
  );

  Widget _divider() => const Divider(height: 1, indent: 50, color: Color(0x18FFFFFF));

  Widget _switchRow(String title, IconData icon, bool value, ValueChanged<bool> onChange) =>
      SwitchListTile(
        secondary: Icon(icon, color: _gold, size: 19),
        title: Text(title, style: const TextStyle(fontSize: 12, color: _text)),
        value: value, activeColor: _gold,
        onChanged: onChange,
        dense: true,
      );

  Widget _dropRow(String title, IconData icon, String val,
      Map<String, String> items, ValueChanged<String> onChange) =>
      ListTile(
        dense: true,
        leading: Icon(icon, color: _gold, size: 19),
        title: Text(title, style: const TextStyle(fontSize: 12, color: _text)),
        trailing: DropdownButton<String>(
          value: val, dropdownColor: _card, underline: const SizedBox(),
          style: const TextStyle(fontSize: 11, color: _goldL),
          items: items.entries.map((e) => DropdownMenuItem(value: e.key,
              child: Text(e.value, style: const TextStyle(fontSize: 11, color: _text)))).toList(),
          onChanged: (v) => v != null ? onChange(v) : null,
        ),
      );

  Widget _sliderRow(String title, IconData icon, int val, int min, int max,
      ValueChanged<int> onChange) =>
      ListTile(
        dense: true,
        leading: Icon(icon, color: _gold, size: 19),
        title: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(title, style: const TextStyle(fontSize: 12, color: _text)),
          Text('$val nốt', style: const TextStyle(fontSize: 11, color: _goldL)),
        ]),
        subtitle: Slider(
          value: val.toDouble(), min: min.toDouble(), max: max.toDouble(),
          divisions: max - min, activeColor: _gold,
          inactiveColor: _gold.withOpacity(0.2),
          onChanged: (v) => onChange(v.round()),
        ),
      );
}
