import 'package:flutter/material.dart';

import 'ai_health_analysis_screen.dart';

const _ink = Color(0xFF11111A);
const _muted = Color(0xFF8B8798);
const _bg = Color(0xFFF8F7FB);
const _line = Color(0xFFE9E6F1);
const _brand = Color(0xFF5B2EC6);
const _warningFg = Color(0xFFD97706);
const _warningBg = Color(0xFFFFF7E6);
const _normalFg = Color(0xFF059669);
const _normalBg = Color(0xFFE6F9F1);
const _errorFg = Color(0xFFDC2626);
const _errorBg = Color(0xFFFFECEC);

// ─── Data Model ───────────────────────────────────────────────────────────────

enum _RoundStatus { done, failed }

class _HistoryRound {
  final int roundNumber;
  final String date;
  final String preview;
  final int? score;
  final _RoundStatus status;
  final bool isActive;

  const _HistoryRound({
    required this.roundNumber,
    required this.date,
    required this.preview,
    this.score,
    this.status = _RoundStatus.done,
    this.isActive = false,
  });
}

// ─── Demo Data ────────────────────────────────────────────────────────────────

final _rounds = <_HistoryRound>[
  _HistoryRound(
    roundNumber: 14,
    date: '26/07/2026',
    preview: 'blood test report for Santosh...',
    score: 60,
    isActive: true,
  ),
  _HistoryRound(
    roundNumber: 13,
    date: '26/07/2026',
    preview: 'The blood test report confirms el...',
    score: 60,
  ),
  _HistoryRound(
    roundNumber: 12,
    date: '26/07/2026',
    preview: 'blood test report confirms el...',
    score: 60,
  ),
  _HistoryRound(
    roundNumber: 11,
    date: '26/07/2026',
    preview: 'newly uploaded blood test re...',
    score: 60,
  ),
  _HistoryRound(
    roundNumber: 10,
    date: '26/07/2026',
    preview: 'The blood test results confirm el...',
    score: 60,
  ),
  _HistoryRound(
    roundNumber: 9,
    date: '26/07/2026',
    preview: 'The blood test results reveal elev...',
    score: 60,
  ),
  _HistoryRound(
    roundNumber: 8,
    date: '26/07/2026',
    preview: "The patient's blood test results r...",
    score: 65,
  ),
  _HistoryRound(
    roundNumber: 7,
    date: '26/07/2026',
    preview: 'The uploaded document is a prof...',
    score: 100,
  ),
  _HistoryRound(
    roundNumber: 6,
    date: '26/07/2026',
    preview: 'Analysis could not be completed.',
    status: _RoundStatus.failed,
  ),
  _HistoryRound(
    roundNumber: 5,
    date: '25/07/2026',
    preview: 'Elevated fasting glucose and lipid...',
    score: 58,
  ),
  _HistoryRound(
    roundNumber: 4,
    date: '24/07/2026',
    preview: 'HbA1c trending downward from pr...',
    score: 62,
  ),
  _HistoryRound(
    roundNumber: 3,
    date: '22/07/2026',
    preview: 'Blood sugar within range. Vitamin...',
    score: 70,
  ),
  _HistoryRound(
    roundNumber: 2,
    date: '20/07/2026',
    preview: 'All lipid parameters normal. HbA...',
    score: 75,
  ),
  _HistoryRound(
    roundNumber: 1,
    date: '18/07/2026',
    preview: 'Baseline health analysis completed.',
    score: 72,
  ),
];

// ─── Screen ───────────────────────────────────────────────────────────────────

class AiHistoryScreen extends StatelessWidget {
  const AiHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            // ── Header ──
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(4, 10, 16, 10),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 18,
                    ),
                    color: _ink,
                  ),
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF7C3AED), _brand],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.auto_awesome,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'AI Response History',
                          style: TextStyle(
                            color: _ink,
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          '14 rounds · rolling context',
                          style: TextStyle(
                            color: _muted,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, thickness: 1, color: _line),

            // ── List ──
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                itemCount: _rounds.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final round = _rounds[index];
                  return GestureDetector(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AiHealthAnalysisScreen(
                          roundNumber: round.roundNumber,
                          isFailed: round.status == _RoundStatus.failed,
                        ),
                      ),
                    ),
                    child: _RoundCard(round: round),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Round Card ───────────────────────────────────────────────────────────────

class _RoundCard extends StatelessWidget {
  final _HistoryRound round;
  const _RoundCard({required this.round});

  Color _scoreColor(int score) {
    if (score >= 80) return _normalFg;
    if (score >= 60) return _warningFg;
    return _errorFg;
  }

  Color _scoreBg(int score) {
    if (score >= 80) return _normalBg;
    if (score >= 60) return _warningBg;
    return _errorBg;
  }

  @override
  Widget build(BuildContext context) {
    final isFailed = round.status == _RoundStatus.failed;
    final isActive = round.isActive;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isActive ? _brand : _line,
          width: isActive ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: isActive
                ? _brand.withValues(alpha: 0.08)
                : Colors.black.withValues(alpha: 0.03),
            blurRadius: isActive ? 12 : 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Round info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      'Round\n#${round.roundNumber}',
                      style: TextStyle(
                        color: isActive ? _brand : _ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(width: 10),
                    if (isFailed)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: _errorBg,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'Failed',
                          style: TextStyle(
                            color: _errorFg,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    const SizedBox(width: 6),
                    Text(
                      round.date,
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  round.preview,
                  style: TextStyle(
                    color: isFailed ? _muted : _ink,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),

          // Score badge
          if (round.score != null)
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: _scoreBg(round.score!),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _scoreColor(round.score!).withValues(alpha: 0.35),
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                '${round.score}',
                style: TextStyle(
                  color: _scoreColor(round.score!),
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
            )
          else
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: _errorBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _errorFg.withValues(alpha: 0.3)),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.close_rounded,
                color: _errorFg,
                size: 20,
              ),
            ),
        ],
      ),
    );
  }
}
