import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'game.dart';
import 'i18n.dart';
import 'painter.dart';

final game = Game();
String t(String k) => tr(game.lang, k);

const kGold = Color(0xFFD9A441), kParch = Color(0xFFD8C7A5), kOrange = Color(0xFFE8782A);
const kBg = Color(0xFF14110F), kPanel = Color(0xFF1F1A17), kBrown = Color(0xFF3B2E25);
const kRarity = [Color(0xFF9A9693), Color(0xFF6FA05A), Color(0xFF3E7BC4), Color(0xFF9B59B6), Color(0xFFD9A441)];

ButtonStyle forgeStyle({Color bg = kBrown}) => FilledButton.styleFrom(
      backgroundColor: bg,
      foregroundColor: kParch,
      minimumSize: const Size(0, 54),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6), side: const BorderSide(color: kGold, width: 1.2)),
      textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
    );

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String>(
        valueListenable: game.langN,
        builder: (c, lang, _) => MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Embertithe',
          theme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.dark,
            scaffoldBackgroundColor: kBg,
            colorScheme: ColorScheme.fromSeed(seedColor: kOrange, brightness: Brightness.dark).copyWith(surface: kPanel),
          ),
          builder: (c, child) =>
              Directionality(textDirection: lang == 'ar' ? TextDirection.rtl : TextDirection.ltr, child: child!),
          home: const Boot(),
        ),
      );
}

class Boot extends StatefulWidget {
  const Boot({super.key});
  @override
  State<Boot> createState() => _BootState();
}

class _BootState extends State<Boot> {
  late final Future<void> f = game.load();
  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
        future: f,
        builder: (c, s) {
          if (s.connectionState != ConnectionState.done) {
            return Scaffold(
                body: Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.local_fire_department, color: kOrange, size: 64),
              const SizedBox(height: 16),
              Text(t('loading'), style: const TextStyle(color: kParch)),
              const SizedBox(height: 16),
              const SizedBox(width: 120, child: LinearProgressIndicator(color: kOrange)),
            ])));
          }
          return const MenuPage();
        },
      );
}

void sfx([bool heavy = false]) {
  if (game.sound) SystemSound.play(heavy ? SystemSoundType.alert : SystemSoundType.click);
}

void buzz(bool heavy) {
  if (!game.haptics) return;
  heavy ? HapticFeedback.heavyImpact() : HapticFeedback.lightImpact();
}

void toast(BuildContext c, String m) {
  ScaffoldMessenger.of(c).hideCurrentSnackBar();
  ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m), duration: const Duration(seconds: 2)));
}

// ---------------------------------------------------------------- MENU
class MenuPage extends StatelessWidget {
  const MenuPage({super.key});

