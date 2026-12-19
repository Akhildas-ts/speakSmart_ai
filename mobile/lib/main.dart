import 'package:flutter/material.dart';

import 'api.dart';
import 'app_state.dart';
import 'chat.dart';
import 'data.dart';
import 'theme.dart';
import 'voice.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await appState.load();
  runApp(const SpeakSmartApp());
}

class SpeakSmartApp extends StatelessWidget {
  const SpeakSmartApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SpeakSmart AI',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const Shell(),
    );
  }
}

void openChat(BuildContext context, {required String title, required String subtitle, required String opener,
    Practice? practice, bool autoListen = false}) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => ChatScreen(
          title: title, subtitle: subtitle, opener: opener, practice: practice, autoListen: autoListen),
    ),
  );
}

void openPractice(BuildContext context, Practice p) => openChat(
      context,
      title: p.title,
      subtitle: p.isRolePlay ? 'You are ${p.userRole}' : 'Daily conversation',
      opener: p.opener,
      practice: p.isRolePlay ? p : null,
    );

// ---------- Shell with bottom navigation ----------

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    if (appState.name.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _welcome());
    }
  }

  void _welcome() {
    final controller = TextEditingController();
    void done() {
      appState.setName(controller.text.isEmpty ? 'Friend' : controller.text);
      Navigator.pop(context);
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: AppColors.cream,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(24, 28, 24, 28 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const _IconTile(color: AppColors.amberSoft, size: 64, child: Icon(Icons.mic_none_rounded, color: Color(0xFFE07B12), size: 30)),
            const SizedBox(height: 14),
            const Text('Welcome to SpeakSmart AI', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            const Text(
              'Talk with an AI partner, get gentle grammar corrections, and build confidence. What should we call you?',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14.5, height: 1.5, color: AppColors.muted),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              textAlign: TextAlign.center,
              textCapitalization: TextCapitalization.words,
              maxLength: 30,
              onSubmitted: (_) => done(),
              decoration: fieldDecoration('Your name').copyWith(counterText: ''),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: done,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.teal,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                child: const Text("Let's start"),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomePage(onOpenTab: (i) => setState(() => _tab = i)),
      const PracticeListPage(title: 'Role Play Practice', subtitle: 'Rehearse real situations before they happen.', items: scenarios),
      const ProgressPage(),
      const ProfilePage(),
    ];
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: KeyedSubtree(key: ValueKey(_tab), child: pages[_tab]),
        ),
      ),
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          backgroundColor: Colors.white,
          indicatorColor: AppColors.tealSoft,
          height: 68,
          labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: s.contains(WidgetState.selected) ? AppColors.teal : const Color(0xFFA39C8A),
              )),
          iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
                color: s.contains(WidgetState.selected) ? AppColors.teal : const Color(0xFFA39C8A),
              )),
        ),
        child: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Home'),
            NavigationDestination(icon: Icon(Icons.theater_comedy_outlined), selectedIcon: Icon(Icons.theater_comedy), label: 'Role Play'),
            NavigationDestination(icon: Icon(Icons.bar_chart_rounded), label: 'Progress'),
            NavigationDestination(icon: Icon(Icons.person_outline_rounded), selectedIcon: Icon(Icons.person_rounded), label: 'Profile'),
          ],
        ),
      ),
    );
  }
}

InputDecoration fieldDecoration(String hint) {
  OutlineInputBorder border(Color c) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: c, width: 1.5));
  return InputDecoration(
    hintText: hint,
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    enabledBorder: border(AppColors.line),
    focusedBorder: border(AppColors.teal),
  );
}

class _IconTile extends StatelessWidget {
  const _IconTile({required this.color, required this.child, this.size = 48});
  final Color color;
  final Widget child;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(size / 3)),
      child: child,
    );
  }
}

class _PageHeader extends StatelessWidget {
  const _PageHeader(this.title, this.subtitle);
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
          const SizedBox(height: 4),
          Text(subtitle, style: const TextStyle(fontSize: 14.5, color: AppColors.muted)),
        ],
      ),
    );
  }
}

/// A tappable row: icon tile, title, description, chevron.
class _RowCard extends StatelessWidget {
  const _RowCard({required this.leading, required this.title, required this.desc, required this.onTap});
  final Widget leading;
  final String title;
  final String desc;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SoftCard(
        onTap: onTap,
        child: Row(
          children: [
            leading,
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(desc, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Color(0xFFB9B19C)),
          ],
        ),
      ),
    );
  }
}

