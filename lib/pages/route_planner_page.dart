import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_theme.dart';
import '../services/route_optimization_service.dart';

/// ═══════════════════════════════════════════════════════════════════════════
/// 🛣️ ROUTE PLANNER PAGE - Mobile Optimized
/// Optimizes routes for city workers using TSP algorithms
/// ═══════════════════════════════════════════════════════════════════════════

class RoutePlannerPage extends StatefulWidget {
  const RoutePlannerPage({super.key});

  @override
  State<RoutePlannerPage> createState() => _RoutePlannerPageState();
}

class _RoutePlannerPageState extends State<RoutePlannerPage>
    with SingleTickerProviderStateMixin {
  final RouteOptimizationService _routeService = RouteOptimizationService();
  final MapController _mapController = MapController();
  
  List<RoutePoint> _availableReports = [];
  List<RoutePoint> _selectedReports = [];
  OptimizedRoute? _optimizedRoute;
  List<AlgorithmComparison>? _algorithmComparison;
  
  bool _isLoading = true;
  bool _isOptimizing = false;
  
  late AnimationController _animController;

  // Beer Sheva center
  static const _defaultCenter = LatLng(31.2518, 34.7913);

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _loadReports();
  }

  Future<void> _loadReports() async {
    try {
      final response = await Supabase.instance.client
          .from('reports')
          .select()
          .inFilter('status', ['pending', 'in_progress'])
          .order('priority', ascending: false);
      
      final reports = List<Map<String, dynamic>>.from(response as List);
      
      setState(() {
        _availableReports = reports
            .where((r) => r['latitude'] != null && r['longitude'] != null)
            .map((r) => RoutePoint.fromReport(r))
            .toList();
        _isLoading = false;
      });
      _animController.forward();
    } catch (e) {
      setState(() => _isLoading = false);
      debugPrint('Error loading reports: $e');
    }
  }

  Future<void> _optimizeRoute() async {
    if (_selectedReports.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('בחר לפחות דיווח אחד', style: TextStyle(fontFamily: 'Rubik')),
          backgroundColor: Colors.orange,
          behavior: SnackBarBehavior.floating,
          margin: EdgeInsets.all(16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }

    setState(() => _isOptimizing = true);
    Navigator.pop(context); // Close bottom sheet

    try {
      final route = await _routeService.optimizeRoute(_selectedReports);
      final comparison = await _routeService.compareAlgorithms(_selectedReports);
      
      setState(() {
        _optimizedRoute = route;
        _algorithmComparison = comparison;
        _isOptimizing = false;
      });

      // Fit map to show all points
      if (route.orderedPoints.isNotEmpty) {
        _fitMapToRoute(route.orderedPoints);
      }
      
      // Show results
      _showResultsSheet();
    } catch (e) {
      setState(() => _isOptimizing = false);
      debugPrint('Optimization error: $e');
    }
  }

  void _fitMapToRoute(List<RoutePoint> points) {
    if (points.isEmpty) return;
    
    double minLat = points.first.latitude;
    double maxLat = points.first.latitude;
    double minLng = points.first.longitude;
    double maxLng = points.first.longitude;
    
    for (final point in points) {
      if (point.latitude < minLat) minLat = point.latitude;
      if (point.latitude > maxLat) maxLat = point.latitude;
      if (point.longitude < minLng) minLng = point.longitude;
      if (point.longitude > maxLng) maxLng = point.longitude;
    }
    
    final bounds = LatLngBounds(
      LatLng(minLat - 0.005, minLng - 0.005),
      LatLng(maxLat + 0.005, maxLng + 0.005),
    );
    
    _mapController.fitCamera(CameraFit.bounds(bounds: bounds, padding: EdgeInsets.all(60)));
  }

  void _toggleReportSelection(RoutePoint report) {
    setState(() {
      if (_selectedReports.any((r) => r.id == report.id)) {
        _selectedReports.removeWhere((r) => r.id == report.id);
      } else {
        _selectedReports.add(report);
      }
      _optimizedRoute = null;
    });
  }

  void _selectAll() {
    setState(() {
      _selectedReports = List.from(_availableReports);
      _optimizedRoute = null;
    });
  }

  void _clearSelection() {
    setState(() {
      _selectedReports.clear();
      _optimizedRoute = null;
    });
  }

  @override
  void dispose() {
    _animController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.light,
      body: _isLoading ? _buildLoadingState() : _buildMainContent(),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: AppTheme.primary),
          SizedBox(height: 16),
          Text('טוען דיווחים...', style: AppTheme.bodyLarge),
        ],
      ),
    );
  }

  Widget _buildMainContent() {
    return Stack(
      children: [
        // Full screen map
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: _defaultCenter,
            initialZoom: 13,
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.report_app',
            ),
            
            // Route polyline
            if (_optimizedRoute != null && _optimizedRoute!.orderedPoints.length > 1)
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: _optimizedRoute!.orderedPoints
                        .map((p) => LatLng(p.latitude, p.longitude))
                        .toList(),
                    color: AppTheme.primary,
                    strokeWidth: 5,
                  ),
                ],
              ),
            
            // Markers
            MarkerLayer(markers: _buildMarkers()),
          ],
        ),
        
        // Top bar
        _buildTopBar(),
        
        // Loading overlay
        if (_isOptimizing)
          Container(
            color: Colors.black38,
            child: Center(
              child: Container(
                padding: EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: AppTheme.primary),
                    SizedBox(height: 16),
                    Text('מחשב מסלול אופטימלי...', style: AppTheme.bodyLarge),
                  ],
                ),
              ),
            ),
          ),
        
        // Bottom action buttons
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: _buildBottomActions(),
        ),
      ],
    );
  }

  Widget _buildTopBar() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: EdgeInsets.only(
          top: MediaQuery.of(context).padding.top + 8,
          left: 16,
          right: 16,
          bottom: 12,
        ),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.white, Colors.white.withOpacity(0)],
          ),
        ),
        child: Row(
          children: [
            // Back button
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                padding: EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: AppTheme.softShadow,
                ),
                child: Icon(Icons.arrow_forward_rounded, color: AppTheme.textDark, size: 22),
              ),
            ),
            SizedBox(width: 12),
            
            // Title
            Expanded(
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: AppTheme.softShadow,
                ),
                child: Row(
                  children: [
                    Icon(Icons.route_rounded, color: AppTheme.primary, size: 22),
                    SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'תכנון מסלול',
                            style: AppTheme.titleMedium.copyWith(
                              color: AppTheme.textDark,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            'TSP Algorithm',
                            style: AppTheme.labelSmall.copyWith(color: AppTheme.textMedium),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomActions() {
    return Container(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        bottom: MediaQuery.of(context).padding.bottom + 16,
        top: 16,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [Colors.white, Colors.white.withOpacity(0)],
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Selected count chip
          if (_selectedReports.isNotEmpty)
            Container(
              margin: EdgeInsets.only(bottom: 12),
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.primary,
                borderRadius: BorderRadius.circular(20),
                boxShadow: AppTheme.coloredShadow(AppTheme.primary),
              ),
              child: Text(
                '${_selectedReports.length} דיווחים נבחרו',
                style: AppTheme.labelMedium.copyWith(color: Colors.white),
              ),
            ),
          
          // Action buttons row
          Row(
            children: [
              // Select reports button
              Expanded(
                child: GestureDetector(
                  onTap: _showReportsSheet,
                  child: Container(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: AppTheme.softShadow,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.checklist_rounded, color: AppTheme.primary),
                        SizedBox(width: 8),
                        Text(
                          'בחר דיווחים',
                          style: AppTheme.bodyLarge.copyWith(
                            color: AppTheme.textDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(width: 12),
              
              // Calculate route button
              Expanded(
                child: GestureDetector(
                  onTap: _selectedReports.isEmpty ? null : () {
                    setState(() => _isOptimizing = true);
                    _optimizeRoute();
                  },
                  child: Container(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      gradient: _selectedReports.isEmpty 
                          ? null 
                          : AppTheme.primaryGradient,
                      color: _selectedReports.isEmpty ? AppTheme.lightElevated : null,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: _selectedReports.isEmpty 
                          ? null 
                          : AppTheme.coloredShadow(AppTheme.primary),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.auto_fix_high_rounded,
                          color: _selectedReports.isEmpty ? AppTheme.textLight : Colors.white,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'חשב מסלול',
                          style: AppTheme.bodyLarge.copyWith(
                            color: _selectedReports.isEmpty ? AppTheme.textLight : Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Marker> _buildMarkers() {
    final markers = <Marker>[];
    
    // Show optimized route markers with numbers
    if (_optimizedRoute != null) {
      for (int i = 0; i < _optimizedRoute!.orderedPoints.length; i++) {
        final point = _optimizedRoute!.orderedPoints[i];
        markers.add(
          Marker(
            point: LatLng(point.latitude, point.longitude),
            width: 44,
            height: 44,
            child: Container(
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 3),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primary.withOpacity(0.4),
                    blurRadius: 8,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  '${i + 1}',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
          ),
        );
      }
    } else {
      // Show selected/unselected markers
      for (final report in _availableReports) {
        final isSelected = _selectedReports.any((r) => r.id == report.id);
        final priorityColors = {
          'High': Color(0xFFE15A5A),
          'Medium': Color(0xFFE5A83B),
          'Low': Color(0xFF18B5A4),
        };
        
        markers.add(
          Marker(
            point: LatLng(report.latitude, report.longitude),
            width: 36,
            height: 36,
            child: GestureDetector(
              onTap: () => _toggleReportSelection(report),
              child: Container(
                decoration: BoxDecoration(
                  color: isSelected 
                      ? AppTheme.primary 
                      : priorityColors[report.priority] ?? Colors.grey,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 4,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Icon(
                  isSelected ? Icons.check : Icons.location_on,
                  color: Colors.white,
                  size: 18,
                ),
              ),
            ),
          ),
        );
      }
    }
    
    return markers;
  }

  void _showReportsSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _buildReportsSheet(),
    );
  }

  Widget _buildReportsSheet() {
    return StatefulBuilder(
      builder: (context, setSheetState) {
        return DraggableScrollableSheet(
          initialChildSize: 0.7,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          builder: (context, scrollController) {
            return Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  // Handle
                  Container(
                    margin: EdgeInsets.only(top: 12),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.lightDivider,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  
                  // Header
                  Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Icon(Icons.checklist_rounded, color: AppTheme.primary, size: 24),
                            SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'בחר דיווחים למסלול',
                                    style: AppTheme.headlineSmall.copyWith(
                                      color: AppTheme.textDark,
                                    ),
                                  ),
                                  Text(
                                    '${_availableReports.length} דיווחים פתוחים',
                                    style: AppTheme.labelMedium.copyWith(color: AppTheme.textMedium),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: AppTheme.primarySoft,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                '${_selectedReports.length} נבחרו',
                                style: AppTheme.labelMedium.copyWith(
                                  color: AppTheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 12),
                        
                        // Quick actions
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  _selectAll();
                                  setSheetState(() {});
                                },
                                icon: Icon(Icons.select_all, size: 18),
                                label: Text('בחר הכל'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppTheme.primary,
                                  side: BorderSide(color: AppTheme.primary),
                                  padding: EdgeInsets.symmetric(vertical: 10),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(width: 12),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  _clearSelection();
                                  setSheetState(() {});
                                },
                                icon: Icon(Icons.clear_all, size: 18),
                                label: Text('נקה בחירה'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppTheme.textMedium,
                                  side: BorderSide(color: AppTheme.lightDivider),
                                  padding: EdgeInsets.symmetric(vertical: 10),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        
                        // Selected summary (makes it clear what was chosen)
                        if (_selectedReports.isNotEmpty) ...[
                          SizedBox(height: 14),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'נבחרו (${_selectedReports.length}):',
                              style: AppTheme.labelMedium.copyWith(
                                color: AppTheme.textDark,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              ..._selectedReports
                                  .take(5)
                                  .map(
                                    (r) => Chip(
                                      backgroundColor: AppTheme.primarySoft,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(999),
                                        side: BorderSide(
                                          color: AppTheme.primary.withOpacity(0.35),
                                        ),
                                      ),
                                      labelPadding:
                                          const EdgeInsets.symmetric(horizontal: 10),
                                      label: Text(
                                        r.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTheme.labelSmall.copyWith(
                                          color: AppTheme.primary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  )
                                  .toList(),
                              if (_selectedReports.length > 5)
                                Chip(
                                  backgroundColor: Colors.grey.withOpacity(0.12),
                                  labelPadding: const EdgeInsets.symmetric(
                                      horizontal: 10),
                                  label: Text(
                                    '+${_selectedReports.length - 5} עוד',
                                    style: AppTheme.labelSmall.copyWith(
                                      color: AppTheme.textMedium,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  
                  Divider(height: 1),
                  
                  // Reports list
                  Expanded(
                    child: ListView.builder(
                      controller: scrollController,
                      padding: EdgeInsets.symmetric(vertical: 8),
                      itemCount: _availableReports.length,
                      itemBuilder: (context, index) {
                        final report = _availableReports[index];
                        final isSelected = _selectedReports.any((r) => r.id == report.id);
                        
                        return _buildReportItem(report, isSelected, () {
                          _toggleReportSelection(report);
                          setSheetState(() {});
                          setState(() {}); // Update main UI too
                        });
                      },
                    ),
                  ),
                  
                  // Bottom button
                  Container(
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: Offset(0, -2),
                        ),
                      ],
                    ),
                    child: SafeArea(
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _selectedReports.isEmpty ? null : _optimizeRoute,
                          icon: Icon(Icons.auto_fix_high_rounded),
                          label: Text('חשב מסלול אופטימלי'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primary,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: AppTheme.lightElevated,
                            padding: EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildReportItem(RoutePoint report, bool isSelected, VoidCallback onTap) {
    final priorityColors = {
      'High': Color(0xFFE15A5A),
      'Medium': Color(0xFFE5A83B),
      'Low': Color(0xFF18B5A4),
    };
    
    final priorityNames = {
      'High': 'גבוה',
      'Medium': 'בינוני',
      'Low': 'נמוך',
    };
    
    final categoryIcons = {
      'infrastructure': Icons.construction,
      'cleanliness': Icons.cleaning_services,
      'lighting': Icons.lightbulb,
      'vegetation': Icons.park,
      'safety': Icons.warning,
      'graffiti': Icons.format_paint,
      'other': Icons.report,
    };

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primarySoft : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppTheme.primary : AppTheme.lightDivider,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            // Checkbox
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: isSelected ? AppTheme.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isSelected ? AppTheme.primary : AppTheme.lightDivider,
                  width: 2,
                ),
              ),
              child: isSelected
                  ? Icon(Icons.check, color: Colors.white, size: 18)
                  : null,
            ),
            SizedBox(width: 14),
            
            // Category icon
            Container(
              padding: EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.lightElevated,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                categoryIcons[report.category] ?? Icons.report,
                color: AppTheme.primary,
                size: 22,
              ),
            ),
            SizedBox(width: 14),
            
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    report.title,
                    style: AppTheme.bodyLarge.copyWith(
                      color: AppTheme.textDark,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (report.address != null) ...[
                    SizedBox(height: 4),
                    Text(
                      report.address!,
                      style: AppTheme.labelSmall.copyWith(color: AppTheme.textLight),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(width: 12),
            
            // Priority badge
            Container(
              padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: (priorityColors[report.priority] ?? Colors.grey).withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                priorityNames[report.priority] ?? 'נמוך',
                style: AppTheme.labelSmall.copyWith(
                  color: priorityColors[report.priority] ?? Colors.grey,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showResultsSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _buildResultsSheet(),
    );
  }

  Widget _buildResultsSheet() {
    final route = _optimizedRoute!;
    
    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.3,
      maxChildSize: 0.85,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: ListView(
            controller: scrollController,
            padding: EdgeInsets.all(20),
            children: [
              // Handle
              Center(
                child: Container(
                  margin: EdgeInsets.only(bottom: 16),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.lightDivider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              
              // Success header
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(Icons.check_circle, color: Colors.green, size: 28),
                  ),
                  SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'המסלול חושב בהצלחה!',
                          style: AppTheme.headlineSmall.copyWith(color: AppTheme.textDark),
                        ),
                        Text(
                          route.algorithmUsed,
                          style: AppTheme.labelMedium.copyWith(color: AppTheme.textMedium),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 24),
              
              // Stats cards
              Row(
                children: [
                  _buildStatCard(
                    '${route.totalDistanceKm.toStringAsFixed(1)}',
                    'ק״מ',
                    Icons.straighten_rounded,
                    AppTheme.primary,
                  ),
                  SizedBox(width: 12),
                  _buildStatCard(
                    '${route.estimatedTime.inMinutes}',
                    'דקות',
                    Icons.schedule_rounded,
                    Color(0xFFE5A83B),
                  ),
                  SizedBox(width: 12),
                  _buildStatCard(
                    '${route.improvementPercent.toStringAsFixed(0)}%',
                    'שיפור',
                    Icons.trending_up_rounded,
                    Colors.green,
                  ),
                ],
              ),
              SizedBox(height: 20),
              
              // Navigation buttons
              Text(
                'התחל ניווט:',
                style: AppTheme.titleMedium.copyWith(color: AppTheme.textDark),
              ),
              SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildNavButton(
                      'Google Maps',
                      'assets/icon/google_maps.png',
                      Color(0xFF4285F4),
                      () => _openInGoogleMaps(route),
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: _buildNavButton(
                      'Waze',
                      'assets/icon/waze.png',
                      Color(0xFF33CCFF),
                      () => _openInWaze(route),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 24),
              
              // Route order
              Text(
                'סדר תחנות:',
                style: AppTheme.titleMedium.copyWith(color: AppTheme.textDark),
              ),
              SizedBox(height: 12),
              
              ...route.orderedPoints.asMap().entries.map((entry) {
                final i = entry.key;
                final point = entry.value;
                final isLast = i == route.orderedPoints.length - 1;
                
                return Column(
                  children: [
                    Row(
                      children: [
                        // Number badge
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            gradient: AppTheme.primaryGradient,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              '${i + 1}',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                point.title,
                                style: AppTheme.bodyLarge.copyWith(
                                  color: AppTheme.textDark,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              if (point.address != null)
                                Text(
                                  point.address!,
                                  style: AppTheme.labelSmall.copyWith(color: AppTheme.textLight),
                                ),
                            ],
                          ),
                        ),
                        if (!isLast && i < route.legDistances.length)
                          Text(
                            '${(route.legDistances[i] * 1000).round()} מ׳',
                            style: AppTheme.labelSmall.copyWith(color: AppTheme.textMedium),
                          ),
                      ],
                    ),
                    if (!isLast)
                      Padding(
                        padding: EdgeInsets.only(left: 17, top: 4, bottom: 4),
                        child: Row(
                          children: [
                            Container(
                              width: 2,
                              height: 24,
                              color: AppTheme.lightDivider,
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              }),
              
              SizedBox(height: 24),
              
              // Algorithm comparison
              if (_algorithmComparison != null && _algorithmComparison!.isNotEmpty) ...[
                Text(
                  'השוואת אלגוריתמים:',
                  style: AppTheme.titleMedium.copyWith(color: AppTheme.textDark),
                ),
                SizedBox(height: 12),
                
                ..._algorithmComparison!.map((comp) {
                  final isBest = _algorithmComparison!.every((c) => 
                      c.totalDistance >= comp.totalDistance);
                  
                  return Container(
                    margin: EdgeInsets.only(bottom: 8),
                    padding: EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isBest ? Colors.green.withOpacity(0.1) : AppTheme.lightElevated,
                      borderRadius: BorderRadius.circular(12),
                      border: isBest ? Border.all(color: Colors.green, width: 2) : null,
                    ),
                    child: Row(
                      children: [
                        if (isBest)
                          Icon(Icons.emoji_events, color: Colors.green, size: 20),
                        if (isBest) SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            comp.algorithmName,
                            style: AppTheme.bodyMedium.copyWith(
                              fontWeight: isBest ? FontWeight.w600 : FontWeight.normal,
                            ),
                          ),
                        ),
                        Text(
                          '${comp.totalDistance.toStringAsFixed(2)} ק״מ',
                          style: AppTheme.bodyMedium.copyWith(
                            color: isBest ? Colors.green : AppTheme.textMedium,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
              
              SizedBox(height: MediaQuery.of(context).padding.bottom + 16),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatCard(String value, String label, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            SizedBox(height: 8),
            Text(
              value,
              style: AppTheme.headlineSmall.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              label,
              style: AppTheme.labelSmall.copyWith(color: AppTheme.textMedium),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavButton(String label, String iconPath, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              label == 'Google Maps' ? Icons.map_rounded : Icons.navigation_rounded,
              color: color,
              size: 24,
            ),
            SizedBox(width: 10),
            Text(
              label,
              style: AppTheme.bodyLarge.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Open route in Google Maps with all waypoints
  Future<void> _openInGoogleMaps(OptimizedRoute route) async {
    if (route.orderedPoints.isEmpty) return;
    
    final points = route.orderedPoints;
    
    // Google Maps URL with waypoints
    // Format: https://www.google.com/maps/dir/origin/waypoint1/waypoint2/.../destination
    
    String url = 'https://www.google.com/maps/dir/';
    
    for (final point in points) {
      url += '${point.latitude},${point.longitude}/';
    }
    
    // Add mode (driving)
    url += '?travelmode=driving';
    
    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        _showErrorSnackBar('לא ניתן לפתוח את Google Maps');
      }
    } catch (e) {
      _showErrorSnackBar('שגיאה בפתיחת Google Maps');
    }
  }

  /// Open first destination in Waze
  Future<void> _openInWaze(OptimizedRoute route) async {
    if (route.orderedPoints.isEmpty) return;
    
    // Waze only supports single destination, so we'll open the first point
    // User can then navigate through points one by one
    final firstPoint = route.orderedPoints.first;
    
    // Waze URL format
    final url = 'https://waze.com/ul?ll=${firstPoint.latitude},${firstPoint.longitude}&navigate=yes';
    
    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        _showErrorSnackBar('לא ניתן לפתוח את Waze');
      }
    } catch (e) {
      _showErrorSnackBar('שגיאה בפתיחת Waze');
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: TextStyle(fontFamily: 'Rubik')),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        margin: EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