  Widget _btn(BuildContext c, String label, IconData icon, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(style: forgeStyle(), onPressed: () { sfx(); onTap(); }, icon: Icon(icon), label: Text(label))),
      );

  void _go(BuildContext c, Widget p) => Navigator.push(c, MaterialPageRoute(builder: (_) => p));

  Future<void> _start(BuildContext c, bool endless) async {
    var b = game.ub.first, m = game.um.first;
    final ok = await showModalBottomSheet<bool>(
      context: c,
      backgroundColor: kPanel,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => Directionality(
          textDirection: game.lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
          child: SafeArea(
              child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t('chooseSword'), style: const TextStyle(fontSize: 20, color: kGold, fontWeight: FontWeight.bold)),
              const SizedBox(height: 14),
              Text(t('blade')),
              Wrap(spacing: 8, children: [
                for (final x in blades.where((x) => game.ub.contains(x.id)))
                  ChoiceChip(label: Text(t('b_${x.id}')), selected: b == x.id, onSelected: (_) => set(() => b = x.id)),
              ]),
              const SizedBox(height: 12),
              Text(t('material')),
              Wrap(spacing: 8, children: [
                for (final x in mats.where((x) => game.um.contains(x.id)))
                  ChoiceChip(label: Text(t('m_${x.id}')), selected: m == x.id, onSelected: (_) => set(() => m = x.id)),
              ]),
              const SizedBox(height: 12),
              Text(t('rules'), style: const TextStyle(fontSize: 13, color: Colors.white70)),
              const SizedBox(height: 16),
              SizedBox(width: double.infinity, child: FilledButton(style: forgeStyle(bg: kOrange), onPressed: () => Navigator.pop(ctx, true), child: Text(t('start')))),
            ]),
          )),
        ),
      ),
    );
    if (ok == true && c.mounted) {
      game.startRun(endless, b, m);
      _go(c, const ForgePage());
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: game,
        builder: (c, _) => Scaffold(
          body: Container(
            decoration: const BoxDecoration(
                gradient: RadialGradient(center: Alignment(-0.6, -0.7), radius: 1.3, colors: [Color(0xFF4A2A14), kBg])),
            child: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(children: [
                    const Icon(Icons.local_fire_department, color: kOrange, size: 72),
                    Text(t('app'), style: const TextStyle(fontSize: 38, color: kGold, fontWeight: FontWeight.w900, letterSpacing: 4)),
                    const SizedBox(height: 8),
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      const Icon(Icons.paid, color: kGold, size: 18),
                      Text(' ${game.coins}    ', style: const TextStyle(color: kParch)),
                      const Icon(Icons.flag, color: kParch, size: 18),
                      Text(' ${t('best')}: ${game.best}', style: const TextStyle(color: kParch)),
                    ]),
                    const SizedBox(height: 28),
                    if (game.active) _btn(c, t('cont'), Icons.play_arrow, () => _go(c, const ForgePage())),
                    _btn(c, t('newGame'), Icons.gavel, () => _start(c, false)),
                    _btn(c, t('endless'), Icons.all_inclusive, () => _start(c, true)),
                    _btn(c, t('collection'), Icons.grid_view, () => _go(c, const CollectionPage())),
                    _btn(c, t('settings'), Icons.settings, () => _go(c, const SettingsPage())),
                    _btn(c, t('credits'), Icons.info_outline, () => _go(c, const CreditsPage())),
                  ]),
                ),
              ),
            ),
          ),
        ),
      );
}

// ---------------------------------------------------------------- FORGE
class ForgePage extends StatefulWidget {
  const ForgePage({super.key});
  @override
  State<ForgePage> createState() => _ForgeState();
}

class _ForgeState extends State<ForgePage> with SingleTickerProviderStateMixin {
  final vis = Vis();
  final rp = Repaint();
  late final Ticker tk;
  double _last = 0;
  String msg = '';
  Color msgC = kParch;
  double msgOp = 0;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    tk = createTicker((d) {
      final n = d.inMicroseconds / 1e6;
      vis.update((n - _last).clamp(0.0, 0.05));
      _last = n;
      rp.ping();
    })..start();
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  @override
  void dispose() {
    tk.dispose();
    rp.dispose();
    super.dispose();
  }

  void _check() {
    if (!mounted) return;
    if (game.victoryPending) {
      _end(true);
    } else if (game.dead) {
      _end(false);
    } else if (game.active && game.strikes <= 0 && game.canPay) {
      _stop();
    }
  }

  void _hit() {
    if (busy || !game.canHit) return;
    final o = game.hit();
    if (o == null) return;
    const names = {
      Outcome.destroy: 'o_destroy', Outcome.damage: 'o_damage', Outcome.maintain: 'o_maintain',
      Outcome.success: 'o_success', Outcome.great: 'o_great',
    };
    const cols = {
      Outcome.destroy: Color(0xFFE5383B), Outcome.damage: Color(0xFFE8782A), Outcome.maintain: kParch,
      Outcome.success: Color(0xFF8BC34A), Outcome.great: kGold,
    };
    const sparks = {Outcome.destroy: 40, Outcome.damage: 14, Outcome.maintain: 8, Outcome.success: 22, Outcome.great: 45};
    vis.hit(cols[o]!, sparks[o]!);
    buzz(o == Outcome.destroy || o == Outcome.great);
    sfx(o == Outcome.destroy);
    setState(() {
      busy = true;
      msg = t(names[o]!);
      msgC = cols[o]!;
      msgOp = 1;
    });
    Future.delayed(const Duration(milliseconds: 550), () {
      if (!mounted) return;
      setState(() => busy = false);
      _check();
    });
    Future.delayed(const Duration(milliseconds: 1000), () {
      if (mounted) setState(() => msgOp = 0);
    });
  }

