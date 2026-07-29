import 'dart:math';
import 'package:flutter/material.dart';

import '../core/services/auth_service.dart';

const _sagePurple = Color(0xFF5B2EC6);
const _sagePurpleDark = Color(0xFF4520A0);
const _sageInk = Color(0xFF11111A);
const _sageMuted = Color(0xFF8B8798);
const _sageBg = Color(0xFFF8F7FB);
const _sageLine = Color(0xFFE9E6F1);
const _sageUserBubble = Color(0xFF5B2EC6);

// ─── Entry point ────────────────────────────────────────────────────────────

class SageScreen extends StatefulWidget {
  const SageScreen({super.key});

  @override
  State<SageScreen> createState() => _SageScreenState();
}

class _SageScreenState extends State<SageScreen> {
  final List<_SageMessage> _messages = [];
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();
  bool _chatStarted = false;
  bool _thinking = false;
  String _userName = 'Rajesh';
  String _careManagerName = 'Amit Patel';

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final profile = await AuthService.instance.getProfile();
      if (!mounted) return;
      final raw = profile as Map<String, dynamic>? ?? {};
      final name = _firstNonEmpty([
        raw['name'],
        raw['full_name'],
        '${raw['f_name'] ?? ''} ${raw['l_name'] ?? ''}'.trim(),
      ]);
      final manager = raw['care_manager'] is Map
          ? Map<String, dynamic>.from(raw['care_manager'] as Map)
          : <String, dynamic>{};
      final managerName = _firstNonEmpty([
        manager['name'],
        manager['full_name'],
        raw['care_manager_name'],
        raw['careManagerName'],
      ]);
      setState(() {
        if (name.isNotEmpty) _userName = _firstName(name);
        if (managerName.isNotEmpty) _careManagerName = managerName;
      });
    } catch (_) {}
  }

  String _firstName(String full) {
    final parts = full.trim().split(RegExp(r'\s+'));
    return parts.isNotEmpty ? parts.first : full;
  }

  String _firstNonEmpty(List<Object?> values) {
    for (final v in values) {
      final s = v?.toString().trim() ?? '';
      if (s.isNotEmpty) return s;
    }
    return '';
  }

  void _sendPrompt(String text) {
    if (text.trim().isEmpty) return;
    _input.clear();
    setState(() {
      _chatStarted = true;
      _thinking = true;
      _messages.add(_SageMessage(text: text, isUser: true, time: TimeOfDay.now()));
    });
    _scrollToBottom();

    // Simulate Sage reply
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (!mounted) return;
      setState(() {
        _thinking = false;
        _messages.add(_SageMessage(
          text: _sageMockReply(text),
          isUser: false,
          time: TimeOfDay.now(),
        ));
      });
      _scrollToBottom();
    });
  }

  String _sageMockReply(String prompt) {
    final lower = prompt.toLowerCase();
    if (lower.contains('lab') || lower.contains('hba1c')) {
      return 'Your HbA1c is 8.2%, above the 6.5% target — it reflects average blood sugar over ~3 months. Dr. Mehta added a note in your Thu appointment to discuss adjusting your plan.';
    }
    if (lower.contains('metformin') || lower.contains('medication') || lower.contains('med')) {
      return 'Your Metformin 500mg dose was due at 8:00 AM. I\'ve noted that you took it. Would you like me to remind you tomorrow at the same time?';
    }
    if (lower.contains('eat') || lower.contains('food') || lower.contains('diet')) {
      return 'Before a lab test, it\'s best to fast for at least 8–12 hours. Avoid coffee, juice, and any sweetened drinks. Plain water is fine. I can remind you the night before your next test if you\'d like!';
    }
    if (lower.contains('remind') || lower.contains('reminder')) {
      return 'Done! I\'ve set a reminder for your medications today. I\'ll also loop in $_careManagerName if you miss more than two doses in a row.';
    }
    if (lower.contains('book') || lower.contains('home visit') || lower.contains('visit')) {
      return 'I can help you book a home visit. Should I check availability for this week? Your nearest diagnostics centre is 2.3 km away.';
    }
    if (lower.contains('blood pressure') || lower.contains('bp')) {
      return 'Your last recorded blood pressure was 128/82 mmHg on 25 Jun. That\'s slightly above the ideal range. Dr. Mehta recommends tracking it daily for the next 2 weeks.';
    }
    return 'I\'m on it! Let me check your latest health data and get back to you. If this needs a human touch, I\'ll loop in $_careManagerName right away.';
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _sageBg,
      body: SafeArea(
        child: Column(
          children: [
            _SageAppBar(careManagerName: _careManagerName),
            Expanded(
              child: _chatStarted
                  ? _ChatView(
                      messages: _messages,
                      thinking: _thinking,
                      scroll: _scroll,
                    )
                  : _IntroView(
                      userName: _userName,
                      careManagerName: _careManagerName,
                      onPromptTap: _sendPrompt,
                    ),
            ),
            _InputBar(
              controller: _input,
              onSend: () => _sendPrompt(_input.text),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── App Bar ────────────────────────────────────────────────────────────────

class _SageAppBar extends StatelessWidget {
  final String careManagerName;
  const _SageAppBar({required this.careManagerName});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(4, 8, 16, 8),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: _sageLine)),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
            color: _sageInk,
          ),
          _SageAvatar(size: 38),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Sage',
                  style: TextStyle(
                    color: _sageInk,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  'Health concierge',
                  style: TextStyle(
                    color: _sageMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.more_vert_rounded, size: 20),
            color: _sageMuted,
          ),
        ],
      ),
    );
  }
}

