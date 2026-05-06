import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:ui';
import '../theme/app_theme.dart';
import '../widgets/premium_components.dart';
import '../services/ai_category_service.dart';
import '../services/cv_severity_service.dart';
import '../services/report_ai_assistant_service.dart';
import '../services/report_composer_service.dart';
import '../services/duplicate_report_service.dart';
import '../widgets/severity_analysis_card.dart';

class ReportPage extends StatefulWidget {
  const ReportPage({super.key});

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage>
    with TickerProviderStateMixin {
  final _descriptionController = TextEditingController();
  String? _priority;
  File? _imageFile;
  LatLng? _selectedLocation;
  String? _address;
  int _currentStep = 0;
  bool _isSubmitting = false;

  // AI Category Detection
  final AICategoryService _aiService = AICategoryService();
  List<CategorySuggestion> _aiSuggestions = [];
  String? _selectedCategory;
  bool _isAnalyzingImage = false;
  late AnimationController _aiAnimationController;
  late Animation<double> _aiPulseAnimation;

  // CV Severity Analysis
  final CVSeverityService _severityService = CVSeverityService();
  SeverityAnalysis? _severityAnalysis;
  bool _isAnalyzingSeverity = false;
  
  // AI Report Assistant
  final ReportAIAssistantService _reportAssistant = const ReportAIAssistantService();
  ReportAssistantInsight? _assistantInsight;
  bool _isAnalyzingAssistant = false;
  
  // AI Report Composer
  final ReportComposerService _composer = const ReportComposerService();

  // Duplicate detection (custom on-device scoring + Supabase geo query)
  final DuplicateReportService _duplicateService = const DuplicateReportService();

  final SupabaseClient supabase = Supabase.instance.client;
  final ImagePicker _picker = ImagePicker();
  final LatLng _beershebaCenter = const LatLng(31.2518, 34.7913);

  GoogleMapController? _mapController;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  late PageController _pageController;

  final List<String> _stepTitles = [
    'מיקום',
    'פרטים',
    'סיכום',
  ];

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _getCurrentLocation();
    _initAIService();
  }