  Future<void> _stop() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => ListenableBuilder(
        listenable: game,
        builder: (ctx, _) => AlertDialog(
          title: Text('${t('need')}: ${game.req}'),
          content: Text('${t('value')}: ${game.sword!.value}'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t('keepForging'))),
            TextButton(
                onPressed: game.canFeed
                    ? () {
                        Navigator.pop(ctx);
                        _machine();
                      }
                    : null,
                child: Text(t('feedMachine'))),
            FilledButton(
                onPressed: game.canPay
                    ? () {
                        final r = game.pay();
                        Navigator.pop(ctx);
                        if (r >= 0) toast(context, '${t('tributePaid')} +$r');
                        sfx(true);
                        _check();
                      }
                    : null,
                child: Text(game.canPay ? t('payTribute') : t('notEnoughValue'))),
          ],
        ),
      ),
    );
    if (mounted) _check();
  }

  Future<void> _machine() async {
    final offer = game.machineOffer();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('machineTitle')),
        content: SizedBox(
          width: double.maxFinite,
          child: offer.isEmpty
              ? Text(t('noRelics'))
              : Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(t('pickRelic')),
                  for (final r in offer)
                    Card(
                      color: kBrown,
                      child: ListTile(
                        leading: Icon(r.icon, color: kRarity[r.rarity]),
                        title: Text(t('r_${r.id}')),
                        subtitle: Text('${t('rarity${r.rarity}')} - ${t('rd_${r.id}')}'),
                        onTap: () {
                          game.takeRelic(r);
                          Navigator.pop(ctx);
                          sfx(true);
                        },
                      ),
                    ),
                ]),
        ),
        actions: [
          if (offer.isEmpty)
            FilledButton(
                onPressed: () {
                  game.takeRelic(null);
                  Navigator.pop(ctx);
                },
                child: Text(t('takeCoins')))
          else
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t('keepForging'))),
        ],
      ),
    );
    if (mounted) _check();
  }

  Future<void> _end(bool win) async {
    game.finishRun(win);
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(t(win ? 'victory' : 'defeat'), style: TextStyle(color: win ? kGold : const Color(0xFFE5383B))),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t(win ? 'victoryMsg' : 'defeatMsg')),
          const SizedBox(height: 12),
          Text('${t('daysSurvived')}: ${game.sDay}'),
          Text('${t('coinsEarned')}: ${game.sCoins}'),
          Text('${t('relicsFound')}: ${game.sRelics}'),
        ]),
        actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: Text(t('menu')))],
      ),
    );
    if (mounted) Navigator.pop(context);
  }

  Future<void> _pause() async {
    final quit = await showDialog<bool>(
      context: context,
      builder: (ctx) => ListenableBuilder(
        listenable: game,
        builder: (ctx, _) => AlertDialog(
          title: Text(t('pause')),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            SwitchListTile(title: Text(t('sound')), value: game.sound, onChanged: game.setSound),
            SwitchListTile(title: Text(t('haptics')), value: game.haptics, onChanged: game.setHaptics),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(t('saveQuit'))),
            FilledButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t('resume'))),
          ],
        ),
      ),
    );
    if (quit == true) {
      game.save();
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: false,
        onPopInvoked: (didPop) {
          if (!didPop) _pause();
        },
        child: ListenableBuilder(
          listenable: game,
          builder: (c, _) {
            final s = game.sword;
            if (s == null) return const Scaffold(body: SizedBox());
            final cond = s.broken ? t('broken') : (s.damage >= 3 ? t('c_cracked') : (s.damage > 0 ? t('c_damaged') : t('c_new')));
            final ratio = (s.value / game.req).clamp(0.0, 1.0);
            return Scaffold(
              body: SafeArea(
                child: Column(children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 4, 12, 0),
                    child: Row(children: [
                      IconButton(onPressed: _pause, icon: const Icon(Icons.pause_circle_outline, color: kParch, size: 30)),
                      Expanded(
                          child: Text('${t('day')} ${game.day}${game.endless ? '' : ' / ${Game.days}'}',
                              style: const TextStyle(fontSize: 20, color: kGold, fontWeight: FontWeight.bold))),
                      const Icon(Icons.paid, color: kGold, size: 18),
                      Text(' ${game.coins}', style: const TextStyle(color: kParch)),
                    ]),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Text('${t('need')}: ${game.req}', style: const TextStyle(color: kParch)),
                        const Spacer(),
                        Text('${t('value')}: ${s.value}',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: s.value >= game.req ? const Color(0xFF8BC34A) : kParch)),
                      ]),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(value: ratio, minHeight: 8, color: s.value >= game.req ? const Color(0xFF6FA05A) : kOrange, backgroundColor: kBrown),
                      const SizedBox(height: 6),
                      Row(children: [
                        Text('${t('m_${s.mat}')} ${t('b_${s.blade}')}', style: const TextStyle(color: kGold)),
                        const SizedBox(width: 10),
                        Text(cond, style: TextStyle(color: s.broken ? const Color(0xFFE5383B) : Colors.white70)),
                        const Spacer(),
                        Text('${t('strikes')}: ${game.strikes}', style: const TextStyle(color: kParch, fontWeight: FontWeight.bold)),
                      ]),
                      if (game.relics.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Wrap(spacing: 6, children: [
                            for (final id in game.relics)
                              Tooltip(
                                  message: t('rd_$id'),
                                  child: Icon(relicDefs.firstWhere((r) => r.id == id).icon,
                                      size: 20, color: kRarity[relicDefs.firstWhere((r) => r.id == id).rarity])),
                          ]),
                        ),
                    ]),
                  ),
                  Expanded(
                    child: Stack(children: [
                      Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: ForgePainter(game, vis, rp)))),
                      Align(
                          alignment: const Alignment(0, -0.5),
                          child: AnimatedOpacity(
                              opacity: msgOp,
                              duration: const Duration(milliseconds: 250),
                              child: Text(msg,
                                  style: TextStyle(fontSize: 36, fontWeight: FontWeight.w900, color: msgC, shadows: const [Shadow(blurRadius: 12, color: Colors.black)])))),
                    ]),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    child: Column(children: [
                      Row(children: [
                        Icon(Icons.bolt, color: game.frenzyOn ? kOrange : kParch),
                        const SizedBox(width: 6),
                        Expanded(
                            child: LinearProgressIndicator(
                                value: game.frenzyOn ? game.fLeft / 4 : game.charge, minHeight: 10, color: kOrange, backgroundColor: kBrown)),
                        const SizedBox(width: 8),
                        if (game.charge >= 1 && !game.frenzyOn)
                          FilledButton(
                              style: forgeStyle(bg: kOrange).copyWith(minimumSize: const WidgetStatePropertyAll(Size(0, 38))),
                              onPressed: () {
                                game.activateFrenzy();
                                buzz(true);
                                sfx(true);
                              },
                              child: Text(t('frenzy')))
                        else
                          Text(game.frenzyOn ? t('frenzyOn') : t('frenzy'), style: const TextStyle(color: kParch, fontSize: 12)),
                      ]),
                      const SizedBox(height: 10),
                      Row(children: [
                        Expanded(child: FilledButton(style: forgeStyle(), onPressed: _stop, child: Text(t('stop')))),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: s.broken
                              ? FilledButton(style: forgeStyle(bg: const Color(0xFF7A1F25)), onPressed: game.strikes >= 2 ? game.reforge : null, child: Text(t('reforge'), textAlign: TextAlign.center))
                              : FilledButton(
                                  style: forgeStyle(bg: kOrange).copyWith(minimumSize: const WidgetStatePropertyAll(Size(0, 64))),
                                  onPressed: (game.canHit && !busy) ? _hit : null,
                                  child: Text(t('hammer'), style: const TextStyle(fontSize: 22))),
                        ),
                      ]),
                    ]),
                  ),
                ]),
              ),
            );
          },
        ),
      );
}

