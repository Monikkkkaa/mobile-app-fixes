import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../provider/ai_provider.dart';
import '../../../../core/services/health_analysis_service.dart';
import 'ai_health_analysis_screen.dart';

// ─── Colours ──────────────────────────────────────────────────────────────────
const _ink      = Color(0xFF11111A);
const _muted    = Color(0xFF8B8798);
const _bg       = Color(0xFFF8F7FB);
const _line     = Color(0xFFE9E6F1);
const _brand    = Color(0xFF5B2EC6);
const _warningFg = Color(0xFFD97706);
const _warningBg = Color(0xFFFFF7E6);
const _normalFg  = Color(0xFF059669);
const _normalBg  = Color(0xFFE6F9F1);
const _errorFg   = Color(0xFFDC2626);
const _errorBg   = Color(0xFFFFECEC);

// ─── Screen ───────────────────────────────────────────────────────────────────

class AiHistoryScreen extends ConsumerWidget {
  const AiHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(aiHistoryProvider);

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
                    icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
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
                    child: const Icon(Icons.auto_awesome, color: Colors.white, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'AI Response History',
                          style: TextStyle(color: _ink, fontSize: 15, fontWeight: FontWeight.w900),
                        ),
                        Text(
                          state.isLoading
                              ? 'Loading…'
                              : '${state.total} round${state.total == 1 ? '' : 's'} · rolling context',
                          style: const TextStyle(color: _muted, fontSize: 11, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: state.isLoading
                        ? null
                        : () => ref.read(aiHistoryProvider.notifier).load(),
                    icon: state.isLoading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: _brand),
                          )
                        : const Icon(Icons.refresh_rounded, size: 20, color: _brand),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, thickness: 1, color: _line),

            // ── Body ──
            Expanded(child: _buildBody(context, ref, state)),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, WidgetRef ref, AiHistoryState state) {
    if (state.isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: _brand, strokeWidth: 2.5),
      );
    }

    if (state.error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded, color: _muted, size: 48),
              const SizedBox(height: 16),
              Text(
                state.error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: _muted, fontSize: 13),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () => ref.read(aiHistoryProvider.notifier).load(),
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Try Again'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _brand,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (state.rounds.isEmpty) {
      return const Center(
        child: Text(
          'No analysis history yet.',
          style: TextStyle(color: _muted, fontSize: 14),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async => ref.read(aiHistoryProvider.notifier).load(),
      color: _brand,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        itemCount: state.rounds.length,
        separatorBuilder: (context, index) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final round = state.rounds[index];
          final isActive = index == 0;
          return GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AiHealthAnalysisScreen(preloadedRound: round),
              ),
            ),
            child: _RoundCard(round: round, isActive: isActive),
          );
        },
      ),
    );
  }
}

// ─── Round Card ───────────────────────────────────────────────────────────────

class _RoundCard extends StatelessWidget {
  final HaRound round;
  final bool isActive;
  const _RoundCard({required this.round, required this.isActive});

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

  String _formatDate(DateTime? dt) {
    if (dt == null) return '';
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final isFailed = round.isFailed;
    final score = round.result?.overallHealthScore;
    final date = _formatDate(round.createdAt);

    String preview = '';
    if (round.result?.summary.isNotEmpty == true) {
      preview = round.result!.summary;
    } else if (isFailed) {
      preview = round.errorMessage ?? 'Analysis could not be completed.';
    } else if (round.isPending) {
      preview = 'Analysis in progress…';
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isActive ? _brand : _line, width: isActive ? 1.5 : 1),
        boxShadow: [
          BoxShadow(
            color: isActive ? _brand.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.03),
            blurRadius: isActive ? 12 : 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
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
                    const SizedBox(width: 8),
                    if (isFailed)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(color: _errorBg, borderRadius: BorderRadius.circular(6)),
                        child: const Text('Failed', style: TextStyle(color: _errorFg, fontSize: 10, fontWeight: FontWeight.w700)),
                      )
                    else if (round.isPending)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(color: _warningBg, borderRadius: BorderRadius.circular(6)),
                        child: const Text('Processing', style: TextStyle(color: _warningFg, fontSize: 10, fontWeight: FontWeight.w700)),
                      ),
                    const SizedBox(width: 4),
                    if (date.isNotEmpty)
                      Text(date, style: const TextStyle(color: _muted, fontSize: 11.5, fontWeight: FontWeight.w500)),
                  ],
                ),
                if (preview.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    preview,
                    style: TextStyle(color: isFailed ? _muted : _ink, fontSize: 12.5, fontWeight: FontWeight.w500),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          if (score != null)
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: _scoreBg(score),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _scoreColor(score).withValues(alpha: 0.35)),
              ),
              alignment: Alignment.center,
              child: Text('$score', style: TextStyle(color: _scoreColor(score), fontSize: 16, fontWeight: FontWeight.w900)),
            )
          else
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: isFailed ? _errorBg : _warningBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: isFailed ? _errorFg.withValues(alpha: 0.3) : _warningFg.withValues(alpha: 0.3)),
              ),
              alignment: Alignment.center,
              child: Icon(
                isFailed ? Icons.close_rounded : Icons.hourglass_empty_rounded,
                color: isFailed ? _errorFg : _warningFg,
                size: 20,
              ),
            ),
        ],
      ),
    );
  }
}
