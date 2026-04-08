import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';

// ── Settings ─────────────────────────────────────────────────────

final lockEnabledProvider = StateProvider<bool>((ref) => false);
final maxNotesProvider    = StateProvider<int>((ref) => 2);
final showNamesProvider   = StateProvider<bool>((ref) => true);
final blackKeysProvider   = StateProvider<bool>((ref) => false);
final aiModeProvider      = StateProvider<String>((ref) => 'adaptive');
final tempoProvider       = StateProvider<String>((ref) => 'normal');
final currentModeProvider = StateProvider<ChallengeMode>((ref) => ChallengeMode.listen);

// ── Stats ─────────────────────────────────────────────────────────

class StatsNotifier extends Notifier<UserStats> {
  @override
  UserStats build() => UserStats();

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    state = UserStats(
      totalAttempts:   p.getInt('total') ?? 0,
      correctAttempts: p.getInt('correct') ?? 0,
      streak:          p.getInt('streak') ?? 0,
      bestStreak:      p.getInt('best_streak') ?? 0,
      sessionCount:    p.getInt('sessions') ?? 0,
      recentHistory:   (p.getStringList('history') ?? [])
                           .map((s) => s == '1').toList(),
    );
  }

  Future<void> record(bool correct) async {
    final s = state;
    final newStreak  = correct ? s.streak + 1 : 0;
    final newHistory = [...s.recentHistory, correct];
    if (newHistory.length > 20) newHistory.removeAt(0);

    state = UserStats(
      totalAttempts:   s.totalAttempts + 1,
      correctAttempts: s.correctAttempts + (correct ? 1 : 0),
      streak:          newStreak,
      bestStreak:      max(s.bestStreak, newStreak),
      sessionCount:    s.sessionCount + 1,
      recentHistory:   newHistory,
    );

    final p = await SharedPreferences.getInstance();
    await p.setInt('total',       state.totalAttempts);
    await p.setInt('correct',     state.correctAttempts);
    await p.setInt('streak',      state.streak);
    await p.setInt('best_streak', state.bestStreak);
    await p.setInt('sessions',    state.sessionCount);
    await p.setStringList('history',
        state.recentHistory.map((b) => b ? '1' : '0').toList());
  }

  Future<void> reset() async {
    state = UserStats();
    final p = await SharedPreferences.getInstance();
    for (final k in ['total','correct','streak','best_streak','sessions','history']) {
      await p.remove(k);
    }
  }
}

final statsProvider = NotifierProvider<StatsNotifier, UserStats>(StatsNotifier.new);

// ── Challenge ─────────────────────────────────────────────────────

class ChallengeNotifier extends Notifier<ChallengeState> {
  final _rng = Random();

  @override
  ChallengeState build() => ChallengeState.idle();

  void generate() {
    final mode     = ref.read(currentModeProvider);
    final maxN     = ref.read(maxNotesProvider);
    final blacks   = ref.read(blackKeysProvider);
    final aiMode   = ref.read(aiModeProvider);
    final stats    = ref.read(statsProvider);

    final count = _smartCount(aiMode, maxN, stats);
    final pool  = blacks ? NoteConstants.allNotes : NoteConstants.whiteNotes;
    final notes = List.generate(count, (_) => pool[_rng.nextInt(pool.length)]);

    state = ChallengeState(
      notes:     notes,
      mode:      mode,
      userInput: [],
      status:    mode == ChallengeMode.listen
                   ? ChallengeStatus.waitingPlay
                   : ChallengeStatus.waitingInput,
      feedback:  mode == ChallengeMode.listen
                   ? 'Nhấn ▶ để nghe nốt nhạc'
                   : 'Nhìn khuông nhạc và bấm đúng thứ tự',
    );
  }

  int _smartCount(String mode, int max, UserStats stats) {
    if (mode == 'fixed' || stats.sessionCount < 3) return 1;
    final acc = stats.recentHistory.isEmpty ? 0.5
        : stats.recentHistory.where((x) => x).length / stats.recentHistory.length;
    if (mode == 'progressive') {
      return ((stats.sessionCount / 6).floor() + 1).clamp(1, max);
    }
    // adaptive
    if (acc >= 0.8) return min(max, (state.notes.length) + 1).clamp(1, max);
    if (acc >= 0.5) return min(max, 2);
    return 1;
  }

  void markPlayed() {
    state = state.copyWith(status: ChallengeStatus.waitingInput,
                           feedback: 'Hãy bấm ${state.notes.length} nốt vừa nghe...');
  }

  Future<void> onKey(MusicalNote note) async {
    if (state.status != ChallengeStatus.waitingInput) return;

    final idx      = state.userInput.length;
    final expected = state.notes[idx];
    final correct  = note.midi == expected.midi;
    final newInput = [...state.userInput, note];

    if (!correct) {
      // Wrong
      state = state.copyWith(
        userInput: newInput,
        status:    ChallengeStatus.failure,
        feedback:  'Sai! Đáp án: ${state.notes.map((n) => n.name).join(" → ")}',
        flashKey:  note.midi,
        flashCorrect: false,
      );
      await ref.read(statsProvider.notifier).record(false);
      return;
    }

    if (newInput.length == state.notes.length) {
      // All correct
      state = state.copyWith(
        userInput: newInput,
        status:    ChallengeStatus.success,
        feedback:  '✓ Chính xác!',
        flashKey:  note.midi,
        flashCorrect: true,
      );
      await ref.read(statsProvider.notifier).record(true);
    } else {
      state = state.copyWith(
        userInput: newInput,
        feedback:  '${newInput.length}/${state.notes.length} — tiếp tục...',
        flashKey:  note.midi,
        flashCorrect: true,
      );
    }
  }

  String aiInsight() {
    final stats = ref.read(statsProvider);
    if (stats.sessionCount == 0) return '🎹 Bắt đầu luyện tập — nhấn ▶ để nghe nốt đầu tiên!';
    final acc = stats.recentHistory.isEmpty ? 0.0
        : stats.recentHistory.where((x) => x).length / stats.recentHistory.length * 100;
    if (stats.streak >= 5) return '🔥 Chuỗi ${stats.streak} lần đúng! Bạn đang rất tập trung.';
    if (acc >= 80) return '🌟 Chính xác ${acc.toStringAsFixed(0)}%! Thử tăng số nốt lên nhé.';
    if (acc >= 55) return '📈 Tiến bộ tốt (${acc.toStringAsFixed(0)}%). Luyện đều đặn mỗi ngày!';
    return '💡 Bắt đầu với 1 nốt. Nghe kỹ → hát thầm → bấm. Kiên nhẫn nhé!';
  }
}

final challengeProvider =
    NotifierProvider<ChallengeNotifier, ChallengeState>(ChallengeNotifier.new);