// ---------------------------------------------------------------- COLLECTION
class CollectionPage extends StatelessWidget {
  const CollectionPage({super.key});
  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 3,
        child: ListenableBuilder(
          listenable: game,
          builder: (c, _) => Scaffold(
            appBar: AppBar(
              title: Text(t('collection')),
              bottom: TabBar(tabs: [Tab(text: t('relics')), Tab(text: t('shop')), Tab(text: t('stats'))]),
            ),
            body: TabBarView(children: [
              ListView(padding: const EdgeInsets.all(12), children: [
                for (final r in relicDefs)
                  Card(
                    color: kPanel,
                    child: ListTile(
                      leading: Icon(game.disc.contains(r.id) ? r.icon : Icons.help_outline, color: game.disc.contains(r.id) ? kRarity[r.rarity] : Colors.white24, size: 32),
                      title: Text(game.disc.contains(r.id) ? t('r_${r.id}') : '???'),
                      subtitle: Text(game.disc.contains(r.id) ? '${t('rarity${r.rarity}')} - ${t('rd_${r.id}')}' : t('locked')),
                    ),
                  ),
              ]),
              ListView(padding: const EdgeInsets.all(12), children: [
                Padding(padding: const EdgeInsets.all(8), child: Text('${t('coins')}: ${game.coins}', style: const TextStyle(fontSize: 18, color: kGold))),
                for (final b in blades) _shopTile(c, t('b_${b.id}'), b.cost, game.ub.contains(b.id), () => game.unlockBlade(b.id), Icons.gavel),
                for (final m in mats) _shopTile(c, t('m_${m.id}'), m.cost, game.um.contains(m.id), () => game.unlockMat(m.id), Icons.layers),
              ]),
              ListView(padding: const EdgeInsets.all(16), children: [
                _stat(t('best'), '${game.best}'),
                _stat(t('coins'), '${game.coins}'),
                _stat(t('relicsFound'), '${game.disc.length} / ${relicDefs.length}'),
                _stat(t('blade'), '${game.ub.length} / ${blades.length}'),
                _stat(t('material'), '${game.um.length} / ${mats.length}'),
              ]),
            ]),
          ),
        ),
      );

  Widget _stat(String k, String v) => ListTile(title: Text(k), trailing: Text(v, style: const TextStyle(fontSize: 18, color: kGold)));

  Widget _shopTile(BuildContext c, String name, int cost, bool owned, bool Function() unlock, IconData icon) => Card(
        color: kPanel,
        child: ListTile(
          leading: Icon(icon, color: owned ? kGold : Colors.white38),
          title: Text(name),
          trailing: owned
              ? const Icon(Icons.check_circle, color: Color(0xFF6FA05A))
              : FilledButton(
                  style: forgeStyle().copyWith(minimumSize: const WidgetStatePropertyAll(Size(0, 38))),
                  onPressed: () {
                    if (!unlock()) toast(c, t('notEnough'));
                  },
                  child: Text('${t('unlock')} $cost')),
        ),
      );
}

