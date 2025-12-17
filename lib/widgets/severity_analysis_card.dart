import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../services/cv_severity_service.dart';
import '../theme/app_theme.dart';

/// ═══════════════════════════════════════════════════════════════════════════
/// 🎨 SEVERITY ANALYSIS CARD
/// Beautiful animated UI for displaying CV severity analysis results
/// ═══════════════════════════════════════════════════════════════════════════

class SeverityAnalysisCard extends StatefulWidget {
  final SeverityAnalysis analysis;
  final VoidCallback? onAcceptRecommendation;
  final bool isExpanded;

  const SeverityAnalysisCard({
    super.key,
    required this.analysis,
    this.onAcceptRecommendation,
    this.isExpanded = false,
  });

  @override
  State<SeverityAnalysisCard> createState() => _SeverityAnalysisCardState();
}

class _SeverityAnalysisCardState extends State<SeverityAnalysisCard>
    with TickerProviderStateMixin {
  late AnimationController _gaugeController;
  late AnimationController _pulseController;
  late Animation<double> _gaugeAnimation;
  late Animation<double> _pulseAnimation;
  bool _isExpanded = false;

  @override
  void initState() {
    super.initState();
    _isExpanded = widget.isExpanded;
    
    _gaugeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    
    _gaugeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _gaugeController, curve: Curves.easeOutBack),
    );
    
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    
    // Start animations
    _gaugeController.forward();
    
    // Pulse for high severity
    if (widget.analysis.severityScore >= 7) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _gaugeController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusXL),
        border: Border.all(
          color: Color(widget.analysis.recommendedPriority.color).withOpacity(0.3),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Color(widget.analysis.recommendedPriority.color).withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.radiusXL),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header with AI badge
            _buildHeader(),
            
            // Main content
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // Gauge and info row
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Severity gauge
                      _buildSeverityGauge(),
                      const SizedBox(width: 20),
                      
                      // Info column
                      Expanded(child: _buildInfoColumn()),
                    ],
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // Damage type chips
                  _buildDamageTypeChips(),
                  
                  // Expandable details
                  if (_isExpanded) ...[
                    const SizedBox(height: 16),
                    _buildExpandedDetails(),
                  ],
                  
                  const SizedBox(height: 12),
                  
                  // Action buttons
                  _buildActionButtons(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(widget.analysis.recommendedPriority.color).withOpacity(0.1),
            Color(widget.analysis.recommendedPriority.color).withOpacity(0.05),
          ],
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              gradient: AppTheme.primaryGradient,
              borderRadius: BorderRadius.circular(AppTheme.radiusFull),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.auto_awesome_rounded,
                  size: 14,
                  color: Colors.white,
                ),
                const SizedBox(width: 6),
                Text(
                  'AI Analysis',
                  style: AppTheme.labelSmall.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          // Confidence indicator
          Row(
            children: [
              Icon(
                Icons.verified_rounded,
                size: 14,
                color: AppTheme.textTertiary,
              ),
              const SizedBox(width: 4),
              Text(
                '${(widget.analysis.confidence * 100).toInt()}% ביטחון',
                style: AppTheme.labelSmall.copyWith(
                  color: AppTheme.textTertiary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSeverityGauge() {
    return AnimatedBuilder(
      animation: _gaugeAnimation,
      builder: (context, child) {
        return ScaleTransition(
          scale: widget.analysis.severityScore >= 7 
              ? _pulseAnimation 
              : const AlwaysStoppedAnimation(1.0),
          child: SizedBox(
            width: 100,
            height: 100,
            child: CustomPaint(
              painter: _SeverityGaugePainter(
                progress: _gaugeAnimation.value,
                severityScore: widget.analysis.severityScore,
                color: widget.analysis.severityColor,
              ),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      (_gaugeAnimation.value * widget.analysis.severityScore)
                          .toStringAsFixed(1),
                      style: AppTheme.displaySmall.copyWith(
                        color: widget.analysis.severityColor,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'מתוך 10',
                      style: AppTheme.labelSmall.copyWith(
                        color: AppTheme.textTertiary,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildInfoColumn() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Severity level
        Text(
          widget.analysis.severityLevel,
          style: AppTheme.headlineMedium.copyWith(
            color: widget.analysis.severityColor,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        
        // Summary
        Text(
          widget.analysis.summary,
          style: AppTheme.bodySmall.copyWith(
            color: AppTheme.textSecondary,
            height: 1.4,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 12),
        
        // Safety risk badge
        _buildSafetyRiskBadge(),
      ],
    );
  }

  Widget _buildSafetyRiskBadge() {
    final risk = widget.analysis.safetyRisk;
    final color = Color(risk.color);
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(AppTheme.radiusSM),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            risk.level >= 3 ? Icons.warning_rounded : 
            risk.level >= 2 ? Icons.info_rounded : 
            Icons.check_circle_rounded,
            size: 14,
            color: color,
          ),
          const SizedBox(width: 6),
          Text(
            risk.hebrewName,
            style: AppTheme.labelSmall.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDamageTypeChips() {
    final allTypes = [
      widget.analysis.primaryDamageType,
      ...widget.analysis.secondaryDamageTypes,
    ];
    
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: allTypes.map((type) {
          final isPrimary = type == widget.analysis.primaryDamageType;
          return Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isPrimary 
                    ? Color(type.color).withOpacity(0.15)
                    : AppTheme.surfaceElevated,
                borderRadius: BorderRadius.circular(AppTheme.radiusMD),
                border: isPrimary 
                    ? Border.all(color: Color(type.color).withOpacity(0.4))
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    type.icon,
                    size: 16,
                    color: Color(type.color),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    type.hebrewName,
                    style: AppTheme.labelSmall.copyWith(
                      color: isPrimary ? Color(type.color) : AppTheme.textSecondary,
                      fontWeight: isPrimary ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildExpandedDetails() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Divider
        Container(
          height: 1,
          color: AppTheme.border,
        ),
        const SizedBox(height: 16),
        
        // Detected indicators
        if (widget.analysis.indicators.isNotEmpty) ...[
          Text(
            'זוהו בתמונה:',
            style: AppTheme.labelMedium.copyWith(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          ...widget.analysis.indicators.take(5).map((indicator) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: indicator.relatedDamageType != null
                          ? Color(indicator.relatedDamageType!.color)
                          : AppTheme.textTertiary,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      indicator.hebrewLabel,
                      style: AppTheme.bodySmall.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                  // Confidence bar
                  SizedBox(
                    width: 60,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(2),
                      child: LinearProgressIndicator(
                        value: indicator.confidence,
                        backgroundColor: AppTheme.border,
                        valueColor: AlwaysStoppedAnimation(
                          indicator.relatedDamageType != null
                              ? Color(indicator.relatedDamageType!.color)
                              : AppTheme.primary,
                        ),
                        minHeight: 4,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${(indicator.confidence * 100).toInt()}%',
                    style: AppTheme.labelSmall.copyWith(
                      color: AppTheme.textTertiary,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
        
        // Recommendations
        if (widget.analysis.recommendations.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            'המלצות:',
            style: AppTheme.labelMedium.copyWith(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          ...widget.analysis.recommendations.map((rec) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.lightbulb_outline_rounded,
                    size: 14,
                    color: AppTheme.accent,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      rec,
                      style: AppTheme.bodySmall.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        // Expand/collapse button
        Expanded(
          child: TextButton.icon(
            onPressed: () => setState(() => _isExpanded = !_isExpanded),
            icon: Icon(
              _isExpanded ? Icons.expand_less_rounded : Icons.expand_more_rounded,
              size: 18,
            ),
            label: Text(_isExpanded ? 'פחות פרטים' : 'עוד פרטים'),
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.textSecondary,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
        
        const SizedBox(width: 12),
        
        // Auto-selected priority indicator
        Expanded(
          flex: 2,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            decoration: BoxDecoration(
              color: Color(widget.analysis.recommendedPriority.color),
              borderRadius: BorderRadius.circular(AppTheme.radiusMD),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.check_circle_rounded, size: 18, color: Colors.white),
                const SizedBox(width: 8),
                Text(
                  'דחיפות: ${widget.analysis.recommendedPriority.hebrewName}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Custom painter for the severity gauge
class _SeverityGaugePainter extends CustomPainter {
  final double progress;
  final double severityScore;
  final Color color;

  _SeverityGaugePainter({
    required this.progress,
    required this.severityScore,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 8;
    
    // Background arc
    final bgPaint = Paint()
      ..color = AppTheme.border
      ..strokeWidth = 8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      math.pi * 0.75,
      math.pi * 1.5,
      false,
      bgPaint,
    );
    
    // Progress arc
    final progressPaint = Paint()
      ..shader = SweepGradient(
        startAngle: math.pi * 0.75,
        endAngle: math.pi * 2.25,
        colors: [
          const Color(0xFF18B5A4), // Green
          const Color(0xFFE5A83B), // Yellow
          const Color(0xFFE15A5A), // Red
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..strokeWidth = 8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    
    final sweepAngle = (math.pi * 1.5) * (severityScore / 10) * progress;
    
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      math.pi * 0.75,
      sweepAngle,
      false,
      progressPaint,
    );
    
    // Indicator dot
    if (progress > 0) {
      final angle = math.pi * 0.75 + sweepAngle;
      final dotX = center.dx + radius * math.cos(angle);
      final dotY = center.dy + radius * math.sin(angle);
      
      canvas.drawCircle(
        Offset(dotX, dotY),
        6,
        Paint()..color = color,
      );
      
      canvas.drawCircle(
        Offset(dotX, dotY),
        3,
        Paint()..color = Colors.white,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SeverityGaugePainter oldDelegate) {
    return oldDelegate.progress != progress ||
           oldDelegate.severityScore != severityScore;
  }
}

/// Loading state widget
class SeverityAnalysisLoading extends StatefulWidget {
  const SeverityAnalysisLoading({super.key});

  @override
  State<SeverityAnalysisLoading> createState() => _SeverityAnalysisLoadingState();
}

class _SeverityAnalysisLoadingState extends State<SeverityAnalysisLoading>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusXL),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          // Animated AI icon
          AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return Transform.rotate(
                angle: _controller.value * 2 * math.pi,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: AppTheme.primaryGradient,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.auto_awesome_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 16),
          
          // Loading text
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'מנתח תמונה...',
                  style: AppTheme.headlineSmall.copyWith(
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'מזהה סוג נזק וחומרה באמצעות AI',
                  style: AppTheme.bodySmall.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    backgroundColor: AppTheme.border,
                    valueColor: const AlwaysStoppedAnimation(AppTheme.primary),
                    minHeight: 4,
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
