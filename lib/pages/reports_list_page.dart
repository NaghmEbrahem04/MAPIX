import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:geocoding/geocoding.dart';
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_theme.dart';
import '../widgets/premium_components.dart';
import '../services/ai_category_service.dart';

class ReportsListPage extends StatefulWidget {
  const ReportsListPage({super.key});

  @override
  State<ReportsListPage> createState() => _ReportsListPageState();
}

class _ReportsListPageState extends State<ReportsListPage>
    with SingleTickerProviderStateMixin {
  final SupabaseClient supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _reports = [];
  List<Map<String, dynamic>> _filteredReports = [];
  bool _loading = true;
  bool _hasError = false;
  String? _errorMessage;
  String? _filterStatus;
  String? _filterCategory;
  
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  final List<String> statuses = ["pending", "in_progress", "completed", "blocked"];
  
  // Category colors for admin view
  static const Color _wazeColor = Color(0xFF33CCFF);
  static const Color _googleMapsColor = Color(0xFF4285F4);

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _fetchReports();
  }

  void _initAnimations() {
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
      // Start with value 1 to ensure content is visible immediately
      value: 1.0,
    );
    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
    // Animation already at end, content visible immediately
    print('🎬 [ReportsListPage] Animation initialized. Value: ${_animationController.value}');
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _fetchReports() async {
    setState(() {
      _loading = true;
      _hasError = false;
      _errorMessage = null;
    });
    
    try {
      print('🔍 [ReportsListPage] Fetching reports from Supabase...');
      
      final response = await supabase
          .from('reports')
          .select()
          .order('created_at', ascending: false);
      
      print('✅ [ReportsListPage] Got ${response.length} reports');
      print('📦 [ReportsListPage] Data: $response');
      
      setState(() {
        _reports = List<Map<String, dynamic>>.from(response);
        _applyFilter();
        _hasError = false;
      });
      
      print('📊 [ReportsListPage] Filtered reports: ${_filteredReports.length}');
    } catch (e, stackTrace) {
      print('❌ [ReportsListPage] Error fetching reports: $e');
      print('📍 [ReportsListPage] Stack trace: $stackTrace');
      
      setState(() {
        _hasError = true;
        _errorMessage = e.toString();
      });
      
      _showErrorSnackBar('שגיאה: $e');
    } finally {
      setState(() => _loading = false);
      print('🏁 [ReportsListPage] Fetch completed. Loading: $_loading, HasError: $_hasError, Reports: ${_reports.length}');
    }
  }

  void _applyFilter() {
    _filteredReports = List.from(_reports);
    
    // Filter by status
    if (_filterStatus != null) {
      _filteredReports = _filteredReports.where((r) => r['status'] == _filterStatus).toList();
    }
    
    // Filter by category
    if (_filterCategory != null) {
      _filteredReports = _filteredReports.where((r) => r['category'] == _filterCategory).toList();
    }
  }

  Future<String> _getAddress(double lat, double lng) async {
    try {
      final placemarks = await placemarkFromCoordinates(lat, lng);
      final place = placemarks.first;
      return "${place.street ?? ''}, ${place.locality ?? ''}";
    } catch (e) {
      return "כתובת לא זמינה";
    }
  }

  // Navigation Methods
  Future<void> _openGoogleMaps(double lat, double lng) async {
    final mapsUrl = 'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng';
    final uri = Uri.parse(mapsUrl);
    
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        _showErrorSnackBar('לא ניתן לפתוח את Google Maps');
      }
    } catch (e) {
      _showErrorSnackBar('שגיאה בפתיחת Google Maps');
    }
  }

  Future<void> _openWaze(double lat, double lng) async {
    final wazeUrl = 'https://waze.com/ul?ll=$lat,$lng&navigate=yes';
    final uri = Uri.parse(wazeUrl);
    
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        _showErrorSnackBar('לא ניתן לפתוח את Waze');
      }
    } catch (e) {
      _showErrorSnackBar('שגיאה בפתיחת Waze');
    }
  }

  void _showNavigationOptions(double lat, double lng, String address) {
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
              address,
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
                  child: _buildBeautifulNavButton(
                    onTap: () {
                      Navigator.pop(context);
                      _openGoogleMaps(lat, lng);
                    },
                    icon: _buildGoogleMapsIcon(),
                    label: 'Google Maps',
                    color: _googleMapsColor,
                    bgColor: const Color(0xFFE8F1FF),
                  ),
                ),
                const SizedBox(width: 16),
                // Waze Button
                Expanded(
                  child: _buildBeautifulNavButton(
                    onTap: () {
                      Navigator.pop(context);
                      _openWaze(lat, lng);
                    },
                    icon: _buildWazeIcon(),
                    label: 'Waze',
                    color: _wazeColor,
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

  Widget _buildBeautifulNavButton({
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
            // Background gradient
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFE8F5E9), Color(0xFFE3F2FD)],
                ),
              ),
            ),
            // Google Maps Pin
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

  Future<void> _deleteReport(int id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusXL),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.error.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.delete_outline, color: AppTheme.error),
            ),
            const SizedBox(width: 12),
            const Text('מחיקת דיווח'),
          ],
        ),
        content: const Text('האם אתם בטוחים שברצונכם למחוק את הדיווח הזה?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('ביטול'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error,
            ),
            child: const Text('מחיקה'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await supabase.from('reports').delete().eq('id', id);
      _showSuccessSnackBar('הדיווח נמחק בהצלחה');
      _fetchReports();
    } catch (e) {
      _showErrorSnackBar('שגיאה במחיקת הדיווח');
    }
  }

  Future<void> _sendEmail(String toEmail, String subject, String body) async {
    String username = 'elatrshnaghm@gmail.com';
    String password = 'qwkw bwff muuf tvim';
    final smtpServer = gmail(username, password);
    final message = Message()
      ..from = Address(username, 'Report App')
      ..recipients.add(toEmail)
      ..subject = subject
      ..text = body;

    try {
      await send(message, smtpServer);
    } on MailerException catch (e) {
      print('❌ Email not sent. ${e.toString()}');
    }
  }

  Future<void> _updateStatus(
      int id, String newStatus, String reporterEmail, String reportDescription) async {
    try {
      await supabase.from('reports').update({'status': newStatus}).eq('id', id);
      await _sendEmail(
        reporterEmail,
        'סטטוס הדיווח שלך עודכן',
        'שלום,\n\nסטטוס הדיווח שלך "$reportDescription" עודכן ל-"${_getStatusLabel(newStatus)}".\n\nבברכה,\nReport App',
      );
      _showSuccessSnackBar('הסטטוס עודכן בהצלחה');
      _fetchReports();
    } catch (e) {
      _showErrorSnackBar('שגיאה בעדכון הסטטוס');
    }
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_outline, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        backgroundColor: AppTheme.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusMD),
        ),
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        backgroundColor: AppTheme.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusMD),
        ),
      ),
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case "completed":
        return AppTheme.success;
      case "in_progress":
        return AppTheme.warning;
      case "blocked":
        return AppTheme.error;
      default:
        return AppTheme.textLight;
    }
  }

  String _getStatusLabel(String status) {
    switch (status) {
      case "completed":
        return "הושלם";
      case "in_progress":
        return "בטיפול";
      case "blocked":
        return "חסום";
      default:
        return "ממתין";
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.light,
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    // Loading state
    if (_loading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: AppTheme.primary),
            SizedBox(height: AppTheme.spaceMD),
            Text('טוען דיווחים...', style: TextStyle(color: AppTheme.textMedium)),
          ],
        ),
      );
    }
    
    // Error state
    if (_hasError) {
      return _buildErrorState();
    }
    
    // Data loaded successfully
    return RefreshIndicator(
      onRefresh: _fetchReports,
      color: AppTheme.primary,
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // Status Filter chips
          SliverPersistentHeader(
            pinned: true,
            delegate: _FilterHeaderDelegate(
              child: _buildFilterChips(),
              height: 56,
            ),
          ),
          
          // Category Filter chips
          SliverToBoxAdapter(
            child: _buildCategoryFilterChips(),
          ),
          
          // Reports list
          _filteredReports.isEmpty
              ? SliverFillRemaining(
                  child: _buildEmptyState(),
                )
              : SliverPadding(
                  padding: const EdgeInsets.all(AppTheme.spaceMD),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final report = _filteredReports[index];
                        return _buildReportCard(report, index);
                      },
                      childCount: _filteredReports.length,
                    ),
                  ),
                ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceLG),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: AppTheme.error.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.error_outline_rounded,
                size: 50,
                color: AppTheme.error,
              ),
            ),
            const SizedBox(height: AppTheme.spaceLG),
            Text(
              'שגיאה בטעינת הדיווחים',
              style: AppTheme.headlineSmall.copyWith(
                color: AppTheme.textDark,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.spaceSM),
            if (_errorMessage != null)
              Container(
                padding: const EdgeInsets.all(AppTheme.spaceMD),
                margin: const EdgeInsets.symmetric(horizontal: AppTheme.spaceMD),
                decoration: BoxDecoration(
                  color: AppTheme.error.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMD),
                  border: Border.all(color: AppTheme.error.withOpacity(0.2)),
                ),
                child: Text(
                  _errorMessage!,
                  style: AppTheme.bodySmall.copyWith(
                    color: AppTheme.error,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            const SizedBox(height: AppTheme.spaceLG),
            GradientButton(
              text: 'נסה שוב',
              icon: Icons.refresh_rounded,
              onPressed: _fetchReports,
              width: 200,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChips() {
    return Container(
      height: 60,
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          children: [
            _buildFilterChip(null, 'הכל', Icons.grid_view_rounded),
            const SizedBox(width: 10),
            _buildFilterChip('pending', 'ממתין', Icons.hourglass_empty_rounded),
            const SizedBox(width: 10),
            _buildFilterChip('in_progress', 'בטיפול', Icons.pending_actions_rounded),
            const SizedBox(width: 10),
            _buildFilterChip('completed', 'הושלם', Icons.check_circle_rounded),
            const SizedBox(width: 10),
            _buildFilterChip('blocked', 'חסום', Icons.block_rounded),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String? value, String label, IconData icon) {
    final isSelected = _filterStatus == value;
    final color = value != null ? _statusColor(value) : AppTheme.primary;
    
    return GestureDetector(
      onTap: () {
        setState(() {
          _filterStatus = isSelected ? null : value;
          _applyFilter();
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(
                  colors: [color, color.withOpacity(0.85)],
                )
              : null,
          color: isSelected ? null : AppTheme.surfaceElevated,
          borderRadius: BorderRadius.circular(12),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: color.withOpacity(0.35),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? Colors.white : AppTheme.textMedium,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: AppTheme.labelMedium.copyWith(
                color: isSelected ? Colors.white : AppTheme.textMedium,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryFilterChips() {
    final categories = AICategoryService.categories.values.toList();
    
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      decoration: BoxDecoration(
        color: AppTheme.light,
        border: Border(
          bottom: BorderSide(
            color: AppTheme.lightDivider,
            width: 1,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.category_rounded, size: 16, color: AppTheme.textMedium),
              const SizedBox(width: 6),
              Text(
                'סינון לפי קטגוריה',
                style: AppTheme.labelMedium.copyWith(
                  color: AppTheme.textMedium,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (_filterCategory != null) ...[
                const Spacer(),
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _filterCategory = null;
                      _applyFilter();
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.error.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.close, size: 14, color: AppTheme.error),
                        const SizedBox(width: 4),
                        Text(
                          'נקה',
                          style: AppTheme.labelSmall.copyWith(
                            color: AppTheme.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: categories.map((category) {
                final isSelected = _filterCategory == category.id;
                final categoryColor = Color(category.color);
                
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _filterCategory = isSelected ? null : category.id;
                        _applyFilter();
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        gradient: isSelected
                            ? LinearGradient(
                                colors: [categoryColor, categoryColor.withOpacity(0.8)],
                              )
                            : null,
                        color: isSelected ? null : categoryColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isSelected ? categoryColor : categoryColor.withOpacity(0.3),
                          width: isSelected ? 2 : 1,
                        ),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: categoryColor.withOpacity(0.35),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ]
                            : null,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            category.icon,
                            style: const TextStyle(fontSize: 14),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            category.name,
                            style: AppTheme.labelMedium.copyWith(
                              color: isSelected ? Colors.white : categoryColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: AppTheme.primary.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.inbox_rounded,
              size: 50,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(height: AppTheme.spaceLG),
          Text(
            'לא נמצאו דיווחים',
            style: AppTheme.headlineSmall.copyWith(
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: AppTheme.spaceSM),
          Text(
            'נסו לשנות את הסינון או לרענן',
            style: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textMedium,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportCard(Map<String, dynamic> report, int index) {
    String status = report['status'] ?? 'pending';
    if (!statuses.contains(status)) status = 'pending';
    
    // Get category info
    final categoryId = report['category'] as String?;
    final category = categoryId != null ? AICategoryService.categories[categoryId] : null;
    final statusColor = _statusColor(status);
    final priorityColor = _getPriorityColor(report['priority']);
    
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 300 + (index * 50)),
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 20 * (1 - value)),
          child: Opacity(opacity: value, child: child),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.border.withOpacity(0.5)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Compact Header with Image thumbnail
            Container(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Image thumbnail or placeholder
                  Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      color: AppTheme.surfaceElevated,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: report['image_url'] != null
                        ? Image.network(
                            report['image_url'],
                            fit: BoxFit.cover,
                            loadingBuilder: (context, child, progress) {
                              if (progress == null) return child;
                              return Center(
                                child: CircularProgressIndicator(
                                  color: AppTheme.primary,
                                  strokeWidth: 2,
                                  value: progress.expectedTotalBytes != null
                                      ? progress.cumulativeBytesLoaded / progress.expectedTotalBytes!
                                      : null,
                                ),
                              );
                            },
                            errorBuilder: (context, error, stackTrace) => Icon(
                              Icons.image_not_supported_rounded,
                              color: AppTheme.textLight,
                              size: 28,
                            ),
                          )
                        : Icon(
                            Icons.image_rounded,
                            color: AppTheme.textLight,
                            size: 28,
                          ),
                  ),
                  const SizedBox(width: 14),
                  
                  // Info column
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Top row: ID + Category
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppTheme.surfaceElevated,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '#${report['id']}',
                                style: AppTheme.labelSmall.copyWith(
                                  color: AppTheme.textMedium,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                            if (category != null) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: Color(category.color).withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(category.icon, style: const TextStyle(fontSize: 11)),
                                    const SizedBox(width: 4),
                                    Text(
                                      category.name,
                                      style: AppTheme.labelSmall.copyWith(
                                        color: Color(category.color),
                                        fontWeight: FontWeight.w600,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 8),
                        
                        // Description
                        Text(
                          report['description'] ?? 'ללא תיאור',
                          style: AppTheme.bodyMedium.copyWith(
                            color: AppTheme.textDark,
                            fontWeight: FontWeight.w600,
                            height: 1.3,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 10),
                        
                        // Status & Priority badges
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: statusColor.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: statusColor,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    _getStatusLabel(status),
                                    style: AppTheme.labelSmall.copyWith(
                                      color: statusColor,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: priorityColor.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                _getPriorityLabel(report['priority']),
                                style: AppTheme.labelSmall.copyWith(
                                  color: priorityColor,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            
            // Divider
            Container(
              height: 1,
              color: AppTheme.border.withOpacity(0.5),
            ),
            
            // Location section
            Container(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
              child: FutureBuilder<String>(
                future: _getAddress(
                  report['latitude'] ?? 0.0,
                  report['longitude'] ?? 0.0,
                ),
                builder: (context, snapshot) {
                  final lat = report['latitude'] ?? 0.0;
                  final lng = report['longitude'] ?? 0.0;
                  
                  return GestureDetector(
                    onTap: () => _showNavigationOptions(lat, lng, snapshot.data ?? 'מיקום'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppTheme.primary.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppTheme.primary.withOpacity(0.2),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppTheme.primary,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.location_on_rounded,
                              size: 16,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'מיקום הדיווח',
                                  style: AppTheme.labelSmall.copyWith(
                                    color: AppTheme.textMedium,
                                    fontSize: 10,
                                  ),
                                ),
                                Text(
                                  snapshot.data ?? 'טוען...',
                                  style: AppTheme.bodySmall.copyWith(
                                    color: AppTheme.textDark,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.navigation_rounded,
                            size: 20,
                            color: AppTheme.primary,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            
            // Reporter email section
            if (report['reporter_email'] != null && (report['reporter_email'] as String).isNotEmpty)
              Container(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                child: Row(
                  children: [
                    Icon(
                      Icons.person_outline_rounded,
                      size: 16,
                      color: AppTheme.textMedium,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        report['reporter_email'],
                        style: AppTheme.bodySmall.copyWith(
                          color: AppTheme.textMedium,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            
            // Divider
            Container(
              height: 1,
              color: AppTheme.border.withOpacity(0.5),
            ),
            
            // Bottom section: Actions
            Container(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  // Status dropdown
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      height: 44,
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: statusColor.withOpacity(0.2),
                        ),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: status,
                          isExpanded: true,
                          icon: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: statusColor,
                            size: 20,
                          ),
                          items: statuses.map((s) {
                            final color = _statusColor(s);
                            return DropdownMenuItem(
                              value: s,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: color,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    _getStatusLabel(s),
                                    style: AppTheme.labelSmall.copyWith(
                                      color: color,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                          onChanged: (value) {
                            if (value != null && value != status) {
                              _updateStatus(
                                report['id'],
                                value,
                                report['reporter_email'] ?? '',
                                report['description'] ?? '',
                              );
                            }
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  
                  // Delete button
                  GestureDetector(
                    onTap: () => _deleteReport(report['id']),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.error.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.delete_outline_rounded,
                        color: AppTheme.error,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }


  String _getPriorityLabel(String? priority) {
    switch (priority) {
      case 'High':
        return 'דחוף';
      case 'Medium':
        return 'בינוני';
      case 'Low':
        return 'נמוך';
      default:
        return 'לא ידוע';
    }
  }

  Color _getPriorityColor(String? priority) {
    switch (priority) {
      case 'High':
        return AppTheme.error;
      case 'Medium':
        return AppTheme.warning;
      case 'Low':
        return AppTheme.success;
      default:
        return AppTheme.textLight;
    }
  }
}

// Filter header delegate for sticky behavior
class _FilterHeaderDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  final double height;

  _FilterHeaderDelegate({
    required this.child,
    this.height = 56,
  });

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: child,
    );
  }

  @override
  double get maxExtent => height;

  @override
  double get minExtent => height;

  @override
  bool shouldRebuild(covariant _FilterHeaderDelegate oldDelegate) => 
      oldDelegate.height != height || oldDelegate.child != child;
}

// Google Maps Logo Painter for beautiful navigation buttons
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
