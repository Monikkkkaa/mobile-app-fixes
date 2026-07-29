import 'package:flutter/material.dart';

import 'ai_history_screen.dart';
import '../core/services/health_analysis_service.dart';

// ─── Colours ─────────────────────────────────────────────────────────────────
const _ink = Color(0xFF11111A);
const _muted = Color(0xFF8B8798);
const _bg = Color(0xFFF8F7FB);
const _line = Color(0xFFE9E6F1);
const _brand = Color(0xFF5B2EC6);
const _sectionLabel = Color(0xFF8B8798);

const _criticalBg = Color(0xFFFFECEC);
const _criticalFg = Color(0xFFDC2626);
const _warningBg = Color(0xFFFFF7E6);
const _warningFg = Color(0xFFD97706);
const _normalBg = Color(0xFFE6F9F1);
const _normalFg = Color(0xFF059669);

const _riskBg = Color(0xFFFFF7E6);
const _riskFg = Color(0xFF92400E);
const _followBg = Color(0xFFF0EAFB);
const _followFg = Color(0xFF5B2EC6);

// ─── Main Screen ─────────────────────────────────────────────────────────────

class AiHealthAnalysisScreen extends StatefulWidget {
  /// When launched from history, pass the specific round. null = load latest.
  final HaRound? preloadedRound;

  const AiHealthAnalysisScreen({super.key, this.preloadedRound});

  @override
  State<AiHealthAnalysisScreen> createState() => _AiHealthAnalysisScreenState();
}

class _AiHealthAnalysisScreenState extends State<AiHealthAnalysisScreen> {
  HaRound? _round;
  bool _loading = true;
  bool _refreshing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.preloadedRound != null) {
      _round = widget.preloadedRound;
      _loading = false;
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final round = await HealthAnalysisService.instance.getLatest();
      if (mounted) {
        setState(() {
          _round = round;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().replaceFirst('ApiException', 'Error');
          _loading = false;
        });
      }
    }
  }

  Future<void> _onRefresh() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      final round = await HealthAnalysisService.instance.getLatest();
      if (mounted) setState(() => _round = round);
    } catch (_) {}
    if (mounted) setState(() => _refreshing = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            _AppBar(
              refreshing: _refreshing,
              onRefresh: _onRefresh,
              roundNumber: _round?.roundNumber ?? 0,
              isFailed: _round?.isFailed ?? false,
            ),
            const Divider(height: 1, thickness: 1, color: _line),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: _brand, strokeWidth: 2.5),
            SizedBox(height: 16),
            Text(
              'Loading AI Health Analysis…',
              style: TextStyle(color: _muted, fontSize: 13, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      );
    }

    if (_error != null) {
      return _ErrorView(message: _error!, onRetry: _load);
    }

    if (_round == null) {
      return _EmptyView(onRefresh: _load);
    }

    if (_round!.isFailed) {
      return _FailedBody(round: _round!);
    }

    if (_round!.isPending) {
      return _PendingBody(round: _round!, onRefresh: _onRefresh);
    }

    return RefreshIndicator(
      onRefresh: _onRefresh,
      color: _brand,
      child: _NormalBody(round: _round!),
    );
  }
}

// ─── App Bar ─────────────────────────────────────────────────────────────────

class _AppBar extends StatelessWidget {
  final bool refreshing;
  final VoidCallback onRefresh;
  final int roundNumber;
  final bool isFailed;

