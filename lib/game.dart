import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum Outcome { destroy, damage, maintain, success, great }

class BladeDef {
  final String id;
  final int base, cost;
  const BladeDef(this.id, this.base, this.cost);
}

class MatDef {
  final String id;
  final double mult;
  final int cost;
  final Color color;
  const MatDef(this.id, this.mult, this.cost, this.color);
}

class RelicDef {
  final String id;
  final int rarity;
  final IconData icon;
  const RelicDef(this.id, this.rarity, this.icon);
}

const blades = [BladeDef('dagger', 10, 0), BladeDef('short', 18, 0), BladeDef('long', 30, 150), BladeDef('great', 48, 400)];
const mats = [
  MatDef('iron', 1.0, 0, Color(0xFF8A8784)),
  MatDef('steel', 1.4, 120, Color(0xFFB9C2CC)),
  MatDef('mythril', 2.0, 350, Color(0xFF6FD0E0)),
];
const relicDefs = [
  RelicDef('fortune', 1, Icons.casino),
  RelicDef('ironheart', 2, Icons.shield),
  RelicDef('ember', 1, Icons.local_fire_department),
  RelicDef('gilded', 2, Icons.workspace_premium),
  RelicDef('scale', 3, Icons.auto_awesome),
  RelicDef('bellows', 2, Icons.hourglass_bottom),
  RelicDef('greed', 1, Icons.savings),
  RelicDef('steady', 1, Icons.back_hand),
];

BladeDef bladeOf(String id) => blades.firstWhere((b) => b.id == id, orElse: () => blades[0]);
MatDef matOf(String id) => mats.firstWhere((m) => m.id == id, orElse: () => mats[0]);

class Sword {
  String blade, mat;
  int value, damage;
  bool broken;
  Sword(this.blade, this.mat, this.value, {this.damage = 0, this.broken = false});
  Map<String, dynamic> toJson() => {'b': blade, 'm': mat, 'v': value, 'd': damage, 'x': broken};
  factory Sword.fromJson(Map<String, dynamic> j) =>
      Sword(j['b'] as String, j['m'] as String, j['v'] as int, damage: j['d'] as int, broken: j['x'] as bool);
}

class Game extends ChangeNotifier {
  static const days = 21;
  final _rng = Random();
  SharedPreferences? _p;
  final langN = ValueNotifier<String>('ar');
  String get lang => langN.value;
  bool sound = true, haptics = true;

  // meta progress
  int coins = 0, best = 0;
  Set<String> ub = {'dagger', 'short'}, um = {'iron'}, disc = {};

  // run state
  bool active = false, endless = false, victoryPending = false;
  int day = 1, strikes = 0, fLeft = 0, runCoins = 0;
  double charge = 0;
  bool shield = false;
  Sword? sword;
  List<String> relics = [];

  // last finished run summary
  bool sWin = false;
  int sDay = 0, sCoins = 0, sRelics = 0;

  bool has(String id) => relics.contains(id);
  int get maxStrikes => 12 + (has('bellows') ? 3 : 0);
  int get req => (25 + 12 * (day - 1) + 0.9 * pow(day - 1, 2)).round();
  int get baseValue => (bladeOf(sword!.blade).base * matOf(sword!.mat).mult).round();
  bool get frenzyOn => fLeft > 0;
  bool get canHit => active && sword != null && !sword!.broken && strikes > 0;
  bool get canPay => active && sword != null && !sword!.broken && sword!.value >= req;
  bool get canFeed => active && sword != null && !sword!.broken && sword!.value >= 15;
  bool get dead => active && !canPay && (strikes <= 0 || (sword!.broken && strikes < 2));

  Future<void> load() async {
    try {
      _p = await SharedPreferences.getInstance();
      final m = _p!.getString('meta');
      if (m != null && m.isNotEmpty) {
        final j = jsonDecode(m) as Map<String, dynamic>;
        coins = j['coins'] as int;
        best = j['best'] as int;
        ub = Set<String>.from(j['ub'] as List);
        um = Set<String>.from(j['um'] as List);
        disc = Set<String>.from(j['disc'] as List);
        langN.value = j['lang'] as String;
        sound = j['sound'] as bool;
        haptics = j['haptics'] as bool;
      }
      final r = _p!.getString('run');
      if (r != null && r.isNotEmpty) {
        final j = jsonDecode(r) as Map<String, dynamic>;
        endless = j['endless'] as bool;
        day = j['day'] as int;
        strikes = j['strikes'] as int;
        fLeft = j['fLeft'] as int;
        runCoins = j['runCoins'] as int;
        charge = (j['charge'] as num).toDouble();
        shield = j['shield'] as bool;
        sword = Sword.fromJson(j['sword'] as Map<String, dynamic>);
        relics = List<String>.from(j['relics'] as List);
        active = true;
      }
    } catch (_) {
      active = false;
    }
    notifyListeners();
  }

  void save() {
    final p = _p;
    if (p == null) return;
    try {
      p.setString('meta', jsonEncode({
        'coins': coins, 'best': best, 'ub': ub.toList(), 'um': um.toList(), 'disc': disc.toList(),
        'lang': lang, 'sound': sound, 'haptics': haptics,
      }));
      p.setString(
          'run',
          active && sword != null
              ? jsonEncode({
                  'endless': endless, 'day': day, 'strikes': strikes, 'fLeft': fLeft, 'runCoins': runCoins,
                  'charge': charge, 'shield': shield, 'sword': sword!.toJson(), 'relics': relics,
                })
              : '');
    } catch (_) {}
  }

