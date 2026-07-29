import 'package:flutter/material.dart';

import 'ai_history_screen.dart';

// ─── Colours ─────────────────────────────────────────────────────────────────
const _ink = Color(0xFF11111A);
const _muted = Color(0xFF8B8798);
const _bg = Color(0xFFF8F7FB);
const _line = Color(0xFFE9E6F1);
const _brand = Color(0xFF5B2EC6);
const _sectionLabel = Color(0xFF8B8798);

// severity badge colours
const _criticalBg = Color(0xFFFFECEC);
const _criticalFg = Color(0xFFDC2626);
const _warningBg = Color(0xFFFFF7E6);
const _warningFg = Color(0xFFD97706);
const _normalBg = Color(0xFFE6F9F1);
const _normalFg = Color(0xFF059669);

// recommendation priority colours
const _highBg = Color(0xFFDC2626);
const _mediumBg = Color(0xFFD97706);

// risk factor / follow-up chip colours
const _riskBg = Color(0xFFFFF7E6);
const _riskFg = Color(0xFF92400E);
const _followBg = Color(0xFFF0EAFB);
const _followFg = Color(0xFF5B2EC6);

// ─── Data Models ─────────────────────────────────────────────────────────────

enum _Severity { critical, warning, normal }

class _Finding {
  final String panel;
  final _Severity severity;
  final String title;
  final String value;
  final String normal;

  const _Finding({
    required this.panel,
    required this.severity,
    required this.title,
    required this.value,
    required this.normal,
  });
}

enum _Priority { high, medium }

class _Recommendation {
  final _Priority priority;
  final String title;
  final String body;

  const _Recommendation({
    required this.priority,
    required this.title,
    required this.body,
  });
}

// ─── Static Demo Data ─────────────────────────────────────────────────────────

const _findings = <_Finding>[
  _Finding(
    panel: 'BLOOD SUGAR PANEL',
    severity: _Severity.critical,
    title: 'Elevated HbA1c indicating diabetes range',
    value: '6.9\n%',
    normal: 'Normal: < 5.7 %',
  ),
  _Finding(
    panel: 'BLOOD SUGAR PANEL',
    severity: _Severity.warning,
    title: 'Elevated Fasting Blood Glucose',
    value: '118\nmg/dL',
    normal: 'Normal: 70 - 100 mg/dL',
  ),
  _Finding(
    panel: 'BLOOD SUGAR PANEL',
    severity: _Severity.warning,
    title: 'Elevated Post-Prandial Glucose',
    value: '165\nmg/dL',
    normal: 'Normal: < 140 mg/dL',
  ),
  _Finding(
    panel: 'LIPID PROFILE',
    severity: _Severity.warning,
    title: 'Elevated LDL Cholesterol',
    value: '138\nmg/dL',
    normal: 'Normal: < 130 mg/dL',
  ),
  _Finding(
    panel: 'LIPID PROFILE',
    severity: _Severity.warning,
    title: 'Elevated Total Cholesterol',
    value: '212\nmg/dL',
    normal: 'Normal: < 200 mg/dL',
  ),
  _Finding(
    panel: 'LIPID PROFILE',
    severity: _Severity.warning,
    title: 'Elevated Triglycerides',
    value: '158\nmg/dL',
    normal: 'Normal: < 150 mg/dL',
  ),
  _Finding(
    panel: 'VITAMINS & MINERALS',
    severity: _Severity.warning,
    title: 'Vitamin D Insufficiency',
    value: '22 ng/mL',
    normal: 'Normal: 30 - 100 ng/mL',
  ),
  _Finding(
    panel: 'COMPLETE BLOOD COUNT',
    severity: _Severity.normal,
    title: 'All parameters within normal limits',
    value: 'Hb 13.4 g/dL',
    normal: 'Normal: Hb: 13.0 - 17.0 g/dL',
  ),
];