// ─── Sage Avatar ────────────────────────────────────────────────────────────

class _SageAvatar extends StatelessWidget {
  final double size;
  const _SageAvatar({this.size = 44});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF7C3AED), Color(0xFF5B2EC6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: Icon(
        Icons.auto_awesome,
        color: Colors.white,
        size: size * 0.48,
      ),
    );
  }
}

// ─── Intro View ─────────────────────────────────────────────────────────────

class _IntroView extends StatelessWidget {
  final String userName;
  final String careManagerName;
  final ValueChanged<String> onPromptTap;

  static const _suggestions = [
    'What should I eat before my lab test?',
    'Remind me about today\'s medications',
    'Explain my HbA1c result',
    'Book a home visit',
  ];

  const _IntroView({
    required this.userName,
    required this.careManagerName,
    required this.onPromptTap,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 32, 22, 24),
      child: Column(
        children: [
          // Big avatar
          _SageAvatar(size: 72),
          const SizedBox(height: 20),
          Text(
            'Hi $userName, I\'m Sage',
            style: const TextStyle(
              color: _sageInk,
              fontSize: 24,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 10),
          RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: const TextStyle(
                color: _sageMuted,
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                height: 1.55,
              ),
              children: [
                const TextSpan(
                  text: 'Ask about your care plan, medications, or\nresults — or book a service. I\'ll loop in ',
                ),
                TextSpan(
                  text: careManagerName,
                  style: const TextStyle(
                    color: _sagePurple,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const TextSpan(text: ' when you need a person.'),
              ],
            ),
          ),
          const SizedBox(height: 36),
          ..._suggestions.map(
            (s) => _SuggestionTile(label: s, onTap: () => onPromptTap(s)),
          ),
        ],
      ),
    );
  }
}

class _SuggestionTile extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _SuggestionTile({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _sageLine),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              const Icon(Icons.auto_awesome, color: _sagePurple, size: 16),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: _sageInk,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Chat View ──────────────────────────────────────────────────────────────

class _ChatView extends StatelessWidget {
  final List<_SageMessage> messages;
  final bool thinking;
  final ScrollController scroll;

  const _ChatView({
    required this.messages,
    required this.thinking,
    required this.scroll,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      controller: scroll,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
      itemCount: messages.length + (thinking ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == messages.length) {
          return const _ThinkingBubble();
        }
        final msg = messages[index];
        return _MessageBubble(message: msg);
      },
    );
  }
}

class _SageMessage {
  final String text;
  final bool isUser;
  final TimeOfDay time;

  const _SageMessage({
    required this.text,
    required this.isUser,
    required this.time,
  });
}

class _MessageBubble extends StatelessWidget {
  final _SageMessage message;
  const _MessageBubble({required this.message});

  String _formatTime(TimeOfDay t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m AM';
  }

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.72,
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: isUser ? _sageUserBubble : Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(isUser ? 18 : 4),
                  bottomRight: Radius.circular(isUser ? 4 : 18),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isUser ? 0.12 : 0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                message.text,
                style: TextStyle(
                  color: isUser ? Colors.white : _sageInk,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  height: 1.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _formatTime(message.time),
            style: TextStyle(
              color: _sageMuted.withValues(alpha: 0.7),
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _ThinkingBubble extends StatefulWidget {
  const _ThinkingBubble();

  @override
  State<_ThinkingBubble> createState() => _ThinkingBubbleState();
}

class _ThinkingBubbleState extends State<_ThinkingBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(18),
            bottomRight: Radius.circular(18),
            bottomLeft: Radius.circular(4),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (_, __) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(3, (i) {
                final phase = ((_ctrl.value * 3) - i).clamp(0.0, 1.0);
                final bounce = sin(phase * pi);
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Transform.translate(
                    offset: Offset(0, -5 * bounce),
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: _sagePurple.withValues(alpha: 0.6 + 0.4 * bounce),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                );
              }),
            );
          },
        ),
      ),
    );
  }
}

// ─── Input Bar ──────────────────────────────────────────────────────────────

class _InputBar extends StatefulWidget {
  final TextEditingController controller;
  final VoidCallback onSend;

  const _InputBar({required this.controller, required this.onSend});

  @override
  State<_InputBar> createState() => _InputBarState();
}

class _InputBarState extends State<_InputBar> {
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(() {
      final has = widget.controller.text.trim().isNotEmpty;
      if (has != _hasText) setState(() => _hasText = has);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: _sageLine)),
      ),
      child: Row(
        children: [
          // Plus button
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: _sageLine),
            ),
            child: Icon(Icons.add, size: 18, color: _sageMuted),
          ),
          const SizedBox(width: 10),
          // Text field
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: _sageBg,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: _sageLine),
              ),
              child: TextField(
                controller: widget.controller,
                style: const TextStyle(
                  color: _sageInk,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => widget.onSend(),
                decoration: const InputDecoration(
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                  border: InputBorder.none,
                  hintText: 'Message Sage...',
                  hintStyle: TextStyle(
                    color: _sageMuted,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          // Send button
          GestureDetector(
            onTap: widget.onSend,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                gradient: _hasText
                    ? const LinearGradient(
                        colors: [Color(0xFF7C3AED), _sagePurple],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : null,
                color: _hasText ? null : _sageLine,
                shape: BoxShape.circle,
                boxShadow: _hasText
                    ? [
                        BoxShadow(
                          color: _sagePurple.withValues(alpha: 0.35),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        )
                      ]
                    : null,
              ),
              child: Icon(
                Icons.send_rounded,
                color: _hasText ? Colors.white : _sageMuted,
                size: 18,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
