import 'package:flutter/material.dart';

import 'api.dart';
import 'app_state.dart';
import 'data.dart';
import 'theme.dart';
import 'voice.dart';

/// Set after each reply; the home screen shows a notice while it is true.
final demoMode = ValueNotifier<bool>(false);

// What can appear in the conversation list.
sealed class _Item {}

class _AiMessage extends _Item {
  _AiMessage(this.text);
  final String text;
}

class _UserMessage extends _Item {
  _UserMessage(this.text);
  final String text;
}

class _Feedback extends _Item {
  _Feedback(this.result);
  final CoachResult result;
}

class _Typing extends _Item {}

class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    required this.title,
    required this.subtitle,
    required this.opener,
    this.practice,
    this.autoListen = false,
  });

  final String title;
  final String subtitle;
  final String opener;
  final Practice? practice;

  /// Start listening as soon as the AI has said its first line.
  final bool autoListen;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _history = <ChatTurn>[];
  final _items = <_Item>[];
  final _scroll = ScrollController();
  final _typeController = TextEditingController();

  bool _busy = false;
  bool _listening = false;
  bool _showKeyboard = false;
  bool _counted = false;
  String _heard = '';
  _AiMessage? _speaking;

  @override
  void initState() {
    super.initState();
    final first = _AiMessage(widget.opener);
    _history.add(ChatTurn('assistant', widget.opener));
    _items.add(first);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (appState.autoSpeak) await _sayAloud(first);
      if (mounted && widget.autoListen) _startListening();
    });
  }

  @override
  void dispose() {
    voice.cancelListening();
    voice.stopSpeaking();
    _scroll.dispose();
    _typeController.dispose();
    super.dispose();
  }

  // ---------- Voice ----------

  Future<void> _sayAloud(_AiMessage message) async {
    setState(() => _speaking = message);
    await voice.speak(message.text);
    if (mounted && _speaking == message) setState(() => _speaking = null);
  }

  Future<void> _startListening() async {
    if (_busy || _listening) return;
    await voice.stopSpeaking();
    setState(() {
      _speaking = null;
      _listening = true;
      _heard = '';
    });
    final started = await voice.listen(
      onWords: (words, isFinal) {
        if (!mounted || !_listening) return;
        setState(() => _heard = words);
        if (isFinal) _finishListening();
      },
      onDone: _finishListening,
      onError: (message) {
        if (!mounted) return;
        setState(() {
          _listening = false;
          _heard = '';
        });
        _notify(message);
      },
    );
    if (!started && mounted) {
      setState(() {
        _listening = false;
        _showKeyboard = true;
      });
      _notify("Voice input isn't available here — you can type instead.");
    }
  }

  void _finishListening() {
    if (!mounted || !_listening) return;
    final text = _heard.trim();
    setState(() {
      _listening = false;
      _heard = '';
    });
    if (text.isNotEmpty) _send(text);
  }

  void _toggleMic() => _listening ? voice.stopListening() : _startListening();

  // ---------- Sending ----------

  Future<void> _send(String text) async {
    if (_busy) return;
    await voice.stopSpeaking();
    final userItem = _UserMessage(text);
    final typing = _Typing();
    setState(() {
      _busy = true;
      _speaking = null;
      _items..add(userItem)..add(typing);
    });
    _history.add(ChatTurn('user', text));
    _scrollDown();

    try {
      final result = await askCoach(_history, widget.practice);
      if (!mounted) return;
      demoMode.value = result.demo;
      _history.add(ChatTurn('assistant', result.reply));
      appState.recordSentence(
        isCorrect: result.isCorrect,
        firstOfSession: !_counted,
        review: result.isCorrect
            ? null
            : Review(text, result.corrected, result.mistakes.isEmpty ? '' : result.mistakes.first.explanation),
      );
      _counted = true;

      final reply = _AiMessage(result.reply);
      setState(() {
        _busy = false;
        _items
          ..remove(typing)
          ..add(_Feedback(result))
          ..add(reply);
      });
      _scrollDown();
      if (appState.autoSpeak) _sayAloud(reply);
    } on ApiException catch (e) {
      if (!mounted) return;
      _history.removeLast();
      setState(() {
        _busy = false;
        _items..remove(typing)..remove(userItem);
      });
      _notify(e.message);
    }
  }

  void _submitTyped() {
    final text = _typeController.text.trim();
    if (text.isEmpty || _busy) return;
    _typeController.clear();
    _send(text);
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(_scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    });
  }

  void _notify(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), behavior: SnackBarBehavior.floating));
  }

  // ---------- UI ----------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _header(),
            const Divider(height: 1, color: AppColors.line),
            Expanded(
              child: ListView.separated(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
                itemCount: _items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, i) => _Appear(key: ObjectKey(_items[i]), child: _buildItem(_items[i])),
              ),
            ),
            _composer(),
          ],
        ),
      ),
    );
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          _SquareButton(icon: Icons.arrow_back_ios_new_rounded, tooltip: 'Back', onTap: () => Navigator.pop(context)),
          Expanded(
            child: Column(
              children: [
                Text(widget.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                Text(widget.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12.5, color: AppColors.muted)),
              ],
            ),
          ),
          ListenableBuilder(
            listenable: appState,
            builder: (_, _) => _SquareButton(
              icon: appState.autoSpeak ? Icons.volume_up_rounded : Icons.volume_off_rounded,
              tooltip: appState.autoSpeak ? 'Turn AI voice off' : 'Turn AI voice on',
              onTap: () {
                appState.setAutoSpeak(!appState.autoSpeak);
                if (!appState.autoSpeak) {
                  voice.stopSpeaking();
                  setState(() => _speaking = null);
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItem(_Item item) {
    switch (item) {
      case _AiMessage():
        return _aiBubble(item);
      case _UserMessage():
        return Align(
          alignment: Alignment.centerRight,
          child: _Bubble(text: item.text, mine: true),
        );
      case _Feedback():
        return Align(alignment: Alignment.centerRight, child: _FeedbackCard(result: item.result));
      case _Typing():
        return const Align(alignment: Alignment.centerLeft, child: _TypingBubble());
    }
  }

  Widget _aiBubble(_AiMessage item) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Bubble(text: item.text, mine: false, highlighted: _speaking == item),
          TextButton.icon(
            onPressed: () => _sayAloud(item),
            icon: const Icon(Icons.volume_up_outlined, size: 16),
            label: const Text('Listen'),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.muted,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: const Size(0, 30),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _composer() {
    final hint = _listening
        ? (_heard.isEmpty ? 'Listening…' : _heard)
        : _busy
            ? 'Thinking…'
            : 'Tap the microphone and speak';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
      child: Column(
        children: [
          Text(
            hint,
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              color: _listening && _heard.isNotEmpty ? AppColors.ink : AppColors.muted,
              fontWeight: _listening && _heard.isNotEmpty ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
          const SizedBox(height: 10),
          if (_showKeyboard) ...[
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _typeController,
                    autofocus: true,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _submitTyped(),
                    maxLength: 500,
                    decoration: _inputDecoration('Type your sentence…').copyWith(counterText: ''),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _submitTyped,
                  tooltip: 'Send',
                  style: IconButton.styleFrom(backgroundColor: AppColors.teal, fixedSize: const Size(48, 48)),
                  icon: const Icon(Icons.arrow_forward_rounded),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: () => setState(() => _showKeyboard = !_showKeyboard),
                tooltip: 'Type instead',
                style: IconButton.styleFrom(
                  backgroundColor: _showKeyboard ? AppColors.tealSoft : Colors.transparent,
                  foregroundColor: _showKeyboard ? AppColors.tealDark : AppColors.muted,
                ),
                icon: const Icon(Icons.keyboard_alt_outlined),
              ),
              MicButton(size: 72, listening: _listening, enabled: !_busy, onTap: _toggleMic),
              const SizedBox(width: 48),
            ],
          ),
        ],
      ),
    );
  }
}

InputDecoration _inputDecoration(String hint) {
  OutlineInputBorder border(Color c) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: c, width: 1.5));
  return InputDecoration(
    hintText: hint,
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    enabledBorder: border(AppColors.line),
    focusedBorder: border(AppColors.teal),
  );
}

