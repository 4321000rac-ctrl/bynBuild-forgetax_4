import 'dart:math';
import 'package:flutter/material.dart';
import 'game.dart';

class Spark {
  double x, y, vx, vy, life;
  Color c;
  Spark(this.x, this.y, this.vx, this.vy, this.life, this.c);
}

class Repaint extends ChangeNotifier {
  void ping() => notifyListeners();
}

class Vis {
  double clock = 0, lastHit = -10, flash = 0;
  Color flashC = Colors.orange;
  final sparks = <Spark>[];
  final embers = <Spark>[];
  final _r = Random();

  void hit(Color c, int n) {
    lastHit = clock;
    flash = 1;
    flashC = c;
    for (var i = 0; i < n; i++) {
      sparks.add(Spark(0.50 + _r.nextDouble() * 0.08, 0.60, (_r.nextDouble() - 0.5) * 1.6,
          -0.3 - _r.nextDouble() * 0.9, 1, i.isEven ? const Color(0xFFFFB347) : c));
    }
  }

  void update(double dt) {
    clock += dt;
    flash = max(0.0, flash - dt * 2.5);
    for (final s in sparks) {
      s.x += s.vx * dt;
      s.y += s.vy * dt;
      s.vy += 1.6 * dt;
      s.life -= dt * 1.6;
    }
    sparks.removeWhere((s) => s.life <= 0);
    if (_r.nextDouble() < 0.25) {
      embers.add(Spark(0.05 + _r.nextDouble() * 0.2, 0.5, (_r.nextDouble() - 0.3) * 0.08,
          -0.08 - _r.nextDouble() * 0.12, 1, const Color(0xFFFF9A3C)));
    }
    for (final e in embers) {
      e.x += e.vx * dt;
      e.y += e.vy * dt;
      e.life -= dt * 0.35;
    }
    embers.removeWhere((e) => e.life <= 0);
  }
}