  const _AppBar({
    required this.refreshing,
    required this.onRefresh,
    required this.roundNumber,
    required this.isFailed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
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
                  'AI Health Analysis',
                  style: TextStyle(color: _ink, fontSize: 15, fontWeight: FontWeight.w900),
                ),
                Text(
                  roundNumber > 0
                      ? 'Round #$roundNumber · Rolling Context'
                      : 'AI-powered health insights',
                  style: const TextStyle(color: _muted, fontSize: 11, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
          // History icon
          GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AiHistoryScreen()),
            ),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: const Color(0xFFF0EAFB),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _brand.withValues(alpha: 0.25)),
              ),
              child: const Icon(Icons.history_rounded, color: _brand, size: 18),
            ),
          ),
          const SizedBox(width: 8),
          // Refresh button
          GestureDetector(
            onTap: refreshing ? null : onRefresh,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: refreshing ? _line : const Color(0xFFF0EAFB),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _brand.withValues(alpha: 0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  refreshing
                      ? const SizedBox(
                          width: 13,
                          height: 13,
                          child: CircularProgressIndicator(strokeWidth: 2, color: _brand),
                        )
                      : const Icon(Icons.refresh_rounded, size: 14, color: _brand),
                  const SizedBox(width: 5),
                  Text(
                    refreshing ? 'Refreshing' : 'Refresh',
                    style: const TextStyle(color: _brand, fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Normal (completed) Body ──────────────────────────────────────────────────

class _NormalBody extends StatelessWidget {
  final HaRound round;
  const _NormalBody({required this.round});

  @override
  Widget build(BuildContext context) {
    final result = round.result!;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        _DateModelRow(round: round),
        const SizedBox(height: 14),
        _HealthScoreCard(round: round, result: result),
        const SizedBox(height: 20),
        const _SectionHeader(icon: Icons.article_outlined, label: 'EXECUTIVE SUMMARY'),
        const SizedBox(height: 10),
        _SummaryCard(summary: result.summary),
        const SizedBox(height: 20),
        const _SectionHeader(icon: Icons.show_chart, label: 'KEY CLINICAL FINDINGS', iconColor: _brand),
        const SizedBox(height: 10),
        if (result.keyFindings.isEmpty)
          _EmptyCard(text: 'No specific abnormal findings highlighted.')
        else
          _FindingsList(findings: result.keyFindings),
        const SizedBox(height: 20),
        const _SectionHeader(
          icon: Icons.check_circle_outline,
          label: 'ACTIONABLE RECOMMENDATIONS',
          iconColor: Color(0xFF059669),
        ),
        const SizedBox(height: 10),
        if (result.recommendations.isEmpty)
          _EmptyCard(text: 'No recommendations currently listed.')
        else
          _RecommendationsList(recommendations: result.recommendations),
        const SizedBox(height: 20),
        const _SectionHeader(
          icon: Icons.warning_amber_rounded,
          label: 'IDENTIFIED RISK FACTORS',
          iconColor: _warningFg,
        ),
        const SizedBox(height: 10),
        if (result.riskFactors.isEmpty)
          _EmptyCard(text: 'No elevated risk factors noted.')
        else
          _ChipList(items: result.riskFactors, bg: _riskBg, fg: _riskFg, borderColor: _warningFg),
        const SizedBox(height: 20),
        const _SectionHeader(
          icon: Icons.trending_up_rounded,
          label: 'SUGGESTED FOLLOW-UP TESTS',
          iconColor: _brand,
        ),
        const SizedBox(height: 10),
        if (result.followUpTests.isEmpty)
          _EmptyCard(text: 'No follow-up tests suggested.')
        else
          _ChipList(items: result.followUpTests, bg: _followBg, fg: _followFg, borderColor: _brand),
      ],
    );
  }
}

// ─── Pending Body ─────────────────────────────────────────────────────────────

class _PendingBody extends StatelessWidget {
  final HaRound round;
  final VoidCallback onRefresh;
  const _PendingBody({required this.round, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF7C3AED), _brand],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(Icons.auto_awesome, color: Colors.white, size: 32),
            ),
            const SizedBox(height: 20),
            Text(
              round.status == 'processing'
                  ? 'Analysis in Progress…'
                  : 'Analysis Queued',
              style: const TextStyle(
                color: _ink,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Gemini AI is analyzing your health documents. This usually takes 20–60 seconds. Pull down to refresh.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _muted, fontSize: 13, height: 1.6, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 24),
            const CircularProgressIndicator(color: _brand, strokeWidth: 2),
            const SizedBox(height: 24),
            TextButton.icon(
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Check Again'),
              style: TextButton.styleFrom(foregroundColor: _brand),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Failed Body ──────────────────────────────────────────────────────────────

class _FailedBody extends StatelessWidget {
  final HaRound round;
  const _FailedBody({required this.round});

  @override
  Widget build(BuildContext context) {
    final date = _formatDate(round.createdAt);
    final model = round.aiModelUsed.isNotEmpty ? round.aiModelUsed : 'gemini';
    final errorMsg = round.errorMessage?.isNotEmpty == true
        ? round.errorMessage!
        : 'This round failed to process the uploaded file. Try analyzing it again.';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        // Failed badge + date row
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFFFECEC),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Failed',
                style: TextStyle(color: Color(0xFFDC2626), fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
            const Spacer(),
            Text(
              '$date · $model',
              style: const TextStyle(color: _muted, fontSize: 11, fontWeight: FontWeight.w500),
            ),
          ],
        ),
        const SizedBox(height: 16),
        // Score card (0)
        _ScoreBox(score: 0, label: 'High Risk / Critical', roundNumber: round.roundNumber),
        const SizedBox(height: 24),
        const _SectionHeader(icon: Icons.article_outlined, label: 'EXECUTIVE SUMMARY'),
        const SizedBox(height: 10),
        _EmptyCard(text: 'No summary provided.'),
        const SizedBox(height: 24),
        const _SectionHeader(icon: Icons.show_chart, label: 'KEY CLINICAL FINDINGS', iconColor: _brand),
        const SizedBox(height: 10),
        _EmptyCard(text: 'No specific abnormal findings highlighted.'),
        const SizedBox(height: 24),
        const _SectionHeader(
          icon: Icons.check_circle_outline,
          label: 'ACTIONABLE RECOMMENDATIONS',
          iconColor: Color(0xFF059669),
        ),
        const SizedBox(height: 10),
        _EmptyCard(text: 'No recommendations currently listed.'),
        const SizedBox(height: 24),
        const _SectionHeader(icon: Icons.warning_amber_rounded, label: 'IDENTIFIED RISK FACTORS', iconColor: _warningFg),
        const SizedBox(height: 10),
        _EmptyCard(text: 'No elevated risk factors noted.'),
        const SizedBox(height: 16),
        // Error banner
        Container(
          padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
          decoration: BoxDecoration(
            color: const Color(0xFFFFECEC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFDC2626).withValues(alpha: 0.3)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.warning_amber_rounded, color: Color(0xFFDC2626), size: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  errorMsg,
                  style: const TextStyle(
                    color: Color(0xFFDC2626),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ─── Empty / Error / No-data views ────────────────────────────────────────────

class _EmptyView extends StatelessWidget {
  final VoidCallback onRefresh;
  const _EmptyView({required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: const Color(0xFFF0EAFB),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(Icons.auto_awesome, color: _brand, size: 32),
            ),
            const SizedBox(height: 20),
            const Text(
              'No Analysis Yet',
              style: TextStyle(color: _ink, fontSize: 18, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 10),
            const Text(
              'Upload a medical document (blood test, lab report, etc.) to get your first AI-powered health analysis.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _muted, fontSize: 13, height: 1.6, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 24),
            TextButton.icon(
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Refresh'),
              style: TextButton.styleFrom(foregroundColor: _brand),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, color: _muted, size: 48),
            const SizedBox(height: 16),
            const Text(
              'Could not load analysis',
              style: TextStyle(color: _ink, fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _muted, fontSize: 12.5, height: 1.55),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: onRetry,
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
}

// ─── Shared Widgets ───────────────────────────────────────────────────────────

class _DateModelRow extends StatelessWidget {
  final HaRound round;
  const _DateModelRow({required this.round});

  @override
  Widget build(BuildContext context) {
    final date = _formatDate(round.result?.analyzedAt ?? round.createdAt);
    final model = round.aiModelUsed.isNotEmpty ? round.aiModelUsed : 'gemini';
    return Text(
      '$date · $model',
      style: const TextStyle(color: _muted, fontSize: 11.5, fontWeight: FontWeight.w500),
    );
  }
}

class _HealthScoreCard extends StatelessWidget {
  final HaRound round;
  final HaAnalysisResult result;
  const _HealthScoreCard({required this.round, required this.result});

  @override
  Widget build(BuildContext context) {
    return _ScoreBox(
      score: result.overallHealthScore,
      label: result.scoreLabel,
      roundNumber: round.roundNumber,
    );
  }
}

class _ScoreBox extends StatelessWidget {
  final int score;
  final String label;
  final int roundNumber;
  const _ScoreBox({required this.score, required this.label, required this.roundNumber});

  Color get _fg {
    if (score >= 80) return _normalFg;
    if (score >= 60) return _warningFg;
    return _criticalFg;
  }

  Color get _bg {
    if (score >= 80) return _normalBg;
    if (score >= 60) return _warningBg;
    return _criticalBg;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _line),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: _bg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _fg.withValues(alpha: 0.35), width: 1.5),
            ),
            alignment: Alignment.center,
            child: Text(
              '$score',
              style: TextStyle(color: _fg, fontSize: 28, fontWeight: FontWeight.w900),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'OVERALL HEALTH SCORE',
                  style: TextStyle(color: _sectionLabel, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 0.8),
                ),
                const SizedBox(height: 4),
                Text(label, style: const TextStyle(color: _ink, fontSize: 15, fontWeight: FontWeight.w900)),
                const SizedBox(height: 6),
                if (roundNumber > 0)
                  Row(
                    children: [
                      const Icon(Icons.access_time_rounded, size: 12, color: _muted),
                      const SizedBox(width: 4),
                      Text(
                        'Round #$roundNumber · Rolling Context',
                        style: const TextStyle(color: _muted, fontSize: 11, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color iconColor;

  const _SectionHeader({
    required this.icon,
    required this.label,
    this.iconColor = _muted,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 15, color: iconColor),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            color: _sectionLabel,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.9,
          ),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String summary;
  const _SummaryCard({required this.summary});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _line),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Text(
        summary.isNotEmpty ? summary : 'No summary provided.',
        style: const TextStyle(
          color: _ink,
          fontSize: 13.5,
          height: 1.65,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  final String text;
  const _EmptyCard({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _line),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 6, offset: const Offset(0, 1))],
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: _muted,
          fontSize: 13,
          fontStyle: FontStyle.italic,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

// ─── Findings ─────────────────────────────────────────────────────────────────

class _FindingsList extends StatelessWidget {
  final List<HaKeyFinding> findings;
  const _FindingsList({required this.findings});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: findings
          .map((f) => Padding(padding: const EdgeInsets.only(bottom: 10), child: _FindingCard(finding: f)))
          .toList(),
    );
  }
}

class _FindingCard extends StatelessWidget {
  final HaKeyFinding finding;
  const _FindingCard({required this.finding});

  @override
  Widget build(BuildContext context) {
    final Color badgeBg;
    final Color badgeFg;
    final String label;
    switch (finding.severity.toLowerCase()) {
      case 'critical':
        badgeBg = _criticalBg;
        badgeFg = _criticalFg;
        label = 'CRITICAL';
        break;
      case 'warning':
        badgeBg = _warningBg;
        badgeFg = _warningFg;
        label = 'WARNING';
        break;
      default:
        badgeBg = _normalBg;
        badgeFg = _normalFg;
        label = 'NORMAL';
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _line),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 6, offset: const Offset(0, 1))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  finding.category.toUpperCase(),
                  style: const TextStyle(color: _sectionLabel, fontSize: 9.5, fontWeight: FontWeight.w800, letterSpacing: 0.8),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(color: badgeBg, borderRadius: BorderRadius.circular(6)),
                child: Text(label, style: TextStyle(color: badgeFg, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(finding.finding, style: const TextStyle(color: _ink, fontSize: 14, fontWeight: FontWeight.w800)),
          if (finding.value.isNotEmpty || finding.normalRange.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                if (finding.value.isNotEmpty)
                  Text(finding.value, style: const TextStyle(color: _ink, fontSize: 13, fontWeight: FontWeight.w700)),
                if (finding.value.isNotEmpty && finding.normalRange.isNotEmpty)
                  const SizedBox(width: 10),
                if (finding.normalRange.isNotEmpty)
                  Expanded(
                    child: Text(finding.normalRange, style: const TextStyle(color: _muted, fontSize: 11.5, fontWeight: FontWeight.w500)),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// ─── Recommendations ──────────────────────────────────────────────────────────

class _RecommendationsList extends StatelessWidget {
  final List<HaRecommendation> recommendations;
  const _RecommendationsList({required this.recommendations});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: recommendations
          .map((r) => Padding(padding: const EdgeInsets.only(bottom: 10), child: _RecommendationCard(rec: r)))
          .toList(),
    );
  }
}

class _RecommendationCard extends StatelessWidget {
  final HaRecommendation rec;
  const _RecommendationCard({required this.rec});

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final String label;
    switch (rec.priority.toLowerCase()) {
      case 'high':
        bg = const Color(0xFFDC2626);
        label = 'HIGH';
        break;
      case 'medium':
        bg = const Color(0xFFD97706);
        label = 'MEDIUM';
        break;
      default:
        bg = _normalFg;
        label = 'LOW';
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _line),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 6, offset: const Offset(0, 1))],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
            child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(rec.area, style: const TextStyle(color: _ink, fontSize: 14, fontWeight: FontWeight.w800)),
                const SizedBox(height: 5),
                Text(rec.suggestion, style: const TextStyle(color: _muted, fontSize: 12.5, height: 1.55, fontWeight: FontWeight.w500)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Chip List (risk factors & follow-up tests) ────────────────────────────────

class _ChipList extends StatelessWidget {
  final List<String> items;
  final Color bg;
  final Color fg;
  final Color borderColor;
  const _ChipList({required this.items, required this.bg, required this.fg, required this.borderColor});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: items
          .map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: borderColor.withValues(alpha: 0.25)),
                  ),
                  child: Text(item, style: TextStyle(color: fg, fontSize: 13, fontWeight: FontWeight.w600, height: 1.5)),
                ),
              ))
          .toList(),
    );
  }
}

// ─── Helpers ─────────────────────────────────────────────────────────────────

String _formatDate(DateTime? dt) {
  if (dt == null) return '';
  return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
}