/// Fades and slides a new conversation item into place.
class _Appear extends StatelessWidget {
  const _Appear({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
      builder: (_, t, child) =>
          Opacity(opacity: t, child: Transform.translate(offset: Offset(0, 8 * (1 - t)), child: child)),
      child: child,
    );
  }
}

class _SquareButton extends StatelessWidget {
  const _SquareButton({required this.icon, required this.tooltip, required this.onTap});
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      tooltip: tooltip,
      icon: Icon(icon, size: 20, color: AppColors.ink),
      style: IconButton.styleFrom(
        backgroundColor: Colors.white,
        fixedSize: const Size(42, 42),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.line),
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.text, required this.mine, this.highlighted = false});
  final String text;
  final bool mine;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    const r = Radius.circular(20);
    const tail = Radius.circular(6);
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
        decoration: BoxDecoration(
          color: mine ? AppColors.teal : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: r,
            topRight: r,
            bottomLeft: mine ? r : tail,
            bottomRight: mine ? tail : r,
          ),
          border: mine ? null : Border.all(color: highlighted ? AppColors.teal : AppColors.line, width: highlighted ? 1.5 : 1),
          boxShadow: mine ? null : softShadow,
        ),
        child: Text(text, style: TextStyle(fontSize: 15.5, height: 1.4, color: mine ? Colors.white : AppColors.ink)),
      ),
    );
  }
}