// ---------------------------------------------------------------- SETTINGS / CREDITS
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: game,
        builder: (c, _) => Scaffold(
          appBar: AppBar(title: Text(t('settings'))),
          body: ListView(padding: const EdgeInsets.all(16), children: [
            Text(t('language'), style: const TextStyle(color: kGold)),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: const [ButtonSegment(value: 'ar', label: Text('العربية')), ButtonSegment(value: 'en', label: Text('English'))],
              selected: {game.lang},
              onSelectionChanged: (s) => game.setLang(s.first),
            ),
            const SizedBox(height: 12),
            SwitchListTile(title: Text(t('sound')), value: game.sound, onChanged: game.setSound),
            SwitchListTile(title: Text(t('haptics')), value: game.haptics, onChanged: game.setHaptics),
            const SizedBox(height: 12),
            ListTile(title: Text(t('hint'), style: const TextStyle(color: kGold)), subtitle: Text(t('rules'))),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.delete_forever, color: Color(0xFFE5383B)),
              label: Text(t('reset')),
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: c,
                  builder: (ctx) => AlertDialog(
                    title: Text(t('reset')),
                    content: Text(t('resetConfirm')),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t('no'))),
                      FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(t('yes'))),
                    ],
                  ),
                );
                if (ok == true) game.resetAll();
              },
            ),
          ]),
        ),
      );
}

class CreditsPage extends StatelessWidget {
  const CreditsPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(t('credits'))),
        body: Center(
            child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(t('creditsText'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, height: 1.7, color: kParch)))),
      );
}