// ---------- Home ----------

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.onOpenTab});
  final ValueChanged<int> onOpenTab;

  String get _greeting {
    final h = DateTime.now().hour;
    return h < 12 ? 'Good morning,' : h < 18 ? 'Good afternoon,' : 'Good evening,';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final name = appState.displayName;
        return ListView(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 24),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_greeting, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.muted)),
                      Text(name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
                    ],
                  ),
                ),
                Semantics(
                  button: true,
                  label: 'Open profile',
                  child: GestureDetector(
                    onTap: () => onOpenTab(3),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(color: AppColors.tealSoft, shape: BoxShape.circle),
                      child: CircleAvatar(
                        radius: 23,
                        backgroundColor: AppColors.teal,
                        child: Text(name[0].toUpperCase(),
                            style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            Center(
              child: _PulsingMic(
                onTap: () => openChat(
                  context,
                  title: 'Free conversation',
                  subtitle: 'Talk about anything',
                  opener: "Hi${appState.name.isEmpty || appState.name == 'Friend' ? '' : ', ${appState.name}'}! "
                      "I'm your English speaking partner. How is your day going so far?",
                  autoListen: true,
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text('Ready to practice English?',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -0.4)),
            const SizedBox(height: 6),
            const Text('Speak naturally and improve your English.',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 15, color: AppColors.muted)),
            const SizedBox(height: 14),
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(color: AppColors.tealSoft, borderRadius: BorderRadius.circular(99)),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(radius: 4, backgroundColor: AppColors.teal),
                    SizedBox(width: 8),
                    Text('Microphone ready — tap to start',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.tealDark)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),
            ValueListenableBuilder(
              valueListenable: demoMode,
              builder: (_, demo, _) => !demo
                  ? const SizedBox.shrink()
                  : Container(
                      margin: const EdgeInsets.only(bottom: 18),
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: AppColors.amberSoft,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFF6DCA4)),
                      ),
                      child: const Text(
                        'Demo mode: the server has no AI key, so replies and corrections come from a small built-in coach.',
                        style: TextStyle(fontSize: 13, height: 1.45, color: Color(0xFF6B4A08)),
                      ),
                    ),
            ),
            const Text('Choose how to practice', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            _RowCard(
              leading: const _IconTile(color: AppColors.tealSoft, child: Icon(Icons.forum_outlined, color: AppColors.teal)),
              title: 'Practice Daily Conversations',
              desc: 'Everyday topics, one question at a time',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const Scaffold(
                    body: SafeArea(
                      child: PracticeListPage(
                          title: 'Daily Conversations', subtitle: 'Pick a topic and just start talking.', items: topics, showBack: true),
                    ),
                  ),
                ),
              ),
            ),
            _RowCard(
              leading: const _IconTile(color: AppColors.amberSoft, child: Icon(Icons.theater_comedy_outlined, color: Color(0xFFE07B12))),
              title: 'Role Play Practice',
              desc: 'Interviews, restaurants, travel and more',
              onTap: () => onOpenTab(1),
            ),
            const SizedBox(height: 4),
            GestureDetector(
              onTap: () => onOpenTab(2),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: AppColors.teal,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: const [BoxShadow(color: Color(0x470F8B7F), blurRadius: 24, offset: Offset(0, 10))],
                ),
                child: Row(
                  children: [
                    _MiniStat('${appState.streak}', 'day streak'),
                    _MiniStat('${appState.sentences}', 'sentences'),
                    _MiniStat(appState.accuracy, 'accuracy'),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat(this.value, this.label);
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
          Text(label, style: const TextStyle(color: Color(0xD9FFFFFF), fontSize: 12)),
        ],
      ),
    );
  }
}

/// The home microphone with two softly breathing rings behind it.
class _PulsingMic extends StatefulWidget {
  const _PulsingMic({required this.onTap});
  final VoidCallback onTap;
  @override
  State<_PulsingMic> createState() => _PulsingMicState();
}

class _PulsingMicState extends State<_PulsingMic> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget ring(double size, double opacity, double scale) => Transform.scale(
          scale: scale,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.amber.withValues(alpha: opacity)),
          ),
        );
    return SizedBox(
      width: 200,
      height: 200,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (_, child) {
          final t = Curves.easeInOut.transform(_controller.value);
          return Stack(
            alignment: Alignment.center,
            children: [ring(186, 0.16 - 0.06 * t, 1 + 0.07 * t), ring(146, 0.24 - 0.08 * t, 1 + 0.05 * t), child!],
          );
        },
        child: MicButton(onTap: widget.onTap),
      ),
    );
  }
}

// ---------- Topic / scenario list ----------

class PracticeListPage extends StatelessWidget {
  const PracticeListPage({super.key, required this.title, required this.subtitle, required this.items, this.showBack = false});
  final String title;
  final String subtitle;
  final List<Practice> items;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 24),
      children: [
        if (showBack)
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: IconButton(
                onPressed: () => Navigator.pop(context),
                tooltip: 'Back',
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: AppColors.ink),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14), side: const BorderSide(color: AppColors.line)),
                ),
              ),
            ),
          ),
        _PageHeader(title, subtitle),
        for (final p in items)
          _RowCard(
            leading: _IconTile(color: AppColors.tealSoft, child: Text(p.emoji, style: const TextStyle(fontSize: 22))),
            title: p.title,
            desc: p.desc,
            onTap: () => openPractice(context, p),
          ),
      ],
    );
  }
}

// ---------- Progress ----------