class _TypingBubble extends StatefulWidget {
  const _TypingBubble();
  @override
  State<_TypingBubble> createState() => _TypingBubbleState();
}

class _TypingBubbleState extends State<_TypingBubble> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
      ),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (_, _) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 3; i++)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 2.5),
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: ((_controller.value * 3).floor() == i) ? AppColors.teal : const Color(0xFFB9C9C5),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The grammar review shown under each sentence the learner says.
class _FeedbackCard extends StatelessWidget {
  const _FeedbackCard({required this.result});
  final CoachResult result;

  @override
  Widget build(BuildContext context) {
    final maxWidth = MediaQuery.sizeOf(context).width * 0.88;

    if (result.isCorrect) {
      return ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(color: AppColors.tealSoft, borderRadius: BorderRadius.circular(18)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.check_circle_rounded, size: 18, color: AppColors.teal),
              const SizedBox(width: 8),
              Flexible(
                child: Text(result.tip.isEmpty ? 'Great sentence!' : result.tip,
                    style: const TextStyle(fontSize: 14, height: 1.4, color: AppColors.tealDark)),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      width: maxWidth,
      padding: const EdgeInsets.fromLTRB(15, 13, 10, 13),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFAF0),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF3DFB3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.edit_outlined, size: 14, color: Color(0xFFB06D09)),
              SizedBox(width: 6),
              Text('BETTER WAY TO SAY IT',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, letterSpacing: 0.5, color: Color(0xFFB06D09))),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(result.corrected,
                      style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, height: 1.4)),
                ),
              ),
              IconButton(
                onPressed: () => voice.speak(result.corrected),
                tooltip: 'Listen to the corrected sentence',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.volume_up_rounded, size: 20, color: AppColors.teal),
              ),
            ],
          ),
          if (result.mistakes.isNotEmpty) ...[
            const Divider(height: 18, color: Color(0xFFECD9AE)),
            for (final m in result.mistakes)
              Padding(
                padding: const EdgeInsets.only(bottom: 8, right: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                        children: [
                          TextSpan(
                            text: m.wrong,
                            style: const TextStyle(color: AppColors.red, decoration: TextDecoration.lineThrough),
                          ),
                          const TextSpan(text: '  →  ', style: TextStyle(color: AppColors.muted)),
                          TextSpan(text: m.right, style: const TextStyle(color: AppColors.tealDark)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(m.explanation, style: const TextStyle(fontSize: 13.5, height: 1.4, color: Color(0xFF5E6C69))),
                  ],
                ),
              ),
          ],
          if (result.tip.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2, right: 6),
              child: Text('💡 ${result.tip}', style: const TextStyle(fontSize: 13, height: 1.4, color: Color(0xFF8A6A22))),
            ),
        ],
      ),
    );
  }
}
