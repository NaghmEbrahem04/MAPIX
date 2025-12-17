import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:ui';
import '../theme/app_theme.dart';
import '../widgets/premium_components.dart';

class ReportsMapPage extends StatefulWidget {
  const ReportsMapPage({super.key});

  @override
  State<ReportsMapPage> createState() => _ReportsMapPageState();
}

class _ReportsMapPageState extends State<ReportsMapPage>
    with SingleTickerProviderStateMixin {
  final SupabaseClient supabase = Supabase.instance.client;
  Set<Marker> _markers = {};
  List<Map<String, dynamic>> _reports = [];
  Map<String, dynamic>? _selectedReport;
  bool _loading = true;
  String? _filterPriority;
  GoogleMapController? _mapController;
  
  late AnimationController _slideController;
  late Animation<Offset> _slideAnimation;

  final LatLng _beershebaCenter = const LatLng(31.2518, 34.7913);

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _fetchReports();
  }

  void _initAnimations() {
    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOutCubic,
    ));
  }

  @override
  void dispose() {
    _slideController.dispose();
    super.dispose();
  }

  Future<void> _fetchReports() async {
    try {
      final data = await supabase.from('reports').select();
      final reports = List<Map<String, dynamic>>.from(data as List);
      
      setState(() {
        _reports = reports;
        _loading = false;
      });
      
      _updateMarkers();
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  void _updateMarkers() {
    final filteredReports = _filterPriority != null
        ? _reports.where((r) => r['priority'] == _filterPriority).toList()
        : _reports;

    setState(() {
      _markers = filteredReports.map((r) {
        final markerId = r['id'].toString();
        final priority = r['priority'] ?? 'Low';
        
        return Marker(
          markerId: MarkerId(markerId),
          position: LatLng(r['latitude'] ?? 0, r['longitude'] ?? 0),
          icon: _getMarkerIcon(priority, r['status']),
          onTap: () {
            setState(() => _selectedReport = r);
            _slideController.forward(from: 0);
          },
        );
      }).toSet();
    });
  }

  BitmapDescriptor _getMarkerIcon(String priority, String? status) {
    if (status == 'completed') {
      return BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen);
    }
    
    switch (priority) {
      case 'High':
        return BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed);
      case 'Medium':
        return BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange);
      case 'Low':
      default:
        return BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.light,
      body: Stack(
        children: [
          // Map
          _loading
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(color: AppTheme.primary),
                      const SizedBox(height: 16),
                      Text(
                        'טוען מפה...',
                        style: AppTheme.bodyMedium.copyWith(
                          color: AppTheme.textMedium,
                        ),
                      ),
                    ],
                  ),
                )
              : GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: _beershebaCenter,
                    zoom: 13,
                  ),
                  markers: _markers,
                  onMapCreated: (controller) => _mapController = controller,
                  onTap: (_) {
                    setState(() => _selectedReport = null);
                  },
                  myLocationEnabled: true,
                  myLocationButtonEnabled: false,
                  zoomControlsEnabled: false,
                  mapToolbarEnabled: false,
                ),
          
          // Top UI
          SafeArea(
            child: Column(
              children: [
                // Header bar
                _buildHeader(),
                
                const SizedBox(height: 12),
                
                // Filter chips
                _buildFilterChips(),
              ],
            ),
          ),
          
          // Legend
          Positioned(
            bottom: _selectedReport != null ? 240 : 100,
            left: 16,
            child: _buildLegend(),
          ),
          
          // My location button
          Positioned(
            bottom: _selectedReport != null ? 240 : 100,
            right: 16,
            child: _buildLocationButton(),
          ),
          
          // Selected report card
          if (_selectedReport != null)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: SlideTransition(
                position: _slideAnimation,
                child: _buildReportDetailCard(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          // Back button
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: AppTheme.mediumShadow,
              ),
              child: const Icon(
                Icons.arrow_back_rounded,
                color: AppTheme.textDark,
                size: 22,
              ),
            ),
          ),
          const SizedBox(width: 12),
          
          // Title card
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(25),
                boxShadow: AppTheme.mediumShadow,
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      gradient: AppTheme.heroGradient,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.map_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'מפת דיווחים',
                          style: AppTheme.titleMedium.copyWith(
                            color: AppTheme.textDark,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${_markers.length} דיווחים פעילים',
                          style: AppTheme.bodySmall.copyWith(
                            color: AppTheme.textMedium,
                          ),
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
    );
  }

  Widget _buildFilterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          _buildFilterChip(null, 'הכל', Icons.layers_rounded, AppTheme.primary),
          const SizedBox(width: 10),
          _buildFilterChip('High', 'דחוף', Icons.warning_rounded, AppTheme.error),
          const SizedBox(width: 10),
          _buildFilterChip('Medium', 'בינוני', Icons.info_rounded, AppTheme.warning),
          const SizedBox(width: 10),
          _buildFilterChip('Low', 'נמוך', Icons.check_circle_rounded, AppTheme.success),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String? value, String label, IconData icon, Color color) {
    final isSelected = _filterPriority == value;
    
    return GestureDetector(
      onTap: () {
        setState(() {
          _filterPriority = isSelected ? null : value;
        });
        _updateMarkers();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(colors: [color, color.withOpacity(0.8)])
              : null,
          color: isSelected ? null : Colors.white,
          borderRadius: BorderRadius.circular(25),
          boxShadow: isSelected
              ? AppTheme.coloredShadow(color)
              : AppTheme.softShadow,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 18,
              color: isSelected ? Colors.white : color,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: AppTheme.labelMedium.copyWith(
                color: isSelected ? Colors.white : AppTheme.textDark,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegend() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.9),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(0.5)),
            boxShadow: AppTheme.softShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'מקרא',
                style: AppTheme.labelMedium.copyWith(
                  color: AppTheme.textDark,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              _buildLegendItem(AppTheme.error, 'דחוף'),
              const SizedBox(height: 6),
              _buildLegendItem(AppTheme.warning, 'בינוני'),
              const SizedBox(height: 6),
              _buildLegendItem(AppTheme.primary, 'נמוך'),
              const SizedBox(height: 6),
              _buildLegendItem(AppTheme.success, 'הושלם'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.4),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Text(
          label,
          style: AppTheme.bodySmall.copyWith(
            color: AppTheme.textMedium,
          ),
        ),
      ],
    );
  }

  Widget _buildLocationButton() {
    return GestureDetector(
      onTap: () {
        _mapController?.animateCamera(
          CameraUpdate.newLatLng(_beershebaCenter),
        );
      },
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: AppTheme.mediumShadow,
        ),
        child: const Icon(
          Icons.my_location_rounded,
          color: AppTheme.primary,
          size: 24,
        ),
      ),
    );
  }

  Widget _buildReportDetailCard() {
    final report = _selectedReport!;
    final status = report['status'] ?? 'pending';
    final priority = report['priority'] ?? 'Low';
    
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppTheme.strongShadow,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(top: 12),
            decoration: BoxDecoration(
              color: AppTheme.lightDivider,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Image
                    if (report['image_url'] != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.network(
                          report['image_url'],
                          width: 80,
                          height: 80,
                          fit: BoxFit.cover,
                        ),
                      ),
                    if (report['image_url'] != null)
                      const SizedBox(width: 16),
                    
                    // Info
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Badges
                          Row(
                            children: [
                              StatusBadge(status: status),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: _getPriorityColor(priority).withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.flag_rounded,
                                      color: _getPriorityColor(priority),
                                      size: 14,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      _getPriorityLabel(priority),
                                      style: AppTheme.labelSmall.copyWith(
                                        color: _getPriorityColor(priority),
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          
                          // Description
                          Text(
                            report['description'] ?? 'ללא תיאור',
                            style: AppTheme.bodyMedium.copyWith(
                              color: AppTheme.textDark,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    
                    // Close button
                    GestureDetector(
                      onTap: () => setState(() => _selectedReport = null),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.lightElevated,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          color: AppTheme.textMedium,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                
                // Reporter info
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.primarySoft,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.person_outline,
                        size: 16,
                        color: AppTheme.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        report['reporter_email'] ?? 'לא ידוע',
                        style: AppTheme.bodySmall.copyWith(
                          color: AppTheme.textMedium,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                
                // Navigate button
                GradientButton(
                  text: 'נווט עם Google Maps',
                  icon: Icons.navigation_rounded,
                  height: 52,
                  onPressed: () => _openGoogleMaps(
                    report['latitude'], 
                    report['longitude'],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openGoogleMaps(double? lat, double? lng) async {
    if (lat == null || lng == null) return;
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

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        margin: const EdgeInsets.all(16),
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
