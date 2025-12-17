import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../theme/app_theme.dart';
import '../services/smart_report_service.dart';

/// Advanced Analytics Dashboard
/// Displays data visualizations, trends, and AI-powered insights
class AnalyticsPage extends StatefulWidget {
  const AnalyticsPage({super.key});

  @override
  State<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends State<AnalyticsPage>
    with SingleTickerProviderStateMixin {
  final SmartReportService _smartService = SmartReportService();
  
  Map<String, dynamic> _analytics = {};
  List<int> _weeklyPrediction = [];
  List<Map<String, dynamic>> _hotspots = [];
  bool _isLoading = true;
  
  late AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _loadAnalytics();
  }

  Future<void> _loadAnalytics() async {
    final analytics = await _smartService.getAnalytics();
    final prediction = await _smartService.predictWeeklyTrend();
    final hotspots = await _smartService.findHotspots();
    
    if (mounted) {
      setState(() {
        _analytics = analytics;
        _weeklyPrediction = prediction;
        _hotspots = hotspots;
        _isLoading = false;
      });
      _animController.forward();
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.light,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
          : CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                _buildAppBar(),
                SliverPadding(
                  padding: const EdgeInsets.all(20),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      // Key Metrics
                      _buildKeyMetrics(),
                      const SizedBox(height: 24),
                      
                      // Status Distribution Chart
                      _buildSectionTitle('התפלגות סטטוס', Icons.pie_chart_rounded),
                      const SizedBox(height: 16),
                      _buildStatusPieChart(),
                      const SizedBox(height: 28),
                      
                      // Priority Bar Chart
                      _buildSectionTitle('דיווחים לפי דחיפות', Icons.bar_chart_rounded),
                      const SizedBox(height: 16),
                      _buildPriorityBarChart(),
                      const SizedBox(height: 28),
                      
                      // Category Distribution
                      _buildSectionTitle('קטגוריות (AI Classification)', Icons.category_rounded),
                      const SizedBox(height: 16),
                      _buildCategoryChart(),
                      const SizedBox(height: 28),
                      
                      // Weekly Prediction
                      _buildSectionTitle('תחזית שבועית (Predictive Analytics)', Icons.insights_rounded),
                      const SizedBox(height: 16),
                      _buildWeeklyPredictionChart(),
                      const SizedBox(height: 28),
                      
                      // Hourly Distribution
                      _buildSectionTitle('פעילות לפי שעות', Icons.schedule_rounded),
                      const SizedBox(height: 16),
                      _buildHourlyChart(),
                      const SizedBox(height: 28),
                      
                      // Hotspots
                      _buildSectionTitle('נקודות חמות (Clustering)', Icons.whatshot_rounded),
                      const SizedBox(height: 16),
                      _buildHotspotsCard(),
                      const SizedBox(height: 28),
                      
                      // Insights
                      _buildSectionTitle('תובנות AI', Icons.lightbulb_rounded),
                      const SizedBox(height: 16),
                      _buildInsightsCard(),
                      
                      const SizedBox(height: 40),
                    ]),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 100,
      pinned: true,
      backgroundColor: AppTheme.light,
      leading: IconButton(
        icon: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: AppTheme.softShadow,
          ),
          child: const Icon(Icons.arrow_back_rounded, color: AppTheme.textDark, size: 20),
        ),
        onPressed: () => Navigator.pop(context),
      ),
      flexibleSpace: FlexibleSpaceBar(
        title: Text(
          'Analytics Dashboard',
          style: AppTheme.headlineSmall.copyWith(color: AppTheme.textDark),
        ),
        centerTitle: true,
      ),
    );
  }

  Widget _buildKeyMetrics() {
    final total = _analytics['totalReports'] ?? 0;
    final resolutionRate = (_analytics['resolutionRate'] ?? 0).toStringAsFixed(1);
    final avgDays = (_analytics['avgResolutionDays'] ?? 0).toStringAsFixed(1);
    final peakHour = _analytics['peakHour'] ?? 0;
    
    return Row(
      children: [
        Expanded(child: _buildMetricCard('סה״כ דיווחים', '$total', Icons.description_rounded, AppTheme.primary)),
        const SizedBox(width: 12),
        Expanded(child: _buildMetricCard('שיעור פתרון', '$resolutionRate%', Icons.check_circle_rounded, Colors.green)),
        const SizedBox(width: 12),
        Expanded(child: _buildMetricCard('זמן ממוצע', '$avgDays ימים', Icons.timer_rounded, Colors.orange)),
        const SizedBox(width: 12),
        Expanded(child: _buildMetricCard('שעת שיא', '$peakHour:00', Icons.trending_up_rounded, Colors.purple)),
      ],
    );
  }

  Widget _buildMetricCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTheme.softShadow,
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: AppTheme.headlineSmall.copyWith(
              color: AppTheme.textDark,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: AppTheme.labelSmall.copyWith(color: AppTheme.textMedium),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppTheme.primarySoft,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: AppTheme.primary, size: 20),
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: AppTheme.headlineSmall.copyWith(
            color: AppTheme.textDark,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildStatusPieChart() {
    final statusData = _analytics['statusDistribution'] as Map<String, int>? ?? {};
    if (statusData.isEmpty) {
      return _buildEmptyState();
    }
    
    final colors = {
      'pending': Colors.orange,
      'in_progress': Colors.blue,
      'completed': Colors.green,
      'blocked': Colors.red,
    };
    
    final sections = statusData.entries.map((e) {
      return PieChartSectionData(
        value: e.value.toDouble(),
        title: '${e.value}',
        color: colors[e.key] ?? Colors.grey,
        radius: 60,
        titleStyle: AppTheme.labelMedium.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
      );
    }).toList();

    return Container(
      height: 200,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.softShadow,
      ),
      child: Row(
        children: [
          Expanded(
            child: PieChart(
              PieChartData(
                sections: sections,
                sectionsSpace: 2,
                centerSpaceRadius: 40,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: statusData.entries.map((e) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: colors[e.key] ?? Colors.grey,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _translateStatus(e.key),
                      style: AppTheme.bodySmall.copyWith(color: AppTheme.textMedium),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  String _translateStatus(String status) {
    switch (status) {
      case 'pending': return 'ממתין';
      case 'in_progress': return 'בטיפול';
      case 'completed': return 'הושלם';
      case 'blocked': return 'חסום';
      default: return status;
    }
  }

  Widget _buildPriorityBarChart() {
    final priorityData = _analytics['priorityDistribution'] as Map<String, int>? ?? {};
    if (priorityData.isEmpty) {
      return _buildEmptyState();
    }
    
    final colors = {'High': Colors.red, 'Medium': Colors.orange, 'Low': Colors.green};
    final labels = {'High': 'גבוה', 'Medium': 'בינוני', 'Low': 'נמוך'};
    
    return Container(
      height: 200,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.softShadow,
      ),
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: (priorityData.values.isEmpty ? 10 : priorityData.values.reduce((a, b) => a > b ? a : b) * 1.2),
          barTouchData: BarTouchData(enabled: true),
          titlesData: FlTitlesData(
            show: true,
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  final keys = ['High', 'Medium', 'Low'];
                  if (value.toInt() < keys.length) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        labels[keys[value.toInt()]] ?? '',
                        style: AppTheme.labelSmall.copyWith(color: AppTheme.textMedium),
                      ),
                    );
                  }
                  return const SizedBox();
                },
              ),
            ),
            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          borderData: FlBorderData(show: false),
          gridData: const FlGridData(show: false),
          barGroups: ['High', 'Medium', 'Low'].asMap().entries.map((e) {
            final count = priorityData[e.value] ?? 0;
            return BarChartGroupData(
              x: e.key,
              barRods: [
                BarChartRodData(
                  toY: count.toDouble(),
                  color: colors[e.value],
                  width: 40,
                  borderRadius: BorderRadius.circular(8),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildCategoryChart() {
    final categoryData = _analytics['categoryDistribution'] as Map<String, int>? ?? {};
    if (categoryData.isEmpty) {
      return _buildEmptyState();
    }
    
    final sortedEntries = categoryData.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.softShadow,
      ),
      child: Column(
        children: sortedEntries.take(5).map((e) {
          final maxVal = sortedEntries.first.value;
          final percent = maxVal > 0 ? e.value / maxVal : 0.0;
          
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _translateCategory(e.key),
                      style: AppTheme.bodyMedium.copyWith(color: AppTheme.textDark),
                    ),
                    Text(
                      '${e.value}',
                      style: AppTheme.labelMedium.copyWith(color: AppTheme.primary),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: percent,
                    backgroundColor: AppTheme.lightElevated,
                    valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primary),
                    minHeight: 8,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  String _translateCategory(String category) {
    final translations = {
      'infrastructure': 'תשתיות',
      'lighting': 'תאורה',
      'sanitation': 'ניקיון',
      'greenery': 'גינון',
      'safety': 'בטיחות',
      'accessibility': 'נגישות',
      'noise': 'רעש',
      'water': 'מים/ביוב',
      'general': 'כללי',
    };
    return translations[category] ?? category;
  }

  Widget _buildWeeklyPredictionChart() {
    if (_weeklyPrediction.isEmpty) {
      return _buildEmptyState();
    }
    
    final days = ['א', 'ב', 'ג', 'ד', 'ה', 'ו', 'ש'];
    
    return Container(
      height: 200,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.softShadow,
      ),
      child: LineChart(
        LineChartData(
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: 2,
            getDrawingHorizontalLine: (value) {
              return FlLine(
                color: AppTheme.lightDivider,
                strokeWidth: 1,
              );
            },
          ),
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  if (value.toInt() < days.length) {
                    return Text(
                      days[value.toInt()],
                      style: AppTheme.labelSmall.copyWith(color: AppTheme.textMedium),
                    );
                  }
                  return const SizedBox();
                },
              ),
            ),
            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          borderData: FlBorderData(show: false),
          lineBarsData: [
            LineChartBarData(
              spots: _weeklyPrediction.asMap().entries.map((e) {
                return FlSpot(e.key.toDouble(), e.value.toDouble());
              }).toList(),
              isCurved: true,
              color: AppTheme.primary,
              barWidth: 3,
              isStrokeCapRound: true,
              dotData: FlDotData(
                show: true,
                getDotPainter: (spot, percent, barData, index) {
                  return FlDotCirclePainter(
                    radius: 5,
                    color: AppTheme.primary,
                    strokeWidth: 2,
                    strokeColor: Colors.white,
                  );
                },
              ),
              belowBarData: BarAreaData(
                show: true,
                color: AppTheme.primary.withOpacity(0.1),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHourlyChart() {
    final hourlyData = _analytics['hourlyCounts'] as List<dynamic>? ?? [];
    if (hourlyData.isEmpty) {
      return _buildEmptyState();
    }
    
    return Container(
      height: 160,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.softShadow,
      ),
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: (hourlyData.reduce((a, b) => (a as int) > (b as int) ? a : b) as int).toDouble() * 1.2,
          barTouchData: BarTouchData(enabled: true),
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  if (value.toInt() % 4 == 0) {
                    return Text(
                      '${value.toInt()}',
                      style: AppTheme.labelSmall.copyWith(color: AppTheme.textLight, fontSize: 9),
                    );
                  }
                  return const SizedBox();
                },
              ),
            ),
            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          borderData: FlBorderData(show: false),
          gridData: const FlGridData(show: false),
          barGroups: hourlyData.asMap().entries.map((e) {
            return BarChartGroupData(
              x: e.key,
              barRods: [
                BarChartRodData(
                  toY: (e.value as int).toDouble(),
                  color: AppTheme.primary.withOpacity(0.7),
                  width: 8,
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildHotspotsCard() {
    if (_hotspots.isEmpty) {
      return _buildEmptyState(message: 'לא זוהו נקודות חמות');
    }
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.softShadow,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.info_outline, color: AppTheme.primary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'זוהו ${_hotspots.length} נקודות עם ריכוז גבוה של דיווחים',
                  style: AppTheme.bodyMedium.copyWith(color: AppTheme.textMedium),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ..._hotspots.take(3).map((h) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(h['intensity'] as double),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: Text(
                        '${h['count']}',
                        style: AppTheme.labelLarge.copyWith(color: Colors.white),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '${(h['latitude'] as double).toStringAsFixed(4)}, ${(h['longitude'] as double).toStringAsFixed(4)}',
                      style: AppTheme.bodySmall.copyWith(color: AppTheme.textDark),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildInsightsCard() {
    final total = _analytics['totalReports'] ?? 0;
    final peakHour = _analytics['peakHour'] ?? 12;
    final resolutionRate = (_analytics['resolutionRate'] ?? 0).toStringAsFixed(0);
    
    final insights = [
      '📊 סה״כ נאספו $total דיווחים במערכת',
      '⏰ שעת השיא לדיווחים היא $peakHour:00',
      '✅ $resolutionRate% מהדיווחים נפתרו',
      '🔥 ${_hotspots.length} נקודות חמות זוהו',
      '📈 צפי ל-${_weeklyPrediction.isEmpty ? 0 : _weeklyPrediction.reduce((a, b) => a + b)} דיווחים השבוע',
    ];
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppTheme.primaryGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.coloredShadow(AppTheme.primary),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: insights.map((insight) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(
              insight,
              style: AppTheme.bodyMedium.copyWith(color: Colors.white),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildEmptyState({String message = 'אין נתונים להצגה'}) {
    return Container(
      height: 120,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.softShadow,
      ),
      child: Center(
        child: Text(
          message,
          style: AppTheme.bodyMedium.copyWith(color: AppTheme.textLight),
        ),
      ),
    );
  }
}
