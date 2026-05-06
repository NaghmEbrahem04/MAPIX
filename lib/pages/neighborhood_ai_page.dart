import 'package:flutter/material.dart';

import '../services/neighborhood_ai_service.dart';
import '../theme/app_theme.dart';

class NeighborhoodAIPage extends StatefulWidget {
  const NeighborhoodAIPage({super.key});

  @override
  State<NeighborhoodAIPage> createState() => _NeighborhoodAIPageState();
}

class _NeighborhoodAIPageState extends State<NeighborhoodAIPage> {
  final NeighborhoodAIService _service = NeighborhoodAIService();
  bool _isLoading = true;
  NeighborhoodInsights? _insights;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    try {
      final data = await _service.buildInsights();
      if (!mounted) return;
      setState(() {
        _insights = data;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('שגיאה בטעינת תובנות AI')),
      );
    }
  }

  Color _riskColor(double score) {
    if (score >= 75) return AppTheme.error;
    if (score >= 55) return AppTheme.warning;
    if (score >= 35) return AppTheme.info;
    return AppTheme.success;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('AI שכונתי חכם'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  _buildHero(),
                  const SizedBox(height: 14),
                  _buildForecast(),
                  const SizedBox(height: 14),
                  _buildZones(),
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }

  Widget _buildHero() {
    final summary = _insights?.summary ?? 'אין נתונים זמינים כרגע.';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppTheme.heroGradient,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.insights_rounded, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Digital Twin - Resident View',
                  style: AppTheme.headlineSmall.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  summary,
                  style: AppTheme.bodySmall.copyWith(color: Colors.white.withOpacity(0.92)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildForecast() {
    final forecast = _insights?.weeklyForecast ?? const [0, 0, 0, 0, 0, 0, 0];
    final maxVal = forecast.isEmpty ? 1 : forecast.reduce((a, b) => a > b ? a : b).clamp(1, 999);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'תחזית עומס 7 ימים',
            style: AppTheme.headlineSmall.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(forecast.length, (i) {
              final v = forecast[i];
              final h = 20 + (80 * (v / maxVal));
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Column(
                    children: [
                      Container(
                        height: h.toDouble(),
                        decoration: BoxDecoration(
                          gradient: AppTheme.primaryGradient,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text('$v', style: AppTheme.labelSmall),
                    ],
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildZones() {
    final zones = _insights?.topZones ?? const <NeighborhoodRiskZone>[];
    if (zones.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.border),
        ),
        child: Center(
          child: Text(
            'אין אזורים לניתוח כרגע',
            style: AppTheme.bodyMedium.copyWith(color: AppTheme.textTertiary),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Top אזורי סיכון',
          style: AppTheme.headlineSmall.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        ...zones.map((z) {
          final c = _riskColor(z.riskScore);
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'אזור ${z.zoneKey}',
                        style: AppTheme.titleMedium.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: c.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${z.riskScore.toStringAsFixed(0)}%',
                        style: AppTheme.labelMedium.copyWith(color: c, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'רמה: ${z.riskLevel} • פתוחים: ${z.openReports}/${z.totalReports} • דחופים: ${z.highPriorityCount}',
                  style: AppTheme.bodySmall.copyWith(color: AppTheme.textTertiary),
                ),
                const SizedBox(height: 6),
                Text(
                  z.recommendation,
                  style: AppTheme.bodySmall.copyWith(color: AppTheme.textSecondary),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