const _recommendations = <_Recommendation>[
  _Recommendation(
    priority: _Priority.high,
    title: 'Endocrinology Consultation',
    body:
        'Consult a physician or endocrinologist for a formal diagnosis and to discuss a management plan for the elevated HbA1c and blood glucose levels.',
  ),
  _Recommendation(
    priority: _Priority.high,
    title: 'Diet & Lifestyle',
    body:
        'Adopt a low-glycemic, fiber-rich diet, limit simple carbohydrates and saturated fats, and incorporate regular moderate-intensity physical activity.',
  ),
  _Recommendation(
    priority: _Priority.medium,
    title: 'Supplementation',
    body:
        'Discuss Vitamin D3 supplementation with a healthcare provider to correct the insufficiency.',
  ),
  _Recommendation(
    priority: _Priority.medium,
    title: 'Cardiovascular Health',
    body:
        'Monitor lipid levels and manage cardiovascular risk factors through lifestyle modifications and medical guidance.',
  ),
];

const _riskFactors = <String>[
  'Increased risk of cardiovascular disease due to concurrent dyslipidemia and elevated HbA1c',
  'Risk of microvascular and macrovascular complications if glycemic levels are not controlled',
  'Suboptimal bone health support due to Vitamin D insufficiency',
];

const _followUps = <String>[
  'Repeat HbA1c in 3 months',
  'Fasting Lipid Profile follow-up in 3 to 6 months',
  'Vitamin D (25-OH) re-test in 3 months',
];

// ─── Main Screen ─────────────────────────────────────────────────────────────

class AiHealthAnalysisScreen extends StatefulWidget {
  final int roundNumber;
  final bool isFailed;

  const AiHealthAnalysisScreen({
    super.key,
    this.roundNumber = 14,
    this.isFailed = false,
  });

  @override
  State<AiHealthAnalysisScreen> createState() => _AiHealthAnalysisScreenState();
}

class _AiHealthAnalysisScreenState extends State<AiHealthAnalysisScreen> {
  bool _refreshing = false;

  Future<void> _onRefresh() async {
    setState(() => _refreshing = true);
    await Future.delayed(const Duration(milliseconds: 1400));
    if (mounted) setState(() => _refreshing = false);
  }

