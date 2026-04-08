import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/models.dart';
import '../services/audio_service.dart';

class PianoKeyboard extends StatefulWidget {
  final Function(MusicalNote) onKey;
  final int?  flashMidi;
  final bool  flashCorrect;
  final bool  showNames;

  const PianoKeyboard({
    super.key,
    required this.onKey,
    this.flashMidi,
    this.flashCorrect = true,
    this.showNames = true,
  });

  @override
  State<PianoKeyboard> createState() => _PianoKeyboardState();
}

class _PianoKeyboardState extends State<PianoKeyboard>
    with SingleTickerProviderStateMixin {
  final Set<int> _pressed = {};

  static const _white = Color(0xFFFAF7F0);
  static const _black = Color(0xFF1C1C28);
  static const _green = Color(0xFF2ECC71);
  static const _red   = Color(0xFFE74C3C);
  static const _gold  = Color(0xFFC9A84C);

  // White key: width=40, height=120; Black: width=26, height=76
  // Black key left offsets (from left edge of key container)
  // 7 white keys → total width = 7*40 = 280
  static const _blackOffsets = {61: 27.0, 63: 67.0, 66: 147.0, 68: 187.0, 70: 227.0};
  static const _whiteKeys = NoteConstants.whiteNotes;
  static const _blackNotes = [
    MusicalNote('C#4',61,true,-2), MusicalNote('D#4',63,true,-1),
    MusicalNote('F#4',66,true, 1), MusicalNote('G#4',68,true, 2),
    MusicalNote('A#4',70,true, 3),
  ];

  void _tap(MusicalNote note) {
    HapticFeedback.lightImpact();
    AudioService.playNote(note.midi);
    setState(() => _pressed.add(note.midi));
    Future.delayed(const Duration(milliseconds: 120),
        () => mounted ? setState(() => _pressed.remove(note.midi)) : null);
    widget.onKey(note);
  }

  Color _whiteColor(int midi) {
    if (widget.flashMidi == midi) {
      return widget.flashCorrect ? _green.withOpacity(0.6) : _red.withOpacity(0.5);
    }
    return _pressed.contains(midi) ? const Color(0xFFD4C5A9) : _white;
  }

  Color _blackColor(int midi) {
    if (widget.flashMidi == midi) {
      return widget.flashCorrect ? const Color(0xFF1A6B3A) : const Color(0xFF7A1A1A);
    }
    return _pressed.contains(midi) ? const Color(0xFF4A4A6A) : _black;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0A0A14),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _gold.withOpacity(0.35)),
      ),
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('C4 — C5', style: TextStyle(
            fontSize: 9, letterSpacing: 2.5,
            color: Colors.white.withOpacity(0.3))),
        const SizedBox(height: 7),
        SizedBox(
          height: 124,
          child: Stack(children: [
            // White keys row
            Row(children: _whiteKeys.map((n) => _WhiteKey(
              note: n,
              color: _whiteColor(n.midi),
              showName: widget.showNames,
              onTap: () => _tap(n),
            )).toList()),
            // Black keys
            ..._blackNotes.map((n) {
              final left = _blackOffsets[n.midi]!;
              return Positioned(
                left: left,
                top: 0,
                child: _BlackKey(
                  note: n,
                  color: _blackColor(n.midi),
                  onTap: () => _tap(n),
                ),
              );
            }),
          ]),
        ),
      ]),
    );
  }
}

class _WhiteKey extends StatelessWidget {
  final MusicalNote note;
  final Color color;
  final bool showName;
  final VoidCallback onTap;
  const _WhiteKey({required this.note, required this.color,
      required this.showName, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 80),
      width: 40, height: 120,
      decoration: BoxDecoration(
        color: color,
        border: Border.all(color: Colors.grey.shade400, width: 0.5),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(5)),
        boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 3, offset: const Offset(1,3))],
      ),
      alignment: Alignment.bottomCenter,
      padding: const EdgeInsets.only(bottom: 5),
      child: showName ? Text(note.name.replaceAll(RegExp(r'\d'), ''),
          style: const TextStyle(fontSize: 9, color: Color(0xFF888888))) : null,
    ),
  );
}

class _BlackKey extends StatelessWidget {
  final MusicalNote note;
  final Color color;
  final VoidCallback onTap;
  const _BlackKey({required this.note, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 60),
      width: 26, height: 76,
      decoration: BoxDecoration(
        color: color,
        border: Border.all(color: Colors.black, width: 1),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(4)),
        boxShadow: [BoxShadow(color: Colors.black54, blurRadius: 4, offset: const Offset(1,4))],
      ),
    ),
  );
}