  void _initAnimations() {
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeOut),
    );
    _pageController = PageController();
    _fadeController.forward();
    
    // AI pulse animation
    _aiAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _aiPulseAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _aiAnimationController, curve: Curves.easeInOut),
    );
  }
  
  Future<void> _initAIService() async {
    await _aiService.initialize();
    await _severityService.initialize();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _aiAnimationController.dispose();
    _descriptionController.dispose();
    _pageController.dispose();
    _aiService.dispose();
    _severityService.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final pickedFile = await _picker.pickImage(
      source: source,
      maxWidth: 1200,
      maxHeight: 1200,
      imageQuality: 85,
    );
    if (pickedFile != null) {
      final imageFile = File(pickedFile.path);
      setState(() {
        _imageFile = imageFile;
        _isAnalyzingImage = true;
        _isAnalyzingSeverity = true;
        _aiSuggestions = [];
        _severityAnalysis = null;
      });
      
      // Start AI analysis animation
      _aiAnimationController.repeat(reverse: true);
      
      // Analyze image with AI (category + severity in parallel)
      await Future.wait([
        _analyzeImageWithAI(imageFile),
        _analyzeImageSeverity(imageFile),
      ]);
    }
  }

  Future<void> _analyzeImageSeverity(File imageFile) async {
    try {
      final analysis = await _severityService.analyzeImage(imageFile);
      
      if (mounted) {
        setState(() {
          _severityAnalysis = analysis;
          _isAnalyzingSeverity = false;
          // AI auto-fills priority - user can change if needed
          _priority = analysis.recommendedPriority.apiValue;
        });
        _runAssistantAnalysis(silent: true);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isAnalyzingSeverity = false;
          _severityAnalysis = null;
        });
      }
    }
  }

  Future<void> _analyzeImageWithAI(File imageFile) async {
    try {
      final suggestions = await _aiService.analyzeImage(imageFile);
      
      if (mounted) {
        setState(() {
          _aiSuggestions = suggestions;
          _isAnalyzingImage = false;
          // Auto-select the top suggestion
          if (suggestions.isNotEmpty) {
            _selectedCategory = suggestions.first.category.id;
          }
        });
        _runAssistantAnalysis(silent: true);
        _aiAnimationController.stop();
        _aiAnimationController.reset();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isAnalyzingImage = false;
          _aiSuggestions = [];
        });
        _aiAnimationController.stop();
      }
    }
  }

  void _showImageSourceDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppTheme.radiusXL),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(bottom: 24),
              decoration: BoxDecoration(
                color: AppTheme.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Text(
              'בחרו מקור תמונה',
              style: AppTheme.headlineMedium,
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: _buildImageSourceOption(
                    icon: Icons.camera_alt_rounded,
                    label: 'מצלמה',
                    onTap: () {
                      Navigator.pop(context);
                      _pickImage(ImageSource.camera);
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildImageSourceOption(
                    icon: Icons.photo_library_rounded,
                    label: 'גלריה',
                    onTap: () {
                      Navigator.pop(context);
                      _pickImage(ImageSource.gallery);
                    },
                  ),
                ),
              ],
            ),
            SizedBox(height: MediaQuery.of(context).padding.bottom + 16),
          ],
        ),
      ),
    );
  }

  Widget _buildImageSourceOption({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppTheme.primarySoft,
          borderRadius: BorderRadius.circular(AppTheme.radiusLG),
        ),
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppTheme.primary,
                borderRadius: BorderRadius.circular(AppTheme.radiusMD),
              ),
              child: Icon(icon, size: 28, color: Colors.white),
            ),
            const SizedBox(height: 12),
            Text(
              label,
              style: AppTheme.labelLarge.copyWith(
                color: AppTheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _getAddressFromLatLng(LatLng latLng) async {
    try {
      final placemarks = await placemarkFromCoordinates(
        latLng.latitude,
        latLng.longitude,
      );
      final place = placemarks.first;
      setState(() {
        _address = "${place.street ?? ''}, ${place.locality ?? ''}";
      });
    } catch (e) {
      setState(() => _address = "כתובת לא זמינה");
    }
  }

  Future<void> _getCurrentLocation() async {
    if (!await Geolocator.isLocationServiceEnabled()) return;

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always) {
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      LatLng currentLatLng = LatLng(position.latitude, position.longitude);

      setState(() => _selectedLocation = currentLatLng);

      _mapController?.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(target: currentLatLng, zoom: 16),
        ),
      );

      _getAddressFromLatLng(currentLatLng);
    }
  }

  Future<void> _submitReport() async {
    final user = supabase.auth.currentUser;
    if (user == null || _selectedLocation == null || _priority == null) {
      _showErrorSnackBar('אנא מלאו את כל השדות הנדרשים');
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final dupes = await _duplicateService.findCandidates(
        supabase: supabase,
        latitude: _selectedLocation!.latitude,
        longitude: _selectedLocation!.longitude,
        newDescription: _descriptionController.text,
        newCategoryId: _selectedCategory,
      );

      if (mounted &&
          _duplicateService.shouldWarnUser(dupes) &&
          await _confirmSubmitDespiteDuplicates(dupes) != true) {
        setState(() => _isSubmitting = false);
        return;
      }

      await _performReportInsert();
    } catch (e) {
      if (mounted) _showErrorSnackBar('אירעה שגיאה בשליחת הדיווח');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<bool?> _confirmSubmitDespiteDuplicates(List<DuplicateReportCandidate> dupes) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Icon(Icons.copy_all_rounded, color: AppTheme.warning),
              const SizedBox(width: 10),
              const Expanded(child: Text('ייתכן שכבר דווח')),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'נמצאו דיווחים פתוחים קרובים שנראים דומים. אולי כדאי להצטרף לדיווח קיים במקום לפתוח חדש.',
                  style: AppTheme.bodySmall.copyWith(color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 14),
                ...dupes.map((c) {
                  final preview = (c.description ?? '').trim();
                  final short = preview.length > 90 ? '${preview.substring(0, 90)}…' : preview;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceElevated,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'דיווח #${c.id}',
                            style: AppTheme.labelMedium.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            short.isEmpty ? '(ללא תיאור)' : short,
                            style: AppTheme.bodySmall.copyWith(color: AppTheme.textSecondary),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${c.distanceMeters.round()} מ׳ • התאמה ${(c.duplicateScore * 100).round()}%',
                            style: AppTheme.labelSmall.copyWith(color: AppTheme.textTertiary),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('ביטול'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('המשך בכל זאת'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _performReportInsert() async {
    final user = supabase.auth.currentUser;
    if (user == null || _selectedLocation == null || _priority == null) return;

    String? imageUrl;
    if (_imageFile != null) {
      final ext = _imageFile!.path.split('.').last;
      final path = "reports/${user.id}/${DateTime.now().millisecondsSinceEpoch}.$ext";

      await supabase.storage.from('reports').upload(path, _imageFile!);
      imageUrl = supabase.storage.from('reports').getPublicUrl(path);
    }

    await supabase.from('reports').insert({
      'user_id': user.id,
      'reporter_email': user.email,
      'description': _descriptionController.text,
      'priority': _priority,
      'category': _selectedCategory,
      'image_url': imageUrl,
      'latitude': _selectedLocation!.latitude,
      'longitude': _selectedLocation!.longitude,
    });

    if (!mounted) return;
    _showSuccessDialog();
  }

  Future<void> _runAssistantAnalysis({bool silent = false}) async {
    if (_isAnalyzingAssistant) return;
    setState(() => _isAnalyzingAssistant = true);

    // Small delay to make the analysis state visible to user.
    await Future<void>.delayed(const Duration(milliseconds: 280));

    final insight = _reportAssistant.analyze(
      description: _descriptionController.text,
      hasImage: _imageFile != null,
      hasLocation: _selectedLocation != null,
      categoryId: _selectedCategory,
      priority: _priority,
      aiSuggestionCount: _aiSuggestions.length,
      hasSeverityAnalysis: _severityAnalysis != null,
      address: _address,
    );

    if (!mounted) return;
    setState(() {
      _assistantInsight = insight;
      _isAnalyzingAssistant = false;
    });

    if (!silent) {
      final msg = insight.isReadyToSubmit
          ? 'AI Assistant: הדיווח נראה מוכן לשליחה'
          : 'AI Assistant: נמצאו שיפורים מומלצים לפני שליחה';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: insight.isReadyToSubmit ? AppTheme.success : AppTheme.warning,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _openAssistantPanel() async {
    await _runAssistantAnalysis(silent: true);
    if (!mounted || _assistantInsight == null) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppTheme.radiusXL),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.border,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'AI Assistant',
                  style: AppTheme.headlineMedium,
                ),
                const SizedBox(height: 12),
                _buildAssistantInsightCard(_assistantInsight!),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openComposerPanel() {
    final draft = _composer.compose(
      userText: _descriptionController.text,
      address: _address,
      categoryId: _selectedCategory,
      priority: _priority,
      hasImage: _imageFile != null,
    );

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppTheme.radiusXL),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.border,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF9B6DFF), Color(0xFF00A86B)],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.edit_note_rounded, color: Colors.white),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'AI Report Composer',
                        style: AppTheme.headlineMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceElevated,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: Text(
                    draft.composedText,
                    style: AppTheme.bodySmall.copyWith(color: AppTheme.textSecondary),
                  ),
                ),
                if (draft.followUpQuestions.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(
                    'שאלות השלמה מומלצות:',
                    style: AppTheme.titleMedium.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  ...draft.followUpQuestions.map(
                    (q) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 5),
                            child: Icon(Icons.help_outline_rounded, size: 18, color: AppTheme.primary),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              q,
                              style: AppTheme.bodySmall.copyWith(color: AppTheme.textSecondary),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.textMedium,
                          side: const BorderSide(color: AppTheme.border),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text('סגור'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          setState(() => _descriptionController.text = draft.composedText);
                          Navigator.pop(context);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text('החל על התיאור'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(AppTheme.radiusXL),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: AppTheme.primarySoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: AppTheme.primary,
                  size: 44,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'הדיווח נשלח!',
                style: AppTheme.headlineLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'תודה שעזרתם לשפר את העיר',
                style: AppTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: AppTheme.primary,
                  borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                ),
                child: Text(
                  '+10 נקודות',
                  style: AppTheme.labelMedium.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 28),
              ElegantButton(
                text: 'חזרה לבית',
                icon: Icons.home_rounded,
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: AppTheme.textOnPrimary, size: 18),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: AppTheme.bodyMedium.copyWith(color: AppTheme.textOnPrimary),
              ),
            ),
          ],
        ),
        backgroundColor: AppTheme.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusMD),
        ),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  void _nextStep() {
    if (_currentStep < 2) {
      if (_currentStep == 0 && _selectedLocation == null) {
        _showErrorSnackBar('אנא בחרו מיקום על המפה');
        return;
      }
      setState(() => _currentStep++);
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _previousStep() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: Column(
          children: [
            // App Bar
            _buildAppBar(),
            
            // Step indicator
            _buildStepIndicator(),
            
            // Content
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _buildLocationStep(),
                  _buildDetailsStep(),
                  _buildReviewStep(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return Container(
      padding: EdgeInsets.fromLTRB(
        12, 
        MediaQuery.of(context).padding.top + 8, 
        20, 
        12,
      ),
      child: Row(
        children: [
          // Back button
          GestureDetector(
            onTap: _currentStep > 0 ? _previousStep : () => Navigator.pop(context),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(AppTheme.radiusMD),
                border: Border.all(color: AppTheme.border, width: 1),
              ),
              child: Icon(
                _currentStep > 0 ? Icons.arrow_back_rounded : Icons.close_rounded,
                color: AppTheme.textSecondary,
                size: 20,
              ),
            ),
          ),
          
          const SizedBox(width: 16),
          
          // Title
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'דיווח חדש',
                  style: AppTheme.headlineMedium,
                ),
                Text(
                  'שלב ${_currentStep + 1} מתוך 3',
                  style: AppTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepIndicator() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(
        children: List.generate(3, (index) {
          final isActive = index <= _currentStep;
          final isCurrent = index == _currentStep;
          
          return Expanded(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: isActive ? AppTheme.primary : AppTheme.surfaceElevated,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: isActive && !isCurrent
                              ? const Icon(
                                  Icons.check_rounded,
                                  color: Colors.white,
                                  size: 18,
                                )
                              : Text(
                                  '${index + 1}',
                                  style: AppTheme.labelMedium.copyWith(
                                    color: isActive 
                                        ? Colors.white 
                                        : AppTheme.textTertiary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _stepTitles[index],
                        style: AppTheme.labelSmall.copyWith(
                          color: isActive ? AppTheme.primary : AppTheme.textTertiary,
                          fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                // Connector line
                if (index < 2)
                  Expanded(
                    child: Container(
                      height: 3,
                      margin: const EdgeInsets.only(bottom: 24),
                      decoration: BoxDecoration(
                        color: index < _currentStep 
                            ? AppTheme.primary 
                            : AppTheme.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildLocationStep() {
    return Column(
      children: [
        // Header
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'היכן המפגע?',
                style: AppTheme.headlineMedium,
              ),
              const SizedBox(height: 4),
              Text(
                'לחצו על המפה או השתמשו במיקום הנוכחי',
                style: AppTheme.bodySmall,
              ),
            ],
          ),
        ),
        
        // Map
        Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppTheme.radiusXL),
              border: Border.all(color: AppTheme.border, width: 1),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: _beershebaCenter,
                    zoom: 14,
                  ),
                  onTap: (latLng) {
                    setState(() => _selectedLocation = latLng);
                    _getAddressFromLatLng(latLng);
                  },
                  markers: _selectedLocation != null
                      ? {
                          Marker(
                            markerId: const MarkerId("selected"),
                            position: _selectedLocation!,
                          ),
                        }
                      : {},
                  onMapCreated: (controller) => _mapController = controller,
                  myLocationEnabled: true,
                  myLocationButtonEnabled: false,
                  zoomControlsEnabled: false,
                ),
                
                // Location button
                Positioned(
                  bottom: 16,
                  right: 16,
                  child: GestureDetector(
                    onTap: _getCurrentLocation,
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(AppTheme.radiusMD),
                        border: Border.all(color: AppTheme.border, width: 1),
                        boxShadow: AppTheme.shadowMD,
                      ),
                      child: const Icon(
                        Icons.my_location_rounded,
                        color: AppTheme.accent,
                        size: 22,
                      ),
                    ),
                  ),
                ),
                
                // Address display
                if (_address != null)
                  Positioned(
                    top: 16,
                    left: 16,
                    right: 16,
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(AppTheme.radiusMD),
                        border: Border.all(color: AppTheme.border, width: 1),
                        boxShadow: AppTheme.shadowSM,
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppTheme.accentSoft,
                              borderRadius: BorderRadius.circular(AppTheme.radiusSM),
                            ),
                            child: const Icon(
                              Icons.location_on_rounded,
                              color: AppTheme.accent,
                              size: 16,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _address!,
                              style: AppTheme.bodyMedium.copyWith(
                                color: AppTheme.textPrimary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        
        // Next button
        Padding(
          padding: const EdgeInsets.all(20),
          child: ElegantButton(
            text: 'המשך',
            icon: Icons.arrow_forward_rounded,
            isAccent: true,
            onPressed: _selectedLocation != null ? _nextStep : null,
          ),
        ),
      ],
    );
  }

  Widget _buildDetailsStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ספרו לנו עוד',
                      style: AppTheme.headlineMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'פרטים נוספים יעזרו לנו לטפל במפגע מהר יותר',
                      style: AppTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: _openAssistantPanel,
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF9B6DFF), Color(0xFF00A86B)],
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF9B6DFF).withOpacity(0.28),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.auto_awesome_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          
          // Image FIRST - so AI can analyze and update priority
          Row(
            children: [
              Text(
                'תמונה',
                style: AppTheme.headlineSmall,
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(AppTheme.radiusSM),
                ),
                child: Text(
                  'אופציונלי',
                  style: AppTheme.labelSmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          
          if (_imageFile == null)
            GestureDetector(
              onTap: _showImageSourceDialog,
              child: Container(
                width: double.infinity,
                height: 140,
                decoration: BoxDecoration(
                  color: AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(AppTheme.radiusLG),
                  border: Border.all(
                    color: AppTheme.border,
                    width: 1,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.accentSoft,
                        borderRadius: BorderRadius.circular(AppTheme.radiusMD),
                      ),
                      child: Icon(
                        Icons.add_photo_alternate_outlined,
                        size: 28,
                        color: AppTheme.accent,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'הוסיפו תמונה',
                      style: AppTheme.labelLarge.copyWith(
                        color: AppTheme.accent,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.auto_awesome,
                          size: 14,
                          color: AppTheme.accent.withOpacity(0.7),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'AI יזהה קטגוריה ודחיפות',
                          style: AppTheme.labelSmall.copyWith(
                            color: AppTheme.accent.withOpacity(0.7),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            )
          else
            Column(
              children: [
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppTheme.radiusLG),
                      child: Image.file(
                        _imageFile!,
                        width: double.infinity,
                        height: 180,
                        fit: BoxFit.cover,
                      ),
                    ),
                    Positioned(
                      top: 10,
                      right: 10,
                      child: GestureDetector(
                        onTap: () => setState(() {
                          _imageFile = null;
                          _aiSuggestions = [];
                          _selectedCategory = null;
                        }),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppTheme.error,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close_rounded,
                            color: AppTheme.textOnPrimary,
                            size: 18,
                          ),
                        ),
                      ),
                    ),
                    // AI Badge
                    Positioned(
                      bottom: 10,
                      left: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              const Color(0xFF9B6DFF),
                              const Color(0xFF00A86B),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF9B6DFF).withOpacity(0.4),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.auto_awesome,
                              color: Colors.white,
                              size: 14,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'AI מנתח',
                              style: AppTheme.labelSmall.copyWith(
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
                const SizedBox(height: 16),
                // AI Category Suggestions
                _buildAICategorySuggestions(),
                
                // Severity Analysis Card
                if (_severityAnalysis != null || _isAnalyzingSeverity) ...[
                  const SizedBox(height: 20),
                  _buildSeverityAnalysisSection(),
                ],
              ],
            ),
          
          const SizedBox(height: 28),
          
          // Manual category selector (when no image)
          if (_imageFile == null && _aiSuggestions.isEmpty) ...[
            _buildManualCategorySelector(),
            const SizedBox(height: 28),
          ],
          
          // Priority - appears after image so AI can auto-fill
          Row(
            children: [
              Text(
                'רמת דחיפות',
                style: AppTheme.headlineSmall,
              ),
              if (_severityAnalysis != null && _priority != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFF9B6DFF).withOpacity(0.15),
                        const Color(0xFF00A86B).withOpacity(0.1),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(AppTheme.radiusSM),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.auto_awesome,
                        size: 12,
                        color: const Color(0xFF9B6DFF),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'נבחר ע"י AI',
                        style: AppTheme.labelSmall.copyWith(
                          color: const Color(0xFF9B6DFF),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 4),
          Text(
            _severityAnalysis != null 
                ? 'AI בחר עבורך - אפשר לשנות אם צריך'
                : 'בחרו את רמת החומרה של המפגע',
            style: AppTheme.bodySmall,
          ),
          const SizedBox(height: 14),
          PrioritySelector(
            value: _priority,
            onChanged: (value) => setState(() => _priority = value),
          ),
          const SizedBox(height: 28),
          
          // Description + Composer button
          Row(
            children: [
              Expanded(
                child: PremiumTextField(
                  controller: _descriptionController,
                  label: 'תיאור המפגע',
                  hint: 'למשל: בור בכביש, תאורה לא פועלת...',
                  prefixIcon: Icons.description_outlined,
                  maxLines: 4,
                ),
              ),
              const SizedBox(width: 12),
              GestureDetector(
                onTap: _openComposerPanel,
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.border),
                    boxShadow: AppTheme.shadowSM,
                  ),
                  child: const Icon(
                    Icons.edit_rounded,
                    color: Color(0xFF9B6DFF),
                    size: 22,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          
          ElegantButton(
            text: 'המשך לסיכום',
            icon: Icons.arrow_forward_rounded,
            isAccent: true,
            onPressed: _priority != null ? _nextStep : null,
          ),
        ],
      ),
    );
  }

  Widget _buildAssistantInsightCard(ReportAssistantInsight insight) {
    final scoreColor = insight.qualityScore >= 80
        ? AppTheme.success
        : insight.qualityScore >= 60
            ? AppTheme.warning
            : AppTheme.error;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: scoreColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'ציון איכות: ${insight.qualityScore}/100',
                  style: AppTheme.labelMedium.copyWith(
                    color: scoreColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'ביטחון: ${(insight.confidence * 100).toStringAsFixed(0)}%',
                  textAlign: TextAlign.end,
                  style: AppTheme.labelSmall.copyWith(color: AppTheme.textTertiary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            insight.shortSummary,
            style: AppTheme.bodySmall.copyWith(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildAssistantPill(
                icon: insight.isReadyToSubmit ? Icons.check_circle : Icons.pending_actions,
                text: insight.isReadyToSubmit ? 'מוכן לשליחה' : 'דורש שיפור',
                color: insight.isReadyToSubmit ? AppTheme.success : AppTheme.warning,
              ),
              _buildAssistantPill(
                icon: Icons.schedule_rounded,
                text: 'ETA: ${insight.estimatedResolutionHours} שעות',
                color: AppTheme.info,
              ),
            ],
          ),
          if (insight.improvements.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'שיפורים מומלצים:',
              style: AppTheme.labelMedium.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            ...insight.improvements.take(3).map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 5),
                      child: Icon(Icons.fiber_manual_record, size: 8, color: AppTheme.warning),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        item,
                        style: AppTheme.bodySmall.copyWith(color: AppTheme.textSecondary),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAssistantPill({
    required IconData icon,
    required String text,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            text,
            style: AppTheme.labelSmall.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'הכל נראה טוב?',
            style: AppTheme.headlineMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'בדקו את הפרטים ולחצו על שליחה',
            style: AppTheme.bodySmall,
          ),
          const SizedBox(height: 24),
          
          // Summary card
          Container(
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(AppTheme.radiusLG),
              border: Border.all(color: AppTheme.border, width: 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Image
                if (_imageFile != null)
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(AppTheme.radiusLG - 1),
                    ),
                    child: Image.file(
                      _imageFile!,
                      width: double.infinity,
                      height: 160,
                      fit: BoxFit.cover,
                    ),
                  ),
                
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      // Location
                      _buildReviewItem(
                        icon: Icons.location_on_outlined,
                        label: 'מיקום',
                        value: _address ?? 'כתובת לא זמינה',
                      ),
                      _buildDivider(),
                      
                      // Description
                      _buildReviewItem(
                        icon: Icons.description_outlined,
                        label: 'תיאור',
                        value: _descriptionController.text.isNotEmpty
                            ? _descriptionController.text
                            : 'ללא תיאור',
                      ),
                      _buildDivider(),
                      
                      // Priority
                      _buildReviewItem(
                        icon: Icons.flag_outlined,
                        label: 'דחיפות',
                        value: _getPriorityLabel(_priority),
                        valueColor: _getPriorityColor(_priority),
                      ),
                      if (_selectedCategory != null) ...[
                        _buildDivider(),
                        // Category
                        _buildReviewItem(
                          icon: Icons.category_outlined,
                          label: 'קטגוריה (AI)',
                          value: _getCategoryName(_selectedCategory),
                          valueColor: _getCategoryColor(_selectedCategory),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 20),
          
          // Info card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.infoSoft,
              borderRadius: BorderRadius.circular(AppTheme.radiusMD),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  color: AppTheme.info,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'הדיווח יועבר לטיפול העירייה',
                    style: AppTheme.bodySmall.copyWith(
                      color: AppTheme.info,
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 24),
          
          ElegantButton(
            text: 'שליחת דיווח',
            icon: Icons.send_rounded,
            isAccent: true,
            onPressed: _isSubmitting ? null : _submitReport,
            isLoading: _isSubmitting,
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Divider(
        color: AppTheme.border,
        height: 1,
      ),
    );
  }

  Widget _buildReviewItem({
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppTheme.surfaceElevated,
            borderRadius: BorderRadius.circular(AppTheme.radiusSM),
          ),
          child: Icon(icon, color: AppTheme.textSecondary, size: 18),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: AppTheme.labelSmall,
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: AppTheme.bodyMedium.copyWith(
                  color: valueColor ?? AppTheme.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _getPriorityLabel(String? priority) {
    switch (priority) {
      case 'Low':
        return 'נמוכה';
      case 'Medium':
        return 'בינונית';
      case 'High':
        return 'גבוהה';
      default:
        return 'לא נבחר';
    }
  }

  Color _getPriorityColor(String? priority) {
    switch (priority) {
      case 'Low':
        return AppTheme.success;
      case 'Medium':
        return AppTheme.warning;
      case 'High':
        return AppTheme.error;
      default:
        return AppTheme.textTertiary;
    }
  }
  
  // ═══════════════════════════════════════════════════════════════════════════
  // 🧠 CV SEVERITY ANALYSIS UI
  // ═══════════════════════════════════════════════════════════════════════════
  
  Widget _buildSeverityAnalysisSection() {
    if (_isAnalyzingSeverity) {
      return const SeverityAnalysisLoading();
    }
    
    if (_severityAnalysis != null) {
      return SeverityAnalysisCard(
        analysis: _severityAnalysis!,
        // Priority is auto-filled, no need for manual acceptance
      );
    }
    
    return const SizedBox.shrink();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 🤖 AI CATEGORY SUGGESTIONS UI
  // ═══════════════════════════════════════════════════════════════════════════
  
  Widget _buildAICategorySuggestions() {
    if (_isAnalyzingImage) {
      return _buildAnalyzingAnimation();
    }
    
    if (_aiSuggestions.isEmpty) {
      return _buildManualCategorySelector();
    }
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // AI Header
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFF9B6DFF).withOpacity(0.15),
                    const Color(0xFF00A86B).withOpacity(0.1),
                  ],
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.auto_awesome,
                color: Color(0xFF9B6DFF),
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'AI זיהה קטגוריה',
                  style: AppTheme.headlineSmall.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'בחרו קטגוריה מהרשימה',
                  style: AppTheme.bodySmall,
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 14),
        
        // Suggestions chips
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _aiSuggestions.map((suggestion) {
            final isSelected = _selectedCategory == suggestion.category.id;
            final categoryColor = Color(suggestion.category.color);
            
            return GestureDetector(
              onTap: () => setState(() => _selectedCategory = suggestion.category.id),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  gradient: isSelected
                      ? LinearGradient(
                          colors: [categoryColor, categoryColor.withOpacity(0.8)],
                        )
                      : null,
                  color: isSelected ? null : categoryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected ? categoryColor : categoryColor.withOpacity(0.3),
                    width: isSelected ? 2 : 1,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: categoryColor.withOpacity(0.35),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      suggestion.category.icon,
                      style: const TextStyle(fontSize: 16),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      suggestion.category.name,
                      style: AppTheme.labelLarge.copyWith(
                        color: isSelected ? Colors.white : categoryColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: isSelected 
                            ? Colors.white.withOpacity(0.25) 
                            : categoryColor.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${suggestion.confidence.toInt()}%',
                        style: AppTheme.labelSmall.copyWith(
                          color: isSelected ? Colors.white : categoryColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (isSelected) ...[
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.check_circle_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ],
                  ],
                ),
              ),
            );
          }).toList(),
        ),
        
        const SizedBox(height: 12),
        
        // Manual selection option
        GestureDetector(
          onTap: () => _showAllCategoriesDialog(),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.surfaceElevated,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.tune_rounded,
                  size: 16,
                  color: AppTheme.textSecondary,
                ),
                const SizedBox(width: 6),
                Text(
                  'בחירה ידנית',
                  style: AppTheme.labelMedium,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
  
  Widget _buildAnalyzingAnimation() {
    return AnimatedBuilder(
      animation: _aiPulseAnimation,
      builder: (context, child) {
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                const Color(0xFF9B6DFF).withOpacity(0.08),
                const Color(0xFF00A86B).withOpacity(0.05),
              ],
            ),
            borderRadius: BorderRadius.circular(AppTheme.radiusLG),
            border: Border.all(
              color: const Color(0xFF9B6DFF).withOpacity(0.2),
            ),
          ),
          child: Row(
            children: [
              Transform.scale(
                scale: _aiPulseAnimation.value,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFF9B6DFF),
                        const Color(0xFF00A86B),
                      ],
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF9B6DFF).withOpacity(0.4),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.auto_awesome,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'AI מנתח את התמונה...',
                      style: AppTheme.headlineSmall.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'מזהה אוטומטית את סוג המפגע',
                      style: AppTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation(
                    const Color(0xFF9B6DFF),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
  
  Widget _buildManualCategorySelector() {
    final categories = AICategoryService.categories.values.toList();
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'קטגוריה',
          style: AppTheme.headlineSmall,
        ),
        const SizedBox(height: 4),
        Text(
          'בחרו את סוג המפגע',
          style: AppTheme.bodySmall,
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: categories.map((category) {
            final isSelected = _selectedCategory == category.id;
            final categoryColor = Color(category.color);
            
            return GestureDetector(
              onTap: () => setState(() => _selectedCategory = category.id),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  gradient: isSelected
                      ? LinearGradient(
                          colors: [categoryColor, categoryColor.withOpacity(0.8)],
                        )
                      : null,
                  color: isSelected ? null : categoryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected ? categoryColor : categoryColor.withOpacity(0.3),
                    width: isSelected ? 2 : 1,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: categoryColor.withOpacity(0.35),
                            blurRadius: 12,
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
                      style: const TextStyle(fontSize: 16),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      category.name,
                      style: AppTheme.labelLarge.copyWith(
                        color: isSelected ? Colors.white : categoryColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (isSelected) ...[
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.check_circle_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ],
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
  
  void _showAllCategoriesDialog() {
    final categories = AICategoryService.categories.values.toList();
    
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppTheme.radiusXL),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: AppTheme.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Text(
              'בחירת קטגוריה',
              style: AppTheme.headlineMedium,
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: categories.map((category) {
                final categoryColor = Color(category.color);
                
                return GestureDetector(
                  onTap: () {
                    setState(() => _selectedCategory = category.id);
                    Navigator.pop(context);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: categoryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: categoryColor.withOpacity(0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          category.icon,
                          style: const TextStyle(fontSize: 18),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          category.name,
                          style: AppTheme.labelLarge.copyWith(
                            color: categoryColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            SizedBox(height: MediaQuery.of(context).padding.bottom + 16),
          ],
        ),
      ),
    );
  }
  
  String _getCategoryName(String? categoryId) {
    if (categoryId == null) return 'לא נבחר';
    final category = AICategoryService.categories[categoryId];
    return category != null ? '${category.icon} ${category.name}' : 'לא נבחר';
  }
  
  Color _getCategoryColor(String? categoryId) {
    if (categoryId == null) return AppTheme.textTertiary;
    final category = AICategoryService.categories[categoryId];
    return category != null ? Color(category.color) : AppTheme.textTertiary;
  }
}
