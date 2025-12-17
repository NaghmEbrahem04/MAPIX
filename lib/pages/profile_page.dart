import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:io';
import 'dart:ui';
import 'package:image_picker/image_picker.dart';
import '../theme/app_theme.dart';
import '../widgets/premium_components.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage>
    with TickerProviderStateMixin {
  final _usernameController = TextEditingController();
  File? _imageFile;
  String? _avatarUrl;
  int _reportsCount = 0;
  int _completedCount = 0;
  int _inProgressCount = 0;
  bool _isLoading = true;
  bool _isSaving = false;
  
  final SupabaseClient supabase = Supabase.instance.client;
  late AnimationController _fadeController;
  late AnimationController _headerController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _headerAnimation;

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _loadProfile();
  }

  void _initAnimations() {
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _headerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    
    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeOut),
    );
    _headerAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _headerController,
        curve: const Interval(0, 0.6, curve: Curves.easeOutCubic),
      ),
    );
    
    _fadeController.forward();
    _headerController.forward();
  }

  Future<void> _loadProfile() async {
    final user = supabase.auth.currentUser;
    if (user == null) return;

    try {
      final profileResponse = await supabase
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      final reportsResponse = await supabase
          .from('reports')
          .select('id, status')
          .eq('user_id', user.id);

      final reports = reportsResponse as List;
      final completed = reports.where((r) => r['status'] == 'completed').length;
      final inProgress = reports.where((r) => r['status'] == 'in_progress').length;

      if (mounted) {
        setState(() {
          if (profileResponse != null) {
            final data = profileResponse as Map<String, dynamic>;
            _usernameController.text = data['username'] ?? '';
            _avatarUrl = data['avatar_url'];
          }
          _reportsCount = reports.length;
          _completedCount = completed;
          _inProgressCount = inProgress;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 500,
      maxHeight: 500,
      imageQuality: 85,
    );
    if (pickedFile != null) {
      setState(() {
        _imageFile = File(pickedFile.path);
        _avatarUrl = null;
      });
    }
  }

  Future<void> _saveProfile() async {
    final user = supabase.auth.currentUser;
    if (user == null) return;

    setState(() => _isSaving = true);

    try {
      String? imageUrl = _avatarUrl;

      if (_imageFile != null) {
        final fileExt = _imageFile!.path.split('.').last;
        final filePath = 'avatars/${user.id}/profile.$fileExt';

        try {
          await supabase.storage.from('avatars').remove([filePath]);
        } catch (_) {}

        await supabase.storage.from('avatars').upload(filePath, _imageFile!);
        imageUrl = supabase.storage.from('avatars').getPublicUrl(filePath);
      }

      await supabase.from('profiles').upsert({
        'id': user.id,
        'username': _usernameController.text,
        'avatar_url': imageUrl,
      });

      setState(() {
        _avatarUrl = imageUrl;
        _imageFile = null;
      });

      _showSuccessSnackBar('הפרופיל נשמר בהצלחה! ✨');
    } catch (e) {
      _showErrorSnackBar('אירעה שגיאה בשמירת הפרופיל');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_circle_outline, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 12),
            Text(message),
          ],
        ),
        backgroundColor: AppTheme.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        margin: const EdgeInsets.all(16),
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
            Text(message),
          ],
        ),
        backgroundColor: AppTheme.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  String _getUserLevel() {
    if (_reportsCount >= 50) return 'מומחה';
    if (_reportsCount >= 20) return 'מנוסה';
    if (_reportsCount >= 10) return 'פעיל';
    if (_reportsCount >= 5) return 'חדש';
    return 'מתחיל';
  }

  String _getLevelEmoji() {
    if (_reportsCount >= 50) return '🏆';
    if (_reportsCount >= 20) return '⭐';
    if (_reportsCount >= 10) return '🌟';
    if (_reportsCount >= 5) return '🌱';
    return '🔰';
  }

  Color _getLevelColor() {
    if (_reportsCount >= 50) return AppTheme.gold;
    if (_reportsCount >= 20) return AppTheme.secondary;
    if (_reportsCount >= 10) return AppTheme.primary;
    if (_reportsCount >= 5) return AppTheme.success;
    return AppTheme.textMedium;
  }

  int _getPoints() => _reportsCount * 10 + _completedCount * 5;

  @override
  void dispose() {
    _fadeController.dispose();
    _headerController.dispose();
    _usernameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = supabase.auth.currentUser;

    return Scaffold(
      backgroundColor: AppTheme.light,
      body: _isLoading
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(color: AppTheme.primary),
                  const SizedBox(height: 16),
                  Text(
                    'טוען פרופיל...',
                    style: AppTheme.bodyMedium.copyWith(
                      color: AppTheme.textMedium,
                    ),
                  ),
                ],
              ),
            )
          : FadeTransition(
              opacity: _fadeAnimation,
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  // Custom header
                  _buildHeader(),
                  
                  SliverPadding(
                    padding: const EdgeInsets.all(20),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        // Stats cards
                        _buildStatsRow(),
                        const SizedBox(height: 24),
                        
                        // Profile form
                        _buildProfileForm(user),
                        const SizedBox(height: 24),
                        
                        // Achievements section
                        _buildAchievementsSection(),
                        const SizedBox(height: 24),
                        
                        // Save button
                        GradientButton(
                          text: 'שמירת שינויים',
                          icon: Icons.save_rounded,
                          onPressed: _isSaving ? null : _saveProfile,
                          isLoading: _isSaving,
                        ),
                        const SizedBox(height: 40),
                      ]),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildHeader() {
    return SliverAppBar(
      expandedHeight: 300,
      pinned: true,
      backgroundColor: AppTheme.dark,
      leading: IconButton(
        icon: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.15),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 20),
        ),
        onPressed: () => Navigator.pop(context),
      ),
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(
            gradient: AppTheme.cosmicGradient,
          ),
          child: Stack(
            children: [
              // Background decorations
              Positioned(
                top: -80,
                right: -80,
                child: Container(
                  width: 250,
                  height: 250,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppTheme.primary.withOpacity(0.25),
                        AppTheme.primary.withOpacity(0.0),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: -60,
                left: -60,
                child: Container(
                  width: 200,
                  height: 200,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppTheme.secondary.withOpacity(0.2),
                        AppTheme.secondary.withOpacity(0.0),
                      ],
                    ),
                  ),
                ),
              ),
              
              // Grid pattern
              CustomPaint(
                size: Size.infinite,
                painter: _GridPainter(),
              ),
              
              // Profile content
              SafeArea(
                child: AnimatedBuilder(
                  animation: _headerAnimation,
                  builder: (context, child) {
                    return Opacity(
                      opacity: _headerAnimation.value,
                      child: Transform.translate(
                        offset: Offset(0, 30 * (1 - _headerAnimation.value)),
                        child: child,
                      ),
                    );
                  },
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 40),
                        
                        // Avatar
                        GestureDetector(
                          onTap: _pickImage,
                          child: Stack(
                            children: [
                              // Glow ring
                              Container(
                                width: 130,
                                height: 130,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: RadialGradient(
                                    colors: [
                                      _getLevelColor().withOpacity(0.4),
                                      _getLevelColor().withOpacity(0.0),
                                    ],
                                  ),
                                ),
                              ),
                              
                              // Avatar container
                              Positioned.fill(
                                child: Center(
                                  child: Container(
                                    width: 110,
                                    height: 110,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: _imageFile == null && _avatarUrl == null
                                          ? AppTheme.heroGradient
                                          : null,
                                      image: _imageFile != null
                                          ? DecorationImage(
                                              image: FileImage(_imageFile!),
                                              fit: BoxFit.cover,
                                            )
                                          : _avatarUrl != null
                                              ? DecorationImage(
                                                  image: NetworkImage(_avatarUrl!),
                                                  fit: BoxFit.cover,
                                                )
                                              : null,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 4,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: _getLevelColor().withOpacity(0.5),
                                          blurRadius: 30,
                                          spreadRadius: 0,
                                        ),
                                      ],
                                    ),
                                    child: _imageFile == null && _avatarUrl == null
                                        ? const Icon(
                                            Icons.person,
                                            color: Colors.white,
                                            size: 50,
                                          )
                                        : null,
                                  ),
                                ),
                              ),
                              
                              // Edit button
                              Positioned(
                                bottom: 8,
                                right: 8,
                                child: Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    gradient: AppTheme.heroGradient,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white, width: 3),
                                    boxShadow: AppTheme.coloredShadow(AppTheme.primary),
                                  ),
                                  child: const Icon(
                                    Icons.camera_alt_rounded,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        
                        const SizedBox(height: 20),
                        
                        // Level badge
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                _getLevelColor(),
                                _getLevelColor().withOpacity(0.7),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(25),
                            boxShadow: AppTheme.coloredShadow(_getLevelColor()),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _getLevelEmoji(),
                                style: const TextStyle(fontSize: 18),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _getUserLevel(),
                                style: AppTheme.labelLarge.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        
                        const SizedBox(height: 12),
                        
                        // Points display
                        Text(
                          '${_getPoints()} נקודות',
                          style: AppTheme.bodyMedium.copyWith(
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatsRow() {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            icon: Icons.description_rounded,
            value: '$_reportsCount',
            label: 'דיווחים',
            color: AppTheme.primary,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            icon: Icons.check_circle_rounded,
            value: '$_completedCount',
            label: 'הושלמו',
            color: AppTheme.success,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            icon: Icons.timelapse_rounded,
            value: '$_inProgressCount',
            label: 'בטיפול',
            color: AppTheme.warning,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
  }) {
    return PremiumCard(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [color.withOpacity(0.15), color.withOpacity(0.08)],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: AppTheme.headlineMedium.copyWith(
              color: AppTheme.textDark,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: AppTheme.labelSmall.copyWith(
              color: AppTheme.textMedium,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileForm(User? user) {
    return PremiumCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: AppTheme.heroGradient,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.person_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'פרטים אישיים',
                style: AppTheme.headlineSmall.copyWith(
                  color: AppTheme.textDark,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          
          PremiumTextField(
            controller: _usernameController,
            label: 'שם משתמש',
            hint: 'הכניסו את שמכם',
            prefixIcon: Icons.badge_outlined,
          ),
          const SizedBox(height: 16),
          
          // Email (read-only)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'אימייל',
                style: AppTheme.labelMedium.copyWith(
                  color: AppTheme.textDark,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.lightElevated,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.email_outlined,
                      color: AppTheme.textLight,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        user?.email ?? 'לא זמין',
                        style: AppTheme.bodyMedium.copyWith(
                          color: AppTheme.textDark,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppTheme.textLight.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.lock_outline,
                            color: AppTheme.textLight,
                            size: 14,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'קבוע',
                            style: AppTheme.labelSmall.copyWith(
                              color: AppTheme.textLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAchievementsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                gradient: AppTheme.sunsetGradient,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.emoji_events_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'הישגים',
              style: AppTheme.headlineSmall.copyWith(
                color: AppTheme.textDark,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.primarySoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${_getUnlockedAchievements()}/5',
                style: AppTheme.labelMedium.copyWith(
                  color: AppTheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        
        AchievementCard(
          title: 'דיווח ראשון',
          description: 'שלחו את הדיווח הראשון שלכם',
          icon: Icons.flag_rounded,
          color: AppTheme.success,
          isUnlocked: _reportsCount >= 1,
          progress: _reportsCount >= 1 ? 1 : 0,
          total: 1,
        ),
        const SizedBox(height: 12),
        
        AchievementCard(
          title: 'אזרח פעיל',
          description: 'שלחו 5 דיווחים',
          icon: Icons.verified_rounded,
          color: AppTheme.primary,
          isUnlocked: _reportsCount >= 5,
          progress: _reportsCount.clamp(0, 5),
          total: 5,
        ),
        const SizedBox(height: 12),
        
        AchievementCard(
          title: 'שומר העיר',
          description: 'שלחו 20 דיווחים',
          icon: Icons.shield_rounded,
          color: AppTheme.secondary,
          isUnlocked: _reportsCount >= 20,
          progress: _reportsCount.clamp(0, 20),
          total: 20,
        ),
        const SizedBox(height: 12),
        
        AchievementCard(
          title: 'מומחה קהילתי',
          description: 'שלחו 50 דיווחים והפכו למומחה',
          icon: Icons.workspace_premium_rounded,
          color: AppTheme.gold,
          isUnlocked: _reportsCount >= 50,
          progress: _reportsCount.clamp(0, 50),
          total: 50,
        ),
        const SizedBox(height: 12),
        
        AchievementCard(
          title: 'עושה שינוי',
          description: '10 מהדיווחים שלכם טופלו',
          icon: Icons.auto_awesome_rounded,
          color: AppTheme.accent,
          isUnlocked: _completedCount >= 10,
          progress: _completedCount.clamp(0, 10),
          total: 10,
        ),
      ],
    );
  }

  int _getUnlockedAchievements() {
    int count = 0;
    if (_reportsCount >= 1) count++;
    if (_reportsCount >= 5) count++;
    if (_reportsCount >= 20) count++;
    if (_reportsCount >= 50) count++;
    if (_completedCount >= 10) count++;
    return count;
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.03)
      ..strokeWidth = 1;

    const spacing = 35.0;
    
    for (double x = 0; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
