import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../services/citizen_missions_service.dart';
import '../theme/app_theme.dart';

class CitizenMissionsPage extends StatefulWidget {
  const CitizenMissionsPage({super.key});

  @override
  State<CitizenMissionsPage> createState() => _CitizenMissionsPageState();
}

class _CitizenMissionsPageState extends State<CitizenMissionsPage> {
  final CitizenMissionsService _service = CitizenMissionsService();
  final Set<int> _completedReportIds = {};

  bool _isLoading = true;
  bool _isSubmitting = false;
  List<CitizenMission> _missions = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    try {
      final userLocation = await _tryGetUserLocation();
      final missions = await _service.loadMissions(userLocation: userLocation);
      if (!mounted) return;
      setState(() {
        _missions = missions;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showSnack('לא הצלחנו לטעון משימות כרגע');
    }
  }

  Future<LatLng?> _tryGetUserLocation() async {
    if (!await Geolocator.isLocationServiceEnabled()) return null;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      permission = await Geolocator.requestPermission();
    }
    if (permission != LocationPermission.whileInUse &&
        permission != LocationPermission.always) {
      return null;
    }
    final p = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.medium,
    );
    return LatLng(p.latitude, p.longitude);
  }

  Future<void> _submitMission(CitizenMission mission, String verdict) async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);
    try {
      await _service.submitVerification(
        reportId: mission.reportId,
        verdict: verdict,
      );
      if (!mounted) return;
      setState(() {
        _completedReportIds.add(mission.reportId);
        _isSubmitting = false;
      });
      _showSnack('מעולה! המשימה הושלמה (+${mission.points} נקודות)');
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      _showSnack('נדרשת טבלת report_verifications ב-Supabase');
    }
  }

  void _showSnack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Color _priorityColor(String p) {
    switch (p) {
      case 'High':
        return AppTheme.error;
      case 'Medium':
        return AppTheme.warning;
      default:
        return AppTheme.success;
    }
  }

  String _priorityLabel(String p) {
    switch (p) {
      case 'High':
        return 'גבוה';
      case 'Medium':
        return 'בינוני';
      default:
        return 'נמוך';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('משימות AI לתושב'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  _buildHeader(),
                  const SizedBox(height: 14),
                  if (_missions.isEmpty)
                    _buildEmpty()
                  else
                    ..._missions.map(_buildMissionCard),
                  const SizedBox(height: 20),
                ],
              ),
            ),
    );
  }

  Widget _buildHeader() {
    final done = _completedReportIds.length;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppTheme.heroGradient,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.16),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.auto_awesome_rounded, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'משימות חכמות מהשטח',
                  style: AppTheme.headlineSmall.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '$done הושלמו • ${_missions.length} זמינות',
                  style: AppTheme.bodySmall.copyWith(
                    color: Colors.white.withOpacity(0.9),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        children: [
          const Icon(Icons.verified_outlined, size: 40, color: AppTheme.textTertiary),
          const SizedBox(height: 10),
          Text(
            'אין משימות זמינות כרגע',
            style: AppTheme.headlineSmall.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            'נסו לרענן בעוד כמה דקות',
            style: AppTheme.bodySmall.copyWith(color: AppTheme.textTertiary),
          ),
        ],
      ),
    );
  }

  Widget _buildMissionCard(CitizenMission m) {
    final completed = _completedReportIds.contains(m.reportId);
    final pColor = _priorityColor(m.priority);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
        boxShadow: AppTheme.shadowXS,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: pColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'דחיפות ${_priorityLabel(m.priority)}',
                  style: AppTheme.labelSmall.copyWith(color: pColor, fontWeight: FontWeight.w700),
                ),
              ),
              const Spacer(),
              Text(
                '+${m.points}',
                style: AppTheme.labelMedium.copyWith(
                  color: AppTheme.accentDark,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            m.title,
            style: AppTheme.bodyLarge.copyWith(fontWeight: FontWeight.w600),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            m.subtitle,
            style: AppTheme.bodySmall.copyWith(color: AppTheme.textTertiary),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: completed || _isSubmitting ? null : () => _submitMission(m, 'still_exists'),
                  icon: const Icon(Icons.report_problem_outlined, size: 18),
                  label: const Text('עדיין קיים'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: completed || _isSubmitting ? null : () => _submitMission(m, 'fixed'),
                  icon: const Icon(Icons.check_circle_outline, size: 18),
                  label: Text(completed ? 'בוצע' : 'טופל'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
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