class ForgePainter extends CustomPainter {
  final Game g;
  final Vis v;
  ForgePainter(this.g, this.v, Listenable repaint) : super(repaint: repaint);

  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    final full = Offset.zero & s;
    c.drawRect(
        full,
        Paint()
          ..shader = const LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF14110F), Color(0xFF2A211B)])
              .createShader(full));
    // stone bricks
    final bp = Paint()
      ..color = const Color(0x33000000)
      ..strokeWidth = 2;
    final rowH = h * 0.66 / 9;
    for (var r = 0; r < 9; r++) {
      final y = rowH * r;
      c.drawLine(Offset(0, y), Offset(w, y), bp);
      for (var x = (r % 2) * 40.0; x < w; x += 80) {
        c.drawLine(Offset(x, y), Offset(x, y + rowH), bp);
      }
    }
    // furnace glow
    final fc = Offset(w * 0.14, h * 0.5);
    final glow = 0.35 + 0.08 * sin(v.clock * 9);
    c.drawCircle(
        fc,
        w * 0.7,
        Paint()
          ..shader = RadialGradient(colors: [const Color(0xFFE8782A).withOpacity(glow), const Color(0x00E8782A)])
              .createShader(Rect.fromCircle(center: fc, radius: w * 0.7)));
    // furnace body
    final fr = RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.02, h * 0.33, w * 0.24, h * 0.3), const Radius.circular(10));
    c.drawRRect(fr, Paint()..color = const Color(0xFF0D0A09));
    c.drawRRect(
        fr,
        Paint()
          ..color = const Color(0xFF4A3B30)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4);
    for (var i = 0; i < 4; i++) {
      final bx = w * (0.07 + i * 0.058);
      final fh = h * (0.09 + 0.03 * sin(v.clock * 8 + i * 1.7));
      final by = h * 0.62;
      final path = Path()
        ..moveTo(bx - w * 0.03, by)
        ..quadraticBezierTo(bx - w * 0.012, by - fh * 0.6, bx, by - fh)
        ..quadraticBezierTo(bx + w * 0.018, by - fh * 0.5, bx + w * 0.03, by)
        ..close();
      c.drawPath(path, Paint()..color = i.isEven ? const Color(0xFFE8782A) : const Color(0xFFFFB347));
    }
    // floor
    c.drawRect(Rect.fromLTWH(0, h * 0.66, w, h * 0.34), Paint()..color = const Color(0xFF1B1613));
    // anvil
    final cx = w * 0.55, ty = h * 0.64, aw = w * 0.46;
    final a = Path()
      ..moveTo(cx - aw / 2 - w * 0.1, ty)
      ..lineTo(cx + aw / 2, ty)
      ..lineTo(cx + aw / 2, ty + h * 0.04)
      ..lineTo(cx + aw * 0.2, ty + h * 0.04)
      ..lineTo(cx + aw * 0.2, ty + h * 0.11)
      ..lineTo(cx + aw * 0.32, ty + h * 0.11)
      ..lineTo(cx + aw * 0.32, ty + h * 0.155)
      ..lineTo(cx - aw * 0.32, ty + h * 0.155)
      ..lineTo(cx - aw * 0.32, ty + h * 0.11)
      ..lineTo(cx - aw * 0.2, ty + h * 0.11)
      ..lineTo(cx - aw * 0.2, ty + h * 0.04)
      ..lineTo(cx - aw / 2, ty + h * 0.04)
      ..close();
    final ar = Rect.fromLTWH(cx - aw / 2, ty, aw, h * 0.16);
    c.drawPath(
        a,
        Paint()
          ..shader = const LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF5E5A57), Color(0xFF2B2826)])
              .createShader(ar));
    c.drawLine(Offset(cx - aw / 2 - w * 0.1, ty), Offset(cx + aw / 2, ty),
        Paint()
          ..color = const Color(0xFF9A9693)
          ..strokeWidth = 3);

    if (g.sword != null) _sword(c, w, h, ty, cx);
    _hammer(c, w, h, ty, cx);

    for (final e in v.embers) {
      c.drawCircle(Offset(e.x * w, e.y * h), 1.8, Paint()..color = e.c.withOpacity(e.life.clamp(0.0, 1.0)));
    }
    for (final p in v.sparks) {
      c.drawCircle(Offset(p.x * w, p.y * h), 2.6, Paint()..color = p.c.withOpacity(p.life.clamp(0.0, 1.0)));
    }
    if (v.flash > 0) c.drawRect(full, Paint()..color = v.flashC.withOpacity(0.2 * v.flash));
    if (g.frenzyOn) {
      c.drawRect(
          full,
          Paint()
            ..shader = RadialGradient(radius: 0.95, colors: [
              const Color(0x00E8782A),
              const Color(0x00E8782A),
              const Color(0x55FF4A1F),
            ], stops: const [0, 0.6, 1])
                .createShader(full));
    }
  }

  void _sword(Canvas c, double w, double h, double ty, double cx) {
    final s = g.sword!;
    final bi = blades.indexWhere((b) => b.id == s.blade);
    final bw = w * (0.018 + 0.006 * (bi < 0 ? 0 : bi));
    final len = w * 0.44;
    final mat = matOf(s.mat);
    final since = v.clock - v.lastHit;
    final heat = max(g.frenzyOn ? 0.7 : 0.0, 1 - since / 1.2).clamp(0.0, 1.0).toDouble();
    final col = Color.lerp(mat.color, const Color(0xFFFF7A1F), heat * 0.8)!;
    final vib = exp(-since * 6) * sin(v.clock * 70) * bw * 0.15;
    c.save();
    c.translate(cx, ty - bw + vib);
    final gx = -len / 2 + len * 0.2 + bw * 0.3;
    // grip, pommel, guard
    c.drawRect(Rect.fromLTRB(-len / 2, -bw * 0.45, gx - bw * 0.3, bw * 0.45), Paint()..color = const Color(0xFF3B2E25));
    c.drawCircle(Offset(-len / 2, 0), bw * 0.7, Paint()..color = const Color(0xFFD9A441));
    c.drawRect(Rect.fromLTRB(gx - bw * 0.6, -bw * 1.6, gx, bw * 1.6), Paint()..color = const Color(0xFFD9A441));
    final tip = len / 2;
    final blade = Path();
    if (!s.broken) {
      blade
        ..moveTo(gx, -bw)
        ..lineTo(tip - len * 0.12, -bw)
        ..lineTo(tip, 0)
        ..lineTo(tip - len * 0.12, bw)
        ..lineTo(gx, bw)
        ..close();
    } else {
      final x1 = gx + (tip - gx) * 0.35;
      blade
        ..moveTo(gx, -bw)
        ..lineTo(x1, -bw)
        ..lineTo(x1 - bw * 0.5, -bw * 0.3)
        ..lineTo(x1 + bw * 0.2, bw * 0.3)
        ..lineTo(x1 - bw * 0.3, bw)
        ..lineTo(gx, bw)
        ..close();
    }
    if (heat > 0.2) {
      c.drawPath(
          blade,
          Paint()
            ..color = const Color(0xFFFF7A1F).withOpacity(heat * 0.6)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12));
    }
    c.drawPath(blade, Paint()..color = col);
    if (!s.broken) {
      c.drawLine(Offset(gx, -bw * 0.3), Offset(tip - len * 0.14, -bw * 0.3),
          Paint()
            ..color = Colors.white.withOpacity(0.28)
            ..strokeWidth = 2);
      final crack = Paint()
        ..color = const Color(0xFF14110F)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      for (var i = 0; i < min(s.damage, 4); i++) {
        final x = gx + (i + 1) * (tip - gx) / 5;
        c.drawPath(
            Path()
              ..moveTo(x, -bw)
              ..lineTo(x + bw * 0.4, -bw * 0.2)
              ..lineTo(x - bw * 0.3, bw * 0.3)
              ..lineTo(x + bw * 0.2, bw),
            crack);
      }
    } else {
      final x1 = gx + (tip - gx) * 0.35;
      final plen = (tip - x1) * 0.9;
      c.save();
      c.translate(len * 0.18, bw * 0.8);
      c.rotate(0.35);
      c.drawPath(
          Path()
            ..moveTo(0, -bw * 0.3)
            ..lineTo(plen - len * 0.1, -bw)
            ..lineTo(plen, 0)
            ..lineTo(plen - len * 0.1, bw)
            ..lineTo(0, bw * 0.8)
            ..close(),
          Paint()..color = mat.color.withOpacity(0.85));
      c.restore();
    }
    c.restore();
  }

  void _hammer(Canvas c, double w, double h, double ty, double cx) {
    final px = cx + w * 0.30, py = ty - h * 0.25;
    final lh = w * 0.34;
    const phiRaised = -0.6;
    final phiImpact = asin(((ty - h * 0.05 - py) / lh).clamp(0.0, 1.0));
    final p = (v.clock - v.lastHit) / 0.45;
    double phi;
    if (p < 0 || p >= 1) {
      phi = phiRaised + 0.04 * sin(v.clock * 2);
    } else if (p < 0.35) {
      final k = p / 0.35;
      phi = phiRaised + (phiImpact - phiRaised) * k * k;
    } else {
      phi = phiImpact + (phiRaised - phiImpact) * ((p - 0.35) / 0.65);
    }
    c.save();
    c.translate(px, py);
    c.rotate(pi - phi);
    c.drawRect(Rect.fromLTWH(0, -w * 0.012, lh, w * 0.024), Paint()..color = const Color(0xFF5A4030));
    c.drawRect(Rect.fromCenter(center: Offset(lh, 0), width: w * 0.075, height: h * 0.1), Paint()..color = const Color(0xFF55524F));
    c.drawRect(
        Rect.fromCenter(center: Offset(lh, 0), width: w * 0.075, height: h * 0.1),
        Paint()
          ..color = const Color(0xFF9A9693)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
    c.restore();
  }

  @override
  bool shouldRepaint(covariant ForgePainter old) => true;
}
