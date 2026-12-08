import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'beacon.dart';
import 'interface.dart';
import 'reactor.dart';
import 'tracker.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Coded',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: ink,
        primary: ink,
        surface: paper,
      ),
      scaffoldBackgroundColor: paper,
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: orange,
          foregroundColor: ink,
          minimumSize: const Size(48, 52),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(backgroundColor: paper),
    ),
    home: const Dashboard(),
  );
}

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});
  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const bridge = MethodChannel('coded/local');
  final scroll = ScrollController();
  late final AnimationController anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2300),
  );
  Tracker tracker = Tracker();
  Timer? midnight;
  Timer? rewardTimeout;
  bool ready = false,
      failed = false,
      saving = false,
      editing = false,
      milestone = false;
  int page = 0;
  bool seenOnly = false;
  String? feedback;
  bool get reducedMotion => MediaQuery.disableAnimationsOf(context);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    bridge.setMethodCallHandler((call) async {
      if (call.method == 'openLog' && ready) await _claimIntent();
    });
    _load();
  }

  Future<void> _load() async {
    setState(() => failed = false);
    try {
      final raw = await bridge.invokeMethod<String>('load');
      final restored = raw == null ? Tracker() : Tracker.fromJson(raw);
      if (!mounted) return;
      setState(() {
        tracker = restored;
        anim.value = restored.unlocked.contains(restored.unit) ? 1 : 0;
        ready = true;
      });
      _scheduleDay();
      await _sync();
      if (mounted) await _claimIntent();
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  Future<void> _claimIntent() async {
    if (await bridge.invokeMethod<bool>('consumeLogIntent') == true &&
        mounted &&
        !editing) {
      await _log();
    }
  }

  void _scheduleDay() {
    midnight?.cancel();
    final now = DateTime.now();
    midnight = Timer(
      DateTime(now.year, now.month, now.day + 1).difference(now),
      _refreshDate,
    );
  }

  void _refreshDate() {
    if (!mounted || !ready) return;
    setState(() => feedback = null);
    _scheduleDay();
    unawaited(_sync());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refreshDate();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    bridge.setMethodCallHandler(null);
    midnight?.cancel();
    anim.dispose();
    rewardTimeout?.cancel();
    scroll.dispose();
    super.dispose();
  }

  String get status {
    final needed = tracker.catchUpRemaining();
    if (needed > 0) {
      return '$needed more ${needed == 1 ? 'solve' : 'solves'} today to catch up';
    }
    final n = tracker.todayCount();
    if (n > 0) return '$n solved today';
    return tracker.streak() == 0
        ? 'Log a solve to light your streak'
        : 'One solve to keep your streak going';
  }

  Future<void> _sync({bool animate = false}) async {
    try {
      final shown = await bridge.invokeListMethod<String>('widget', {
        'title': '${tracker.streak()} day streak',
        'days': tracker.streak(),
        'subtitle': status,
        'unit': tracker.unit,
        'animate': animate && !reducedMotion,
        'celebration': animate,
        'milestone': milestone,
      });
      if (mounted &&
          shown != null &&
          shown.any((id) => !tracker.seen.contains(id))) {
        setState(() => tracker.recordSeen(shown));
      }
    } catch (_) {
      if (mounted) _notice('Widget update unavailable.');
    }
  }

  void _notice(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _commit(
    Tracker next,
    String message, {
    bool special = false,
  }) async {
    setState(() => saving = true);
    try {
      await bridge.invokeMethod<void>('save', next.toJson());
    } catch (_) {
      if (mounted) {
        setState(() => saving = false);
        _notice('Couldn’t save on this device. Please try again.');
      }
      return;
    }
    if (!mounted) return;
    setState(() {
      tracker = next;
      feedback = message;
      milestone = special;
      page = 0;
    });
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    if (scroll.hasClients) scroll.jumpTo(0);
    anim.stop();
    if (reducedMotion) {
      anim.value = 1;
    } else {
      anim.duration = Duration(milliseconds: special ? 3200 : 2300);
      anim.forward(from: 0);
    }
    unawaited(HapticFeedback.lightImpact());
    rewardTimeout?.cancel();
    rewardTimeout = Timer(const Duration(seconds: 4), () {
      anim.value = 1;
      setState(() => feedback = null);
    });
    await _sync(animate: true);
    if (mounted) setState(() => saving = false);
  }

  Future<void> _log() async {
    if (!ready || editing || saving) return;
    editing = true;
    try {
      final value =
          await showModalBottomSheet<
            ({int number, String name, String difficulty})
          >(
            context: context,
            isScrollControlled: true,
            showDragHandle: true,
            builder: (_) => const SolveInput(),
          );
      if (!mounted || value == null) return;
      final next = Tracker.fromJson(tracker.toJson());
      final target = tracker.nextMilestone();
      next.logSolve(
        number: value.number,
        name: value.name,
        difficulty: value.difficulty,
      );
      final special = next.streak() >= target;
      final reward = special
          ? '${next.streak()}-day milestone'
          : 'Solve #${value.number} saved';
      await _commit(
        next,
        '$reward  ·  ${units[next.unit]!.name}',
        special: special,
      );
    } finally {
      editing = false;
    }
  }

  Future<void> _preview(String unit) async {
    if (saving || editing || !tracker.unlocked.contains(unit)) return;
    final next = Tracker.fromJson(tracker.toJson())..preview(unit);
    await _commit(next, 'Replay  ·  ${units[unit]!.name}');
  }

  Future<void> _pin() async {
    try {
      if (await bridge.invokeMethod<bool>('pinWidget') == true) return;
    } on PlatformException {
      /* Launchers may only support manual placement. */
    }
    if (mounted) {
      _notice(
        'Long-press your Android home screen, open Widgets, then choose Coded.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: ink,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.code_rounded,
                          color: lime,
                          size: 23,
                        ),
                      ),
                      const SizedBox(width: 9),
                      const Text(
                        'Coded',
                        style: TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1.3,
                        ),
                      ),
                      const Spacer(),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          border: Border.all(color: rule),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          child: Text('TEST MODE', style: label(ink)),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: rule),
                Expanded(
                  child: !ready
                      ? Center(
                          child: failed
                              ? TextButton(
                                  onPressed: _load,
                                  child: const Text(
                                    'Couldn’t load your log. Retry',
                                  ),
                                )
                              : const CircularProgressIndicator(),
                        )
                      : page == 0
                      ? _home()
                      : page == 1
                      ? _history()
                      : _library(),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        height: 66,
        backgroundColor: paper,
        indicatorColor: const Color(0xffe8e2f0),
        selectedIndex: page,
        onDestinationSelected: (v) => setState(() => page = v),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'Logbook',
          ),
          NavigationDestination(
            icon: Icon(Icons.collections_bookmark_outlined),
            selectedIcon: Icon(Icons.collections_bookmark),
            label: 'Library',
          ),
        ],
      ),
    );
  }

  Widget _home() {
    return ListView(
      controller: scroll,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
      children: [
        const Text(
          'Streak reactor',
          style: TextStyle(
            fontSize: 34,
            height: 1.12,
            fontWeight: FontWeight.w900,
            letterSpacing: -1.6,
            color: ink,
          ),
        ),
        const SizedBox(height: 14),
        Reactor(
          days: tracker.streak(),
          unit: tracker.unit,
          progress: anim,
          milestone: milestone,
          catchingUp: tracker.catchUpRemaining() > 0,
          message: feedback ?? status,
          celebrating: feedback != null,
        ),
        const SizedBox(height: 10),
        FilledButton.icon(
          onPressed: saving ? null : _log,
          icon: const Icon(Icons.add),
          label: const Text('Log a solve'),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            _stat('${tracker.todayCount()}', 'SOLVED TODAY'),
            _stat('${tracker.solves.length}', 'ALL SOLVES'),
            _stat('${tracker.nextMilestone()}d', 'NEXT MILESTONE'),
          ],
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Reference bay',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 22,
                  letterSpacing: -0.7,
                ),
              ),
            ),
            Text(
              '${tracker.unlocked.length} / ${units.length} UNLOCKED',
              style: label(),
            ),
          ],
        ),
        const SizedBox(height: 3),
        const Text(
          'Your first solve unlocks a robot. Streak milestones unlock more.',
          style: TextStyle(color: muted, fontSize: 13),
        ),
        const SizedBox(height: 10),
        for (final id in units.keys) _unitTile(id),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _pin,
            icon: const Icon(Icons.widgets_outlined, size: 18),
            label: const Text('Add home-screen widget'),
          ),
        ),
      ],
    );
  }

  Widget _stat(String n, String caption) => Expanded(
    child: Container(
      padding: const EdgeInsets.fromLTRB(10, 2, 2, 2),
      decoration: const BoxDecoration(
        border: Border(left: BorderSide(color: rule, width: 2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            n,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: ink,
            ),
          ),
          Text(
            caption,
            style: label().copyWith(fontSize: 9, letterSpacing: .45),
          ),
        ],
      ),
    ),
  );

  Widget _library() {
    final seen = tracker.unlocked;
    final found = units.keys.where(seen.contains).length;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Animation library',
          style: TextStyle(
            fontSize: 34,
            fontWeight: FontWeight.w900,
            letterSpacing: -1.4,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '$found of ${units.length} animations unlocked',
          style: const TextStyle(color: muted),
        ),
        const SizedBox(height: 16),
        LinearProgressIndicator(
          value: found / units.length,
          color: ink,
          backgroundColor: rule,
          minHeight: 5,
        ),
        const SizedBox(height: 20),
        SegmentedButton<bool>(
          segments: [
            ButtonSegment(value: false, label: Text('All (${units.length})')),
            ButtonSegment(value: true, label: Text('Unlocked ($found)')),
          ],
          selected: {seenOnly},
          showSelectedIcon: false,
          onSelectionChanged: (value) =>
              setState(() => seenOnly = value.single),
        ),
        const SizedBox(height: 14),
        if (seenOnly && found == 0)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Text('Log your first solve to unlock a robot.'),
          ),
        for (final entry in units.entries.where(
          (e) => !seenOnly || seen.contains(e.key),
        ))
          _unitTile(entry.key),
      ],
    );
  }

  Widget _unitTile(String id) {
    final available = tracker.unlocked.contains(id);
    final entry = units[id]!;
    return Card(
      color: available ? const Color(0xffefeaf5) : const Color(0xfff2efe8),
      elevation: 0,
      child: ListTile(
        enabled: available,
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: ink,
            borderRadius: BorderRadius.circular(9),
          ),
          child: available
              ? Beacon(unit: id, progress: 1)
              : const Icon(Icons.lock_outline, color: paper, size: 18),
        ),
        title: Text(
          available ? entry.name : 'Locked animation',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: available ? Text(entry.series) : null,
        trailing: available ? const Icon(Icons.replay_rounded) : null,
        onTap: available && !saving ? () => _preview(id) : null,
      ),
    );
  }

  Widget _history() {
    final solves = tracker.solves;
    return ListView.builder(
      itemCount: 1 + solves.length,
      padding: const EdgeInsets.all(20),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Logbook',
                style: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1.4,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                solves.isEmpty
                    ? 'Your solved questions will appear here.'
                    : '${solves.length} ${solves.length == 1 ? 'solve' : 'solves'} recorded',
                style: const TextStyle(color: muted),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: saving ? null : _log,
                icon: const Icon(Icons.add),
                label: const Text('Log a solve'),
              ),
              const SizedBox(height: 18),
            ],
          );
        }
        final s = solves[index - 1];
        final newDay =
            index == 1 || !DateUtils.isSameDay(s.at, solves[index - 2].at);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (newDay)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(
                  MaterialLocalizations.of(context).formatFullDate(s.at),
                  style: label(),
                ),
              ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                s.name,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text('#${s.number}  ·  ${s.difficulty}'),
              trailing: Icon(Icons.check_circle, color: Colors.green.shade700),
            ),
            const Divider(height: 1, color: rule),
          ],
        );
      },
    );
  }
}
