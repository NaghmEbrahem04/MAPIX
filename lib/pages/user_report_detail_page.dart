import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:geocoding/geocoding.dart';
import '../theme/app_theme.dart';
import 'package:timeago/timeago.dart' as timeago;

class UserReportDetailPage extends StatefulWidget {
  final Map<String, dynamic> report;

  const UserReportDetailPage({super.key, required this.report});

  @override
  State<UserReportDetailPage> createState() => _UserReportDetailPageState();
}

class _UserReportDetailPageState extends State<UserReportDetailPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  String? _address;

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _loadAddress();
    timeago.setLocaleMessages('he', timeago.HeMessages());
  }

  void _initAnimations() {
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
    _animationController.forward();
  }

  Future<void> _loadAddress() async {
    final lat = widget.report['latitude'];
    final lng = widget.report['longitude'];

    if (lat != null && lng != null) {
      try {
        final placemarks = await placemarkFromCoordinates(
          lat.toDouble(),
          lng.toDouble(),
        );
        if (placemarks.isNotEmpty) {
          final place = placemarks.first;
          setState(() {
            _address =
                "${place.street ?? ''}, ${place.locality ?? ''}, ${place.country ?? ''}";
          });
        }
      } catch (e) {
        setState(() => _address = 'לא ניתן לטעון כתובת');
      }
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _openGoogleMaps() async {
    final lat = widget.report['latitude'];
    final lng = widget.report['longitude'];
    if (lat == null || lng == null) return;

    final url =
        'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng';
    final uri = Uri.parse(url);

    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      _showError('לא ניתן לפתוח את Google Maps');
    }
  }

  Future<void> _openWaze() async {
    final lat = widget.report['latitude'];
    final lng = widget.report['longitude'];
    if (lat == null || lng == null) return;

    final url = 'https://waze.com/ul?ll=$lat,$lng&navigate=yes';
    final uri = Uri.parse(url);

    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      _showError('לא ניתן לפתוח את Waze');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusMD),
        ),
      ),
    );
  }

  void _showNavigationSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),

            // Title
            Text(
              'נווט למיקום',
              style: AppTheme.headlineMedium.copyWith(
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _address ?? 'טוען כתובת...',
              style: AppTheme.bodyMedium.copyWith(
                color: AppTheme.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 28),

            // Navigation Buttons
            Row(
              children: [
                // Google Maps Button
                Expanded(
                  child: _buildNavButton(
                    onTap: () {
                      Navigator.pop(context);
                      _openGoogleMaps();
                    },
                    icon: _buildGoogleMapsIcon(),
                    label: 'Google Maps',
                    color: const Color(0xFF4285F4),
                    bgColor: const Color(0xFFE8F1FF),
                  ),
                ),
                const SizedBox(width: 16),
                // Waze Button
                Expanded(
                  child: _buildNavButton(
                    onTap: () {
                      Navigator.pop(context);
                      _openWaze();
                    },
                    icon: _buildWazeIcon(),
                    label: 'Waze',
                    color: const Color(0xFF33CCFF),
                    bgColor: const Color(0xFFE5F9FF),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Cancel Button
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'ביטול',
                style: AppTheme.labelLarge.copyWith(
                  color: AppTheme.textSecondary,
                ),
              ),
            ),

            SizedBox(height: MediaQuery.of(context).padding.bottom),
          ],
        ),
      ),
    );
  }

  Widget _buildNavButton({
    required VoidCallback onTap,
    required Widget icon,
    required String label,
    required Color color,
    required Color bgColor,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.15),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            icon,
            const SizedBox(height: 16),
            Text(
              label,
              style: AppTheme.labelLarge.copyWith(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 15,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGoogleMapsIcon() {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4285F4).withOpacity(0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFE8F5E9), Color(0xFFE3F2FD)],
                ),
              ),
            ),
            Center(
              child: SizedBox(
                width: 40,
                height: 40,
                child: CustomPaint(
                  painter: _GoogleMapsLogoPainter(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWazeIcon() {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF33CCFF), Color(0xFF00B4E6)],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF33CCFF).withOpacity(0.4),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Center(
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Center(
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: const Color(0xFF33CCFF),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.navigation_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final status = widget.report['status'] ?? 'pending';
    final statusInfo = _getStatusInfo(status);
    final imageUrl = widget.report['image_url'];
    final createdAt = DateTime.tryParse(widget.report['created_at'] ?? '');
    final timeAgoStr = createdAt != null
        ? timeago.format(createdAt, locale: 'he')
        : 'לא ידוע';

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // Hero Image App Bar
            SliverAppBar(
              expandedHeight: imageUrl != null ? 300 : 150,
              pinned: true,
              backgroundColor: AppTheme.primary,
              leading: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  margin: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
              flexibleSpace: FlexibleSpaceBar(
                background: imageUrl != null
                    ? Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.network(
                            imageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              decoration: const BoxDecoration(
                                gradient: AppTheme.primaryGradient,
                              ),
                              child: const Icon(
                                Icons.image_not_supported_rounded,
                                color: Colors.white54,
                                size: 64,
                              ),
                            ),
                          ),
                          // Gradient overlay
                          Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  Colors.black.withOpacity(0.7),
                                ],
                              ),
                            ),
                          ),
                        ],
                      )
                    : Container(
                        decoration: const BoxDecoration(
                          gradient: AppTheme.primaryGradient,
                        ),
                        child: Center(
                          child: Icon(
                            Icons.description_rounded,
                            color: Colors.white.withOpacity(0.5),
                            size: 64,
                          ),
                        ),
                      ),
              ),
            ),

            // Content
            SliverToBoxAdapter(
              child: Transform.translate(
                offset: const Offset(0, -24),
                child: Container(
                  decoration: const BoxDecoration(
                    color: AppTheme.background,
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(24)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Status Badge & Time
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                color: statusInfo['bgColor'],
                                borderRadius:
                                    BorderRadius.circular(AppTheme.radiusFull),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    statusInfo['icon'],
                                    color: statusInfo['color'],
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    statusInfo['label'],
                                    style: AppTheme.labelMedium.copyWith(
                                      color: statusInfo['color'],
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Spacer(),
                            Icon(
                              Icons.access_time_rounded,
                              size: 16,
                              color: AppTheme.textTertiary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              timeAgoStr,
                              style: AppTheme.bodySmall.copyWith(
                                color: AppTheme.textTertiary,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 20),

                        // Category
                        _buildInfoCard(
                          title: 'קטגוריה',
                          icon: Icons.category_rounded,
                          iconColor: AppTheme.primary,
                          child: Text(
                            widget.report['category'] ?? 'כללי',
                            style: AppTheme.bodyLarge.copyWith(
                              color: AppTheme.textPrimary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Description
                        _buildInfoCard(
                          title: 'תיאור הדיווח',
                          icon: Icons.description_rounded,
                          iconColor: AppTheme.info,
                          child: Text(
                            widget.report['description'] ?? 'ללא תיאור',
                            style: AppTheme.bodyMedium.copyWith(
                              color: AppTheme.textPrimary,
                              height: 1.5,
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Location Card
                        _buildInfoCard(
                          title: 'מיקום',
                          icon: Icons.location_on_rounded,
                          iconColor: AppTheme.error,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _address ?? 'טוען כתובת...',
                                style: AppTheme.bodyMedium.copyWith(
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 16),
                              // Navigate Button
                              GestureDetector(
                                onTap: _showNavigationSheet,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 14, horizontal: 20),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFF4285F4),
                                        Color(0xFF33CCFF),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(
                                        AppTheme.radiusFull),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFF4285F4)
                                            .withOpacity(0.3),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(
                                        Icons.navigation_rounded,
                                        color: Colors.white,
                                        size: 20,
                                      ),
                                      const SizedBox(width: 10),
                                      Text(
                                        'נווט למיקום',
                                        style: AppTheme.labelLarge.copyWith(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Timeline
                        _buildStatusTimeline(status),

                        const SizedBox(height: 100),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard({
    required String title,
    required IconData icon,
    required Color iconColor,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusXL),
        boxShadow: AppTheme.shadowXS,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: AppTheme.labelMedium.copyWith(
                  color: AppTheme.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _buildStatusTimeline(String currentStatus) {
    final statuses = [
      {
        'id': 'pending',
        'label': 'הדיווח נשלח',
        'icon': Icons.send_rounded,
      },
      {
        'id': 'in_progress',
        'label': 'בטיפול',
        'icon': Icons.engineering_rounded,
      },
      {
        'id': 'completed',
        'label': 'טופל',
        'icon': Icons.check_circle_rounded,
      },
    ];

    int currentIndex = statuses.indexWhere((s) => s['id'] == currentStatus);
    if (currentIndex == -1) currentIndex = 0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusXL),
        boxShadow: AppTheme.shadowXS,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.primarySoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.timeline_rounded,
                  color: AppTheme.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'סטטוס הטיפול',
                style: AppTheme.labelMedium.copyWith(
                  color: AppTheme.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          ...statuses.asMap().entries.map((entry) {
            final index = entry.key;
            final status = entry.value;
            final isCompleted = index <= currentIndex;
            final isCurrent = index == currentIndex;
            final isLast = index == statuses.length - 1;

            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Timeline indicator
                Column(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: isCompleted
                            ? AppTheme.primary
                            : AppTheme.surfaceElevated,
                        shape: BoxShape.circle,
                        border: isCurrent
                            ? Border.all(color: AppTheme.primary, width: 3)
                            : null,
                        boxShadow: isCurrent
                            ? [
                                BoxShadow(
                                  color: AppTheme.primary.withOpacity(0.3),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ]
                            : null,
                      ),
                      child: Icon(
                        status['icon'] as IconData,
                        color: isCompleted
                            ? Colors.white
                            : AppTheme.textTertiary,
                        size: 20,
                      ),
                    ),
                    if (!isLast)
                      Container(
                        width: 3,
                        height: 40,
                        color: isCompleted
                            ? AppTheme.primary
                            : AppTheme.border,
                      ),
                  ],
                ),
                const SizedBox(width: 16),
                // Label
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        status['label'] as String,
                        style: AppTheme.labelLarge.copyWith(
                          color: isCompleted
                              ? AppTheme.textPrimary
                              : AppTheme.textTertiary,
                          fontWeight:
                              isCurrent ? FontWeight.w600 : FontWeight.w500,
                        ),
                      ),
                      if (isCurrent)
                        Text(
                          'סטטוס נוכחי',
                          style: AppTheme.labelSmall.copyWith(
                            color: AppTheme.primary,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }

  Map<String, dynamic> _getStatusInfo(String status) {
    switch (status) {
      case 'pending':
        return {
          'label': 'ממתין לטיפול',
          'icon': Icons.schedule_rounded,
          'color': AppTheme.warning,
          'bgColor': AppTheme.warningSoft,
        };
      case 'in_progress':
        return {
          'label': 'בטיפול',
          'icon': Icons.autorenew_rounded,
          'color': AppTheme.info,
          'bgColor': AppTheme.infoSoft,
        };
      case 'completed':
        return {
          'label': 'טופל',
          'icon': Icons.check_circle_rounded,
          'color': AppTheme.success,
          'bgColor': AppTheme.successSoft,
        };
      case 'blocked':
        return {
          'label': 'נחסם',
          'icon': Icons.block_rounded,
          'color': AppTheme.error,
          'bgColor': AppTheme.errorSoft,
        };
      default:
        return {
          'label': 'לא ידוע',
          'icon': Icons.help_outline_rounded,
          'color': AppTheme.textTertiary,
          'bgColor': AppTheme.surfaceElevated,
        };
    }
  }
}

// Google Maps Logo Painter
class _GoogleMapsLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // Red pin background
    final redPaint = Paint()
      ..color = const Color(0xFFEA4335)
      ..style = PaintingStyle.fill;

    // Blue part
    final bluePaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.fill;

    // Draw simplified Google Maps pin
    final path = Path();

    // Main pin shape
    path.moveTo(w * 0.5, h * 0.95);
    path.quadraticBezierTo(w * 0.1, h * 0.5, w * 0.5, h * 0.05);
    path.quadraticBezierTo(w * 0.9, h * 0.5, w * 0.5, h * 0.95);
    path.close();

    // Draw colored segments
    canvas.drawPath(path, redPaint);

    // Inner circle (white)
    final whitePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    canvas.drawCircle(
      Offset(w * 0.5, h * 0.35),
      w * 0.18,
      whitePaint,
    );

    // Blue dot in center
    canvas.drawCircle(
      Offset(w * 0.5, h * 0.35),
      w * 0.1,
      bluePaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