  void setLang(String l) {
    langN.value = l;
    save();
    notifyListeners();
  }

  void setSound(bool v) {
    sound = v;
    save();
    notifyListeners();
  }

  void setHaptics(bool v) {
    haptics = v;
    save();
    notifyListeners();
  }

  void resetAll() {
    coins = 0;
    best = 0;
    ub = {'dagger', 'short'};
    um = {'iron'};
    disc = {};
    active = false;
    sword = null;
    save();
    notifyListeners();
  }

  void startRun(bool endlessMode, String blade, String mat) {
    endless = endlessMode;
    day = 1;
    runCoins = 0;
    relics = [];
    charge = 0;
    fLeft = 0;
    shield = false;
    victoryPending = false;
    sword = Sword(blade, mat, 0);
    sword!.value = baseValue;
    strikes = maxStrikes;
    active = true;
    save();
    notifyListeners();
  }

  double _gain(Sword s, double pct, int minV) {
    final m = 1 + (has('gilded') ? 0.2 : 0) + (fLeft > 0 ? 0.25 : 0);
    final int base = max<int>(minV, (s.value * pct).round());
    return base.toDouble() * m;
  }

  Outcome? hit() {
    if (!canHit) return null;
    final s = sword!;
    strikes--;
    final w = <Outcome, double>{
      Outcome.destroy: max(1.0, 8.0 + day * 0.4 - (has('ironheart') ? 5.0 : 0.0)),
      Outcome.damage: max(2.0, 17.0 - (has('steady') ? 8.0 : 0.0)),
      Outcome.maintain: 20.0,
      Outcome.success: 40.0 + (has('fortune') ? 8.0 : 0.0),
      Outcome.great: 15.0 + (has('fortune') ? 4.0 : 0.0),
    };
    final tot = w.values.fold(0.0, (a, b) => a + b);
    var r = _rng.nextDouble() * tot;
    var o = Outcome.great;
    for (final e in w.entries) {
      if (r < e.value) {
        o = e.key;
        break;
      }
      r -= e.value;
    }
    if (fLeft > 0 && (o == Outcome.destroy || o == Outcome.damage)) o = Outcome.maintain;
    switch (o) {
      case Outcome.destroy:
        if (has('scale') && !shield) {
          shield = true;
          s.value = (s.value * 0.85).round();
          s.damage++;
          o = Outcome.damage;
        } else {
          s.value = 0;
          s.broken = true;
        }
        break;
      case Outcome.damage:
        s.value = (s.value * 0.85).round();
        s.damage++;
        break;
      case Outcome.maintain:
        break;
      case Outcome.success:
        s.value += _gain(s, 0.18, 4).round();
        break;
      case Outcome.great:
        s.value += _gain(s, 0.40, 8).round();
        break;
    }
    if (fLeft > 0) {
      fLeft--;
    } else {
      charge = min(1.0, charge + 0.14 * (has('ember') ? 1.5 : 1.0));
    }
    save();
    notifyListeners();
    return o;
  }

  void activateFrenzy() {
    if (charge >= 1 && fLeft == 0 && active) {
      fLeft = 4;
      charge = 0;
      save();
      notifyListeners();
    }
  }

  void reforge() {
    if (sword == null || !sword!.broken || strikes < 2) return;
    strikes -= 2;
    sword!.value = baseValue;
    sword!.broken = false;
    sword!.damage = 0;
    save();
    notifyListeners();
  }

  /// Returns coins gained, or -1 if the sword is not worth enough.
  int pay() {
    if (!canPay) return -1;
    final gain = ((sword!.value / 8) * (has('greed') ? 1.25 : 1.0)).round();
    coins += gain;
    runCoins += gain;
    day++;
    if (!endless && day > days) {
      victoryPending = true;
    } else {
      sword!.value = baseValue;
      sword!.damage = 0;
      sword!.broken = false;
      strikes = maxStrikes;
      shield = false;
      fLeft = 0;
    }
    save();
    notifyListeners();
    return gain;
  }

  List<RelicDef> machineOffer() {
    final pool = relicDefs.where((r) => !relics.contains(r.id)).toList()..shuffle(_rng);
    return pool.take(3).toList();
  }

  void takeRelic(RelicDef? r) {
    if (!canFeed) return;
    if (r != null) {
      relics.add(r.id);
      disc.add(r.id);
      if (r.id == 'bellows') strikes += 3;
    } else {
      final g = sword!.value;
      coins += g;
      runCoins += g;
    }
    sword!.value = baseValue;
    sword!.damage = 0;
    save();
    notifyListeners();
  }

  void finishRun(bool win) {
    final bonus = win ? 200 : day * 5;
    coins += bonus;
    runCoins += bonus;
    best = max(best, win ? days : day - 1);
    sWin = win;
    sDay = win ? days : day - 1;
    sCoins = runCoins;
    sRelics = relics.length;
    active = false;
    victoryPending = false;
    sword = null;
    save();
    notifyListeners();
  }

  bool unlockBlade(String id) {
    final b = bladeOf(id);
    if (ub.contains(id) || coins < b.cost) return false;
    coins -= b.cost;
    ub.add(id);
    save();
    notifyListeners();
    return true;
  }

  bool unlockMat(String id) {
    final m = matOf(id);
    if (um.contains(id) || coins < m.cost) return false;
    coins -= m.cost;
    um.add(id);
    save();
    notifyListeners();
    return true;
  }
}