  @override
  Widget build(BuildContext context) {
    final isFailed = widget.isFailed;
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            _AppBar(
              refreshing: _refreshing,
              onRefresh: _onRefresh,
              roundNumber: widget.roundNumber,
              isFailed: isFailed,
            ),
            const Divider(height: 1, thickness: 1, color: _line),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _onRefresh,
                color: _brand,
                child: isFailed
                    ? _FailedBody(roundNumber: widget.roundNumber)
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                        children: const [
                          _DateModelRow(),
                          SizedBox(height: 14),
                          _HealthScoreCard(),
                          SizedBox(height: 20),
                          _SectionHeader(
                            icon: Icons.article_outlined,
                            label: 'EXECUTIVE SUMMARY',
                          ),
                          SizedBox(height: 10),
                          _SummaryCard(),
                          SizedBox(height: 20),
                          _SectionHeader(
                            icon: Icons.show_chart,
                            label: 'KEY CLINICAL FINDINGS',
                            iconColor: _brand,
                          ),
                          SizedBox(height: 10),
                          _FindingsList(),
                          SizedBox(height: 20),
                          _SectionHeader(
                            icon: Icons.check_circle_outline,
                            label: 'ACTIONABLE RECOMMENDATIONS',
                            iconColor: Color(0xFF059669),
                          ),
                          SizedBox(height: 10),
                          _RecommendationsList(),
                          SizedBox(height: 20),
                          _SectionHeader(
                            icon: Icons.warning_amber_rounded,
                            label: 'IDENTIFIED RISK FACTORS',
                            iconColor: _warningFg,
                          ),
                          SizedBox(height: 10),
                          _RiskFactorsList(),
                          SizedBox(height: 20),
                          _SectionHeader(
                            icon: Icons.trending_up_rounded,
                            label: 'SUGGESTED FOLLOW-UP TESTS',
                            iconColor: _brand,
                          ),
                          SizedBox(height: 10),
                          _FollowUpList(),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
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
                  style: TextStyle(
                    color: _ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  'Round #$roundNumber · Rolling Context',
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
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
              child: const Icon(
                Icons.history_rounded,
                color: _brand,
                size: 18,
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: refreshing ? null : onRefresh,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: refreshing
                    ? _line
                    : const Color(0xFFF0EAFB),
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
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: _brand,
                          ),
                        )
                      : const Icon(
                          Icons.refresh_rounded,
                          size: 14,
                          color: _brand,
                        ),
                  const SizedBox(width: 5),
                  Text(
                    refreshing ? 'Refreshing' : 'Refresh',
                    style: const TextStyle(
                      color: _brand,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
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

// ─── Failed Body ──────────────────────────────────────────────────────────────

class _FailedBody extends StatelessWidget {
  final int roundNumber;
  const _FailedBody({required this.roundNumber});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final date =
        '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}';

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
                style: TextStyle(
                  color: Color(0xFFDC2626),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const Spacer(),
            Text(
              '$date · gemini-3.5-flash',
              style: const TextStyle(
                color: _muted,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Health Score Card — 0 / High Risk
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _line),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFECEC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFFDC2626).withValues(alpha: 0.35),
                    width: 1.5,
                  ),
                ),
                alignment: Alignment.center,
                child: const Text(
                  '0',
                  style: TextStyle(
                    color: Color(0xFFDC2626),
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'OVERALL HEALTH SCORE',
                      style: TextStyle(
                        color: _sectionLabel,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'High Risk / Critical',
                      style: TextStyle(
                        color: _ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Executive Summary
        const _SectionHeader(
          icon: Icons.article_outlined,
          label: 'EXECUTIVE SUMMARY',
        ),
        const SizedBox(height: 10),
        _EmptyCard(text: 'No summary provided.'),
        const SizedBox(height: 24),

        // Clinical Findings
        const _SectionHeader(
          icon: Icons.show_chart,
          label: 'KEY CLINICAL FINDINGS',
          iconColor: _brand,
        ),
        const SizedBox(height: 10),
        _EmptyCard(text: 'No specific abnormal findings highlighted.'),
        const SizedBox(height: 24),

        // Recommendations
        const _SectionHeader(
          icon: Icons.check_circle_outline,
          label: 'ACTIONABLE RECOMMENDATIONS',
          iconColor: Color(0xFF059669),
        ),
        const SizedBox(height: 10),
        _EmptyCard(text: 'No recommendations currently listed.'),
        const SizedBox(height: 24),

        // Risk Factors
        const _SectionHeader(
          icon: Icons.warning_amber_rounded,
          label: 'IDENTIFIED RISK FACTORS',
          iconColor: _warningFg,
        ),
        const SizedBox(height: 10),
        _EmptyCard(text: 'No elevated risk factors noted.'),
        const SizedBox(height: 16),

        // Error banner
        Container(
          padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
          decoration: BoxDecoration(
            color: const Color(0xFFFFECEC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFFDC2626).withValues(alpha: 0.3),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: Color(0xFFDC2626),
                size: 18,
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'This round failed to process the uploaded file. Try analyzing it again.',
                  style: TextStyle(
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
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 1),
          ),
        ],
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

// ─── Date & Model Row ─────────────────────────────────────────────────────────

class _DateModelRow extends StatelessWidget {
  const _DateModelRow();

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final date = '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}';
    return Row(
      children: [
        Text(
          '$date · gemini-3.5-flash',
          style: const TextStyle(
            color: _muted,
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

// ─── Health Score Card ────────────────────────────────────────────────────────

class _HealthScoreCard extends StatelessWidget {
  const _HealthScoreCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Score circle
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7E6),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFFDD797), width: 1.5),
            ),
            alignment: Alignment.center,
            child: const Text(
              '60',
              style: TextStyle(
                color: Color(0xFFD97706),
                fontSize: 28,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'OVERALL HEALTH SCORE',
                  style: TextStyle(
                    color: _sectionLabel,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Moderate Attention Needed',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.access_time_rounded,
                        size: 12, color: _muted),
                    const SizedBox(width: 4),
                    RichText(
                      text: const TextSpan(
                        style: TextStyle(
                          color: _muted,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                        children: [
                          TextSpan(text: 'Based on 14 rounds · '),
                          TextSpan(
                            text: 'view history',
                            style: TextStyle(
                              color: _brand,
                              fontWeight: FontWeight.w700,
                              decoration: TextDecoration.underline,
                              decorationColor: _brand,
                            ),
                          ),
                        ],
                      ),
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

// ─── Section Header ───────────────────────────────────────────────────────────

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

// ─── Executive Summary ────────────────────────────────────────────────────────

class _SummaryCard extends StatelessWidget {
  const _SummaryCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(
            color: _ink,
            fontSize: 13.5,
            height: 1.65,
            fontWeight: FontWeight.w500,
          ),
          children: [
            const TextSpan(
                text: 'The blood test report for Santosh Patidar confirms elevated HbA1c (6.9%) and blood glucose levels consistent with diabetes mellitus, alongside '),
            const TextSpan(
              text: 'mild dyslipidemia',
              style: TextStyle(fontStyle: FontStyle.italic),
            ),
            const TextSpan(
                text:
                    ' characterized by elevated total cholesterol, LDL, and triglycerides. Additionally, there is a mild '),
            TextSpan(
              text: 'Vitamin D insufficiency (22 ng/mL)',
              style: TextStyle(
                color: _warningFg,
                fontWeight: FontWeight.w700,
              ),
            ),
            const TextSpan(
                text:
                    ', while complete blood count, kidney, liver, calcium, and Vitamin B12 levels remain within normal limits.'),
          ],
        ),
      ),
    );
  }
}

// ─── Findings List ────────────────────────────────────────────────────────────

class _FindingsList extends StatelessWidget {
  const _FindingsList();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: _findings
          .map((f) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _FindingCard(finding: f),
              ))
          .toList(),
    );
  }
}

class _FindingCard extends StatelessWidget {
  final _Finding finding;
  const _FindingCard({required this.finding});

  @override
  Widget build(BuildContext context) {
    final (badgeBg, badgeFg, label) = switch (finding.severity) {
      _Severity.critical => (_criticalBg, _criticalFg, 'CRITICAL'),
      _Severity.warning => (_warningBg, _warningFg, 'WARNING'),
      _Severity.normal => (_normalBg, _normalFg, 'NORMAL'),
    };

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                finding.panel,
                style: const TextStyle(
                  color: _sectionLabel,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    color: badgeFg,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            finding.title,
            style: const TextStyle(
              color: _ink,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                finding.value.replaceAll('\n', ' '),
                style: const TextStyle(
                  color: _ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  finding.normal,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Recommendations List ─────────────────────────────────────────────────────

class _RecommendationsList extends StatelessWidget {
  const _RecommendationsList();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: _recommendations
          .map((r) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _RecommendationCard(rec: r),
              ))
          .toList(),
    );
  }
}

class _RecommendationCard extends StatelessWidget {
  final _Recommendation rec;
  const _RecommendationCard({required this.rec});

  @override
  Widget build(BuildContext context) {
    final (bg, label) = switch (rec.priority) {
      _Priority.high => (_highBg, 'HIGH'),
      _Priority.medium => (_mediumBg, 'MEDIUM'),
    };

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Priority badge
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.5,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  rec.title,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  rec.body,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 12.5,
                    height: 1.55,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Risk Factors ─────────────────────────────────────────────────────────────

class _RiskFactorsList extends StatelessWidget {
  const _RiskFactorsList();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: _riskFactors
          .map((r) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _RiskChip(text: r),
              ))
          .toList(),
    );
  }
}

class _RiskChip extends StatelessWidget {
  final String text;
  const _RiskChip({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: _riskBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _warningFg.withValues(alpha: 0.25)),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: _riskFg,
          fontSize: 13,
          fontWeight: FontWeight.w600,
          height: 1.5,
        ),
      ),
    );
  }
}

// ─── Follow-Up Tests ──────────────────────────────────────────────────────────

class _FollowUpList extends StatelessWidget {
  const _FollowUpList();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: _followUps
          .map((f) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _FollowUpChip(text: f),
              ))
          .toList(),
    );
  }
}

class _FollowUpChip extends StatelessWidget {
  final String text;
  const _FollowUpChip({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: _followBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _brand.withValues(alpha: 0.2)),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: _followFg,
          fontSize: 13,
          fontWeight: FontWeight.w600,
          height: 1.4,
        ),
      ),
    );
  }
}
