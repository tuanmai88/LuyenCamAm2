import 'package:flutter/material.dart';
import '../models/models.dart';

class MusicalStaff extends StatelessWidget {
  final List<MusicalNote> notes;
  final List<MusicalNote> answered;

  const MusicalStaff({super.key, required this.notes, this.answered = const []});

  @override
  Widget build(BuildContext context) => Container(
    height: 96,
    decoration: BoxDecoration(
      color: const Color(0xFF12121F),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: const Color(0x40C9A84C)),
    ),
    child: CustomPaint(
      size: const Size(double.infinity, 96),
      painter: _StaffPainter(notes: notes, answered: answered),
    ),
  );
}

class _StaffPainter extends CustomPainter {
  final List<MusicalNote> notes;
  final List<MusicalNote> answered;

  _StaffPainter({required this.notes, required this.answered});

  static const _lineSpacing = 8.0;
  static const _staffTop    = 22.0; // top line y
  static const _clefW       = 38.0;

  // Y position: E4=bottom line, each step=4px
  double _noteY(MusicalNote n) =>
      _staffTop + 4 * _lineSpacing - n.staffStep * (_lineSpacing / 2);

  @override
  void paint(Canvas c, Size size) {
    final linePaint  = Paint()..color = const Color(0xFF4A4A6A)..strokeWidth = 0.8;
    final notePaint  = Paint()..color = const Color(0xFFE8C97A)..style = PaintingStyle.fill;
    final greenPaint = Paint()..color = const Color(0xFF2ECC71)..style = PaintingStyle.fill;
    final stemPaint  = Paint()..color = const Color(0xFFE8C97A)..strokeWidth = 1.4;

    final right = size.width - 10;

    // 5 staff lines
    for (int i = 0; i < 5; i++) {
      final y = _staffTop + i * _lineSpacing;
      c.drawLine(Offset(_clefW - 4, y), Offset(right, y), linePaint);
    }

    // Treble clef (text glyph)
    final clefPainter = TextPainter(
      text: const TextSpan(text: '𝄞',
          style: TextStyle(fontSize: 40, color: Color(0xFFC9A84C))),
      textDirection: TextDirection.ltr,
    )..layout();
    clefPainter.paint(c, const Offset(4, _staffTop - 8));

    if (notes.isEmpty) return;

    final spacing = (right - _clefW - 16) / (notes.length + 1);

    for (int i = 0; i < notes.length; i++) {
      final n  = notes[i];
      final x  = _clefW + 10 + spacing * (i + 1);
      final y  = _noteY(n);
      final ok = i < answered.length && answered[i].midi == n.midi;
      final paint = ok ? greenPaint : notePaint;

      // Ledger line for C4
      if (n.midi == 60 || n.midi == 61) {
        c.drawLine(Offset(x - 9, _staffTop + 4 * _lineSpacing + _lineSpacing),
                   Offset(x + 9, _staffTop + 4 * _lineSpacing + _lineSpacing),
                   linePaint);
      }

      // Accidental
      if (n.isBlack) {
        final tp = TextPainter(
          text: TextSpan(text: '♯',
              style: TextStyle(fontSize: 11, color: paint.color)),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(c, Offset(x - 16, y - 6));
      }

      // Note head
      c.save();
      c.translate(x, y);
      c.rotate(-0.25);
      c.drawOval(Rect.fromCenter(center: Offset.zero, width: 11, height: 8), paint);
      c.restore();

      // Stem
      c.drawLine(Offset(x + 5, y), Offset(x + 5, y - 26), stemPaint);
    }
  }

  @override
  bool shouldRepaint(_StaffPainter old) =>
      old.notes != notes || old.answered != answered;
}