class ProgressPage extends StatelessWidget {
  const ProgressPage({super.key});

  @override
  Widget build(BuildContext context) {
    Widget stat(String value, String label) => Expanded(
          child: SoftCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.teal)),
                Text(label, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
              ],
            ),
          ),
        );

    return ListenableBuilder(
      listenable: appState,
      builder: (_, _) => ListView(
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 24),
        children: [
          const _PageHeader('Your Progress', 'Every sentence you speak counts.'),
          Row(children: [stat('${appState.sentences}', 'Sentences spoken'), const SizedBox(width: 12), stat(appState.accuracy, 'Correct first time')]),
          const SizedBox(height: 12),
          Row(children: [stat('${appState.streak}', 'Day streak'), const SizedBox(width: 12), stat('${appState.sessions}', 'Conversations')]),
          const SizedBox(height: 24),
          const Text('Recent corrections', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          if (appState.reviews.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 28),
              decoration: BoxDecoration(color: AppColors.cream2, borderRadius: BorderRadius.circular(22)),
              child: const Text(
                'No corrections yet. Start a conversation and your fixes will appear here to review.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: AppColors.muted),
              ),
            ),
          for (final r in appState.reviews)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SoftCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.said,
                        style: const TextStyle(fontSize: 14.5, color: AppColors.red, decoration: TextDecoration.lineThrough)),
                    const SizedBox(height: 3),
                    Text(r.corrected,
                        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: AppColors.tealDark)),
                    if (r.note.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(r.note, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ---------- Profile ----------

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final _name = TextEditingController(text: appState.name);
  late final _server = TextEditingController(text: appState.serverUrl);
  String? _serverStatus;

  @override
  void dispose() {
    _name.dispose();
    _server.dispose();
    super.dispose();
  }

  Future<void> _testServer() async {
    appState.setServerUrl(_server.text);
    _server.text = appState.serverUrl;
    setState(() => _serverStatus = 'Checking…');
    final ok = await pingServer();
    if (mounted) setState(() => _serverStatus = ok ? 'Connected' : 'No answer from this address');
  }

  Future<void> _reset() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset progress?'),
        content: const Text("Your stats and saved corrections will be deleted. This can't be undone."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reset', style: TextStyle(color: AppColors.red)),
          ),
        ],
      ),
    );
    if (yes == true) appState.resetProgress();
  }

  Widget _label(String text, [String? trailing]) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.muted)),
            if (trailing != null)
              Text(trailing, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.teal)),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (_, _) => ListView(
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 24),
        children: [
          const _PageHeader('Profile', 'Set up SpeakSmart the way you like it.'),
          SoftCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _label('Your name'),
                TextField(
                  controller: _name,
                  maxLength: 30,
                  textCapitalization: TextCapitalization.words,
                  onChanged: appState.setName,
                  decoration: fieldDecoration('Enter your name').copyWith(counterText: '', fillColor: AppColors.cream),
                ),
                const SizedBox(height: 18),
                _label('English level'),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<String>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: 'beginner', label: Text('Beginner')),
                      ButtonSegment(value: 'intermediate', label: Text('Medium')),
                      ButtonSegment(value: 'advanced', label: Text('Advanced')),
                    ],
                    selected: {appState.level},
                    onSelectionChanged: (s) => appState.setLevel(s.first),
                    style: SegmentedButton.styleFrom(
                      selectedBackgroundColor: AppColors.tealSoft,
                      selectedForegroundColor: AppColors.tealDark,
                      side: const BorderSide(color: AppColors.line),
                      textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Read AI replies aloud', style: TextStyle(fontSize: 15)),
                  value: appState.autoSpeak,
                  activeTrackColor: AppColors.teal,
                  onChanged: appState.setAutoSpeak,
                ),
                _label('Speaking speed', appState.rate < 0.9 ? 'Slow' : appState.rate > 1.08 ? 'Fast' : 'Normal'),
                Slider(
                  value: appState.rate,
                  min: 0.7,
                  max: 1.25,
                  divisions: 11,
                  activeColor: AppColors.teal,
                  onChanged: appState.setRate,
                  onChangeEnd: (_) => voice.speak('This is how fast I will speak.'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SoftCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _label('Server address', _serverStatus),
                TextField(
                  controller: _server,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  onSubmitted: (_) => _testServer(),
                  decoration: fieldDecoration('http://192.168.1.10:3000').copyWith(
                    fillColor: AppColors.cream,
                    suffixIcon: IconButton(
                      onPressed: _testServer,
                      tooltip: 'Save and test',
                      icon: const Icon(Icons.check_circle_outline_rounded, color: AppColors.teal),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Where the SpeakSmart server runs. On a real phone, use your computer\'s Wi-Fi address.',
                  style: TextStyle(fontSize: 12.5, height: 1.4, color: AppColors.muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Center(
            child: TextButton(
              onPressed: _reset,
              style: TextButton.styleFrom(foregroundColor: AppColors.red),
              child: const Text('Reset my progress', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }
}
