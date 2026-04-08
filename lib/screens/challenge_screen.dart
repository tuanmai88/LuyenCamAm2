import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../providers/app_providers.dart';
import '../services/audio_service.dart';
import '../widgets/piano_widget.dart';
import '../widgets/staff_widget.dart';
import 'home_screen.dart';

class ChallengeScreen extends ConsumerStatefulWidget {
  const ChallengeScreen({super.key});
  @override
  ConsumerState<ChallengeScreen> createState() => _ChallengeScreenState();
}

class _ChallengeScreenState extends ConsumerState<ChallengeScreen> {
  static const _gold     = Color(0xFFC9A84C);
  static const _goldL    = Color(0xFFE8C97A);
  static const _bg       = Color(0xFF0F0F1A);
  static const _bgCard   = Color(0xFF1A1A2E);
  static const _text     = Color(0xFFF0EAD6);
  static const _muted    = Color(0xFF8A8AAA);
  static const _green    = Color(0xFF2ECC71);
  static const _red      = Color(0xFFE74C3C);

  bool _isPlaying = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(statsProvider.notifier).load();
      ref.read(challengeProvider.notifier).generate();
    });
  }

  Future<void> _playNotes() async {
    final ch = ref.read(challengeProvider);
    if (_isPlaying || ch.notes.isEmpty) return;
    setState(() => _isPlaying = true);
    final tempo = ref.read(tempoProvider);
    final gap = tempo == 'slow' ? 0.9 : tempo == 'fast' ? 0.35 : 0.55;
    await AudioService.playSequence(
        ch.notes.map((n) => n.midi).toList(), gap: gap);
    ref.read(challengeProvider.notifier).markPlayed();
    setState(() => _isPlaying = false);
  }

  @override
  Widget build(BuildContext context) {
    final ch      = ref.watch(challengeProvider);
    final stats   = ref.watch(statsProvider);
    final mode    = ref.watch(currentModeProvider);
    final notifier = ref.read(challengeProvider.notifier);
    final showNames = ref.watch(showNamesProvider);

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [

            // Header
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('♪  EAR TRAINER',
                    style: TextStyle(fontSize: 13, letterSpacing: 3, color: _gold, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    border: Border.all(color: _gold), borderRadius: BorderRadius.circular(20)),
                  child: Text(stats.levelLabel,
                      style: const TextStyle(fontSize: 10, color: _goldL, letterSpacing: 0.5)),
                ),
              ]),
              Row(children: [
                IconButton(
                  icon: const Icon(Icons.bar_chart, color: _muted),
                  onPressed: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const HomeScreen())),
                ),
              ]),
            ]),

            const SizedBox(height: 10),

            // Stats row
            Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              _stat('${stats.streak}', 'Streak 🔥'),
              _stat(stats.totalAttempts > 0
                  ? '${stats.accuracy.toStringAsFixed(0)}%' : '—', 'Chính xác'),
              _stat('${stats.sessionCount}', 'Session'),
              _stat('${stats.bestStreak}', 'Kỷ lục ⭐'),
            ]),

            const SizedBox(height: 8),
            Container(height: 0.5, color: _gold.withOpacity(0.2)),
            const SizedBox(height: 12),

            // Mode tabs
            Row(children: [
              _modeTab('👂  Nghe', ChallengeMode.listen, mode == ChallengeMode.listen),
              const SizedBox(width: 8),
              _modeTab('📜  Đọc', ChallengeMode.read, mode == ChallengeMode.read),
            ]),

            const SizedBox(height: 12),

            // Challenge card
            Container(
              decoration: BoxDecoration(
                color: _bgCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _gold.withOpacity(0.25)),
              ),
              padding: const EdgeInsets.all(14),
              child: Column(children: [
                if (mode == ChallengeMode.listen) ...[
                  GestureDetector(
                    onTap: _isPlaying ? null : _playNotes,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                      decoration: BoxDecoration(
                        gradient: _isPlaying ? null : const LinearGradient(
                            colors: [Color(0xFFC9A84C), Color(0xFF8B6914)]),
                        color: _isPlaying ? const Color(0xFF252540) : null,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(_isPlaying ? Icons.graphic_eq : Icons.play_arrow_rounded,
                            color: _isPlaying ? _muted : _bg, size: 22),
                        const SizedBox(width: 8),
                        Text(_isPlaying ? '♩  Đang phát...'
                            : ch.notes.isEmpty ? '▶  Bắt đầu' : '↻  Nghe lại',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold,
                                letterSpacing: 1.5, color: _isPlaying ? _muted : _bg)),
                      ]),
                    ),
                  ),
                ] else ...[
                  if (ch.notes.isNotEmpty)
                    MusicalStaff(notes: ch.notes, answered: ch.userInput)
                  else
                    const Text('Nhấn "Mới" để bắt đầu',
                        style: TextStyle(color: _muted, fontSize: 13)),
                ],

                const SizedBox(height: 12),

                // Progress dots
                if (ch.notes.isNotEmpty)
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    for (int i = 0; i < ch.notes.length; i++) ...[
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        width: i == ch.userInput.length ? 13 : 10,
                        height: i == ch.userInput.length ? 13 : 10,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i < ch.userInput.length
                              ? (ch.userInput[i].midi == ch.notes[i].midi ? _green : _red)
                              : i == ch.userInput.length ? _gold : _gold.withOpacity(0.2),
                          border: Border.all(color: _gold.withOpacity(0.6)),
                        ),
                      ),
                    ],
                  ]),
              ]),
            ),

            const SizedBox(height: 10),

            // Feedback
            Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                decoration: BoxDecoration(
                  color: ch.status == ChallengeStatus.success ? _green.withOpacity(0.1)
                      : ch.status == ChallengeStatus.failure ? _red.withOpacity(0.1)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: ch.status == ChallengeStatus.success
                      ? _green.withOpacity(0.4)
                      : ch.status == ChallengeStatus.failure ? _red.withOpacity(0.4)
                      : Colors.transparent),
                ),
                child: Text(
                  ch.feedback.isEmpty ? 'Sẵn sàng...' : ch.feedback,
                  style: TextStyle(
                    fontSize: 14,
                    color: ch.status == ChallengeStatus.success ? _green
                        : ch.status == ChallengeStatus.failure ? _red : _muted,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Piano
            Center(child: PianoKeyboard(
              onKey: (note) => ref.read(challengeProvider.notifier).onKey(note),
              flashMidi:    ch.flashKey,
              flashCorrect: ch.flashCorrect,
              showNames:    showNames,
            )).animate().fadeIn(delay: 150.ms),

            const SizedBox(height: 14),

            // AI Insight
            Container(
              padding: const EdgeInsets.all(11),
              decoration: const BoxDecoration(
                border: Border(left: BorderSide(color: _gold, width: 2)),
                color: Color(0x10C9A84C),
              ),
              child: Text(notifier.aiInsight(),
                  style: const TextStyle(fontSize: 12, color: _goldL, height: 1.5)),
            ),

            const SizedBox(height: 12),

            // Action buttons
            Row(children: [
              Expanded(child: OutlinedButton(
                onPressed: () => ref.read(challengeProvider.notifier).generate(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _muted,
                  side: const BorderSide(color: Color(0x30FFFFFF)),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: const Text('Bỏ qua', style: TextStyle(fontSize: 12)),
              )),
              const SizedBox(width: 10),
              Expanded(flex: 2, child: ElevatedButton(
                onPressed: ch.isDone || ch.status == ChallengeStatus.idle
                    ? () => ref.read(challengeProvider.notifier).generate()
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _gold,
                  foregroundColor: _bg,
                  disabledBackgroundColor: _gold.withOpacity(0.25),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: const Text('Thử thách mới',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1)),
              )),
            ]),

            const SizedBox(height: 8),
          ]),
        ),
      ),
    );
  }

  Widget _stat(String val, String lbl) => Column(children: [
    Text(val, style: const TextStyle(fontSize: 20, color: _goldL, fontWeight: FontWeight.w300)),
    Text(lbl, style: const TextStyle(fontSize: 9, color: _muted, letterSpacing: 1.5)),
  ]);

  Widget _modeTab(String label, ChallengeMode tabMode, bool active) {
    return GestureDetector(
      onTap: () {
        ref.read(currentModeProvider.notifier).state = tabMode;
        ref.read(challengeProvider.notifier).generate();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: active ? _gold.withOpacity(0.2) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: active ? _gold.withOpacity(0.7) : _gold.withOpacity(0.25)),
        ),
        child: Text(label, style: TextStyle(
            fontSize: 12, color: active ? _goldL : _muted)),
      ),
    );
  }
}
