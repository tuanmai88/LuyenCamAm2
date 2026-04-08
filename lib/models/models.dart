import 'dart:math';

enum ChallengeMode   { listen, read }
enum ChallengeStatus { idle, waitingPlay, waitingInput, success, failure }

// ── Musical note ─────────────────────────────────────────────────

class MusicalNote {
  final String name;
  final int    midi;
  final bool   isBlack;
  final int    staffStep; // diatonic step from E4 (bottom line)

  const MusicalNote(this.name, this.midi, this.isBlack, this.staffStep);

  double get frequency => 440.0 * _pow2((midi - 69) / 12.0);

  static double _pow2(double e) => e >= 0 ? _pos(e) : 1.0 / _pos(-e);
  static double _pos(double e) {
    double r = 1, b = 2;
    for (int i = 0; i < e.floor(); i++) r *= b;
    return r * (1 + (e - e.floor()) * 0.6931);
  }

  @override
  bool operator ==(Object o) => o is MusicalNote && o.midi == midi;
  @override
  int get hashCode => midi;
}

class NoteConstants {
  static const whiteNotes = [
    MusicalNote('C4',  60, false, -2),
    MusicalNote('D4',  62, false, -1),
    MusicalNote('E4',  64, false,  0),
    MusicalNote('F4',  65, false,  1),
    MusicalNote('G4',  67, false,  2),
    MusicalNote('A4',  69, false,  3),
    MusicalNote('B4',  71, false,  4),
    MusicalNote('C5',  72, false,  5),
  ];

  static const allNotes = [
    MusicalNote('C4',  60, false, -2),
    MusicalNote('C#4', 61, true,  -2),
    MusicalNote('D4',  62, false, -1),
    MusicalNote('D#4', 63, true,  -1),
    MusicalNote('E4',  64, false,  0),
    MusicalNote('F4',  65, false,  1),
    MusicalNote('F#4', 66, true,   1),
    MusicalNote('G4',  67, false,  2),
    MusicalNote('G#4', 68, true,   2),
    MusicalNote('A4',  69, false,  3),
    MusicalNote('A#4', 70, true,   3),
    MusicalNote('B4',  71, false,  4),
    MusicalNote('C5',  72, false,  5),
  ];
}

// ── User stats ───────────────────────────────────────────────────

class UserStats {
  final int  totalAttempts;
  final int  correctAttempts;
  final int  streak;
  final int  bestStreak;
  final int  sessionCount;
  final List<bool> recentHistory;

  const UserStats({
    this.totalAttempts   = 0,
    this.correctAttempts = 0,
    this.streak          = 0,
    this.bestStreak      = 0,
    this.sessionCount    = 0,
    this.recentHistory   = const [],
  });

  double get accuracy => totalAttempts > 0
      ? correctAttempts / totalAttempts * 100 : 0;

  String get levelLabel {
    if (sessionCount >= 50 && accuracy >= 80) return 'Lv.5 Bậc thầy 🎹';
    if (sessionCount >= 25 && accuracy >= 70) return 'Lv.4 Nâng cao 🎸';
    if (sessionCount >= 10 && accuracy >= 60) return 'Lv.3 Trung cấp 🎶';
    if (sessionCount >= 5)                    return 'Lv.2 Phát triển 🎵';
    return 'Lv.1 Mới bắt đầu 🌱';
  }
}

// ── Challenge state ───────────────────────────────────────────────

class ChallengeState {
  final List<MusicalNote> notes;
  final List<MusicalNote> userInput;
  final ChallengeMode     mode;
  final ChallengeStatus   status;
  final String            feedback;
  final int?              flashKey;
  final bool              flashCorrect;

  const ChallengeState({
    required this.notes,
    required this.userInput,
    required this.mode,
    required this.status,
    required this.feedback,
    this.flashKey,
    this.flashCorrect = true,
  });

  factory ChallengeState.idle() => const ChallengeState(
    notes: [], userInput: [], mode: ChallengeMode.listen,
    status: ChallengeStatus.idle, feedback: '',
  );

  ChallengeState copyWith({
    List<MusicalNote>? notes,
    List<MusicalNote>? userInput,
    ChallengeMode?     mode,
    ChallengeStatus?   status,
    String?            feedback,
    int?               flashKey,
    bool?              flashCorrect,
  }) => ChallengeState(
    notes:        notes        ?? this.notes,
    userInput:    userInput    ?? this.userInput,
    mode:         mode         ?? this.mode,
    status:       status       ?? this.status,
    feedback:     feedback     ?? this.feedback,
    flashKey:     flashKey,
    flashCorrect: flashCorrect ?? this.flashCorrect,
  );

  bool get isWaiting => status == ChallengeStatus.waitingInput;
  bool get isDone    => status == ChallengeStatus.success ||
                        status == ChallengeStatus.failure;
}
