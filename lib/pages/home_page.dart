import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../theme/app_theme.dart';
import '../widgets/premium_components.dart';
import 'auth_page.dart';
import 'profile_page.dart';
import 'report_page.dart';
import 'leaderboard_page.dart';
import 'my_reports_page.dart';
import 'citizen_missions_page.dart';
import 'neighborhood_ai_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with TickerProviderStateMixin {
  final SupabaseClient supabase = Supabase.instance.client;
  
  String? _avatarUrl;
  String? _username;
  int _userReportsCount = 0;
  int _completedReports = 0;
  int _pendingReports = 0;
  int _currentIndex = 0;
  
  late AnimationController _fadeController;
  late AnimationController _staggerController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    
    _staggerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );
    
    _fadeController.forward();
    _staggerController.forward();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final user = supabase.auth.currentUser;
    if (user == null) return;

    try {
      final profileResponse = await supabase
          .from('profiles')
          .select('avatar_url, username')
          .eq('id', user.id)
          .maybeSingle();

      final reportsResponse = await supabase
          .from('reports')
          .select('id, status')
          .eq('user_id', user.id);

      if (mounted) {
        setState(() {
          if (profileResponse != null) {
            _avatarUrl = profileResponse['avatar_url'];
            _username = profileResponse['username'];
          }
          final reports = reportsResponse as List;
          _userReportsCount = reports.length;
          _completedReports = reports.where((r) => r['status'] == 'completed').length;
          _pendingReports = reports.where((r) => r['status'] == 'pending').length;
        });
      }
    } catch (e) {
      // Handle error silently
    }
  }

  Future<void> _signOut() async {
    await supabase.auth.signOut();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const AuthPage()),
    );
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'בוקר טוב';
    if (hour < 17) return 'צהריים טובים';
    if (hour < 21) return 'ערב טוב';
    return 'לילה טוב';
  }

  String _getUserLevel() {
    if (_userReportsCount >= 50) return 'מומחה';
    if (_userReportsCount >= 20) return 'מנוסה';
    if (_userReportsCount >= 10) return 'פעיל';
    if (_userReportsCount >= 5) return 'חדש';
    return 'מתחיל';
  }

  int _getNextLevelTarget() {
    if (_userReportsCount >= 50) return 100;
    if (_userReportsCount >= 20) return 50;
    if (_userReportsCount >= 10) return 20;
    if (_userReportsCount >= 5) return 10;
    return 5;
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _staggerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = supabase.auth.currentUser;

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // Premium Header
            SliverToBoxAdapter(
              child: _buildPremiumHeader(user),
            ),
            
            // Content
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  const SizedBox(height: 10),
                  
                  // User Profile Card (like reference image)
                  _buildUserProfileCard(),
                  
                  const SizedBox(height: 26),
                  
                  // Action Cards Row
                  _buildActionCardsRow(),
                  
                  const SizedBox(height: 30),
                  
                  // My Tasks Section
                  _buildMyTasksSection(),
                  
                  const SizedBox(height: 30),
                  
                  // Stats Grid
                  _buildStatsGrid(),
                  
                  const SizedBox(height: 30),
                  
                  // Progress & Achievements
                  _buildProgressSection(),
                  
                  const SizedBox(height: 130),
                ]),
              ),
            ),
          ],
        ),
      ),
      extendBody: true,
      floatingActionButton: _buildPremiumFAB(),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: _buildPremiumBottomNav(),
    );
  }

  Widget _buildPremiumHeader(User? user) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        24, 
        MediaQuery.of(context).padding.top + 22, 
        24, 
        22,
      ),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        boxShadow: AppTheme.shadowXS,
      ),
      child: Row(
        children: [
          // Avatar with online indicator
          GestureDetector(
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfilePage()),
              );
              _loadUserData();
            },
            child: Stack(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    gradient: AppTheme.softGradient,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppTheme.primary.withOpacity(0.18),
                      width: 2,
                    ),
                    boxShadow: AppTheme.shadowSM,
                  ),
                  child: _avatarUrl != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.network(
                            _avatarUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _buildAvatarPlaceholder(),
                          ),
                        )
                      : _buildAvatarPlaceholder(),
                ),
                // Online indicator
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    width: 15,
                    height: 15,
                    decoration: BoxDecoration(
                      color: AppTheme.online,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppTheme.surface, width: 2.5),
                      boxShadow: AppTheme.glowEffect(AppTheme.online, intensity: 0.5),
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(width: 16),
          
          // Greeting & Name
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      _getGreeting(),
                      style: AppTheme.bodySmall.copyWith(
                        color: AppTheme.textTertiary,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Text('👋', style: TextStyle(fontSize: 14)),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  _username ?? user?.email?.split('@').first ?? 'משתמש',
                  style: AppTheme.headlineMedium.copyWith(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          
          // Action buttons
          _buildHeaderIconButton(Icons.notifications_outlined, () {}),
          const SizedBox(width: 12),
          _buildHeaderIconButton(Icons.logout_rounded, _signOut),
        ],
      ),
    );
  }

  Widget _buildAvatarPlaceholder() {
    return Center(
      child: Icon(
        Icons.person_rounded,
        color: AppTheme.primary,
        size: 26,
      ),
    );
  }

  Widget _buildHeaderIconButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: AppTheme.surfaceElevated,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: AppTheme.border, width: 1),
        ),
        child: Icon(icon, color: AppTheme.textSecondary, size: 22),
      ),
    );
  }

  Widget _buildUserProfileCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: AppTheme.heroGradient,
        borderRadius: BorderRadius.circular(AppTheme.radiusXL),
        boxShadow: AppTheme.shadowPrimary,
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Status indicator
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: AppTheme.online,
                  borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                  boxShadow: AppTheme.glowEffect(AppTheme.online, intensity: 0.4),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.white.withOpacity(0.6),
                            blurRadius: 5,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      'ONLINE',
                      style: AppTheme.badge.copyWith(
                        color: Colors.white,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              // Level badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.18),
                    width: 1,
                  ),
                ),
                child: Text(
                  _getUserLevel(),
                  style: AppTheme.labelSmall.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 24),
          
          // Main content row
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'מוכנים לדווח?',
                      style: AppTheme.displaySmall.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'שפרו את העיר שלכם עכשיו',
                      style: AppTheme.bodyMedium.copyWith(
                        color: Colors.white.withOpacity(0.78),
                      ),
                    ),
                  ],
                ),
              ),
              
              // Report button
              GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ReportPage()),
                ),
                child: Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.18),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.add_location_alt_rounded,
                    color: AppTheme.primary,
                    size: 34,
                  ),
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 24),
          
          // Stats row
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.10),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: Colors.white.withOpacity(0.10),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                _buildMiniStat('דיווחים', '$_userReportsCount', Icons.description_outlined),
                _buildStatDivider(),
                _buildMiniStat('הושלמו', '$_completedReports', Icons.check_circle_outline),
                _buildStatDivider(),
                _buildMiniStat('ממתינים', '$_pendingReports', Icons.schedule_outlined),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStat(String label, String value, IconData icon) {
    return Expanded(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: Colors.white.withOpacity(0.65), size: 18),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: AppTheme.headlineSmall.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                label,
                style: AppTheme.caption.copyWith(
                  color: Colors.white.withOpacity(0.65),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatDivider() {
    return Container(
      width: 1,
      height: 38,
      color: Colors.white.withOpacity(0.18),
    );
  }

  Widget _buildActionCardsRow() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildActionCard(
                'הדיווחים שלי',
                'צפייה בהיסטוריה',
                Icons.folder_outlined,
                AppTheme.secondary,
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const MyReportsPage()),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: _buildActionCard(
                'לוח מובילים',
                'צפייה בדירוג',
                Icons.emoji_events_outlined,
                AppTheme.accent,
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const LeaderboardPage()),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _buildActionCard(
          'משימות AI לתושב',
          'אימות מפגעים וקבלת נקודות',
          Icons.smart_toy_outlined,
          AppTheme.primary,
          () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CitizenMissionsPage()),
          ),
        ),
        const SizedBox(height: 14),
        _buildActionCard(
          'AI שכונתי חכם',
          'אזורי סיכון ותחזית עומס',
          Icons.insights_rounded,
          AppTheme.warning,
          () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const NeighborhoodAIPage()),
          ),
        ),
      ],
    );
  }

  Widget _buildActionCard(
    String title,
    String subtitle,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(AppTheme.radiusLG),
          border: Border.all(color: AppTheme.border, width: 1),
          boxShadow: AppTheme.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: color, size: 24),
                ),
                const Spacer(),
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceElevated,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: AppTheme.textTertiary,
                    size: 13,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: AppTheme.headlineSmall.copyWith(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: AppTheme.bodySmall.copyWith(
                color: AppTheme.textTertiary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMyTasksSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section header
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.primarySoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.task_alt_rounded,
                color: AppTheme.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: 14),
            Text(
              'המשימות שלי',
              style: AppTheme.headlineMedium.copyWith(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const MyReportsPage()),
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                  border: Border.all(color: AppTheme.border, width: 1),
                ),
                child: Text(
                  'הכל',
                  style: AppTheme.labelSmall.copyWith(
                    color: AppTheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
        
        const SizedBox(height: 18),
        
        // Filter chips
        FilterChipBar(
          filters: const ['הכל', 'ממתין', 'בטיפול', 'הושלם'],
          selectedIndex: 0,
          onSelected: (index) {},
        ),
        
        const SizedBox(height: 20),
        
        // Task cards
        if (_userReportsCount == 0)
          _buildEmptyTaskState()
        else
          Column(
            children: [
              TaskCard(
                title: 'דיווח עירוני',
                subtitle: 'הדיווח נשלח בהצלחה',
                status: 'pending',
                badge: 'ממתין',
                badgeColor: AppTheme.pending,
                time: 'היום',
              ),
              if (_userReportsCount > 1) ...[
                const SizedBox(height: 14),
                TaskCard(
                  title: 'דיווח נוסף',
                  subtitle: 'בבדיקה על ידי הרשות',
                  status: 'in_progress',
                  badge: 'בטיפול',
                  badgeColor: AppTheme.assigned,
                  time: 'אתמול',
                ),
              ],
            ],
          ),
      ],
    );
  }

  Widget _buildEmptyTaskState() {
    return Container(
      padding: const EdgeInsets.all(36),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusLG),
        border: Border.all(color: AppTheme.border, width: 1),
      ),
      child: Column(
        children: [
          Container(
            width: 78,
            height: 78,
            decoration: BoxDecoration(
              color: AppTheme.primarySoft,
              borderRadius: BorderRadius.circular(22),
            ),
            child: const Icon(
              Icons.inbox_outlined,
              color: AppTheme.primary,
              size: 38,
            ),
          ),
          const SizedBox(height: 22),
          Text(
            'אין דיווחים עדיין',
            style: AppTheme.headlineSmall.copyWith(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'התחילו לדווח ולשפר את העיר',
            style: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textTertiary,
            ),
          ),
          const SizedBox(height: 24),
          ElegantButton(
            text: 'דיווח חדש',
            icon: Icons.add_rounded,
            width: 180,
            height: 52,
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ReportPage()),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsGrid() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.secondarySoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.insights_rounded,
                color: AppTheme.secondary,
                size: 20,
              ),
            ),
            const SizedBox(width: 14),
            Text(
              'סטטיסטיקות',
              style: AppTheme.headlineMedium.copyWith(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        
        const SizedBox(height: 18),
        
        Row(
          children: [
            Expanded(
              child: StatCard(
                title: 'נקודות',
                value: '${_userReportsCount * 10}',
                icon: Icons.star_rounded,
                color: AppTheme.accent,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: StatCard(
                title: 'דירוג',
                value: _getUserLevel(),
                icon: Icons.military_tech_rounded,
                color: AppTheme.secondary,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildProgressSection() {
    final progress = _userReportsCount / _getNextLevelTarget();
    final remaining = _getNextLevelTarget() - _userReportsCount;
    
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusXL),
        border: Border.all(color: AppTheme.border, width: 1),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: AppTheme.shadowPrimary,
                ),
                child: const Icon(
                  Icons.trending_up_rounded,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'התקדמות לרמה הבאה',
                      style: AppTheme.headlineSmall.copyWith(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      remaining > 0 
                          ? 'עוד $remaining דיווחים לרמת "${_getNextLevel()}"'
                          : 'הגעת לרמה הגבוהה!',
                      style: AppTheme.bodySmall.copyWith(
                        color: AppTheme.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                decoration: BoxDecoration(
                  color: AppTheme.primarySoft,
                  borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                ),
                child: Text(
                  '${_userReportsCount * 10} pts',
                  style: AppTheme.labelMedium.copyWith(
                    color: AppTheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 26),
          
          // Progress bar
          Stack(
            children: [
              Container(
                height: 10,
                decoration: BoxDecoration(
                  color: AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
              FractionallySizedBox(
                widthFactor: progress.clamp(0, 1).toDouble(),
                child: Container(
                  height: 10,
                  decoration: BoxDecoration(
                    gradient: AppTheme.primaryGradient,
                    borderRadius: BorderRadius.circular(5),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primary.withOpacity(0.45),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 14),
          
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${(_userReportsCount / _getNextLevelTarget() * 100).toInt()}%',
                style: AppTheme.labelSmall.copyWith(
                  color: AppTheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '${_getNextLevelTarget()} דיווחים',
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

  String _getNextLevel() {
    if (_userReportsCount >= 50) return 'אגדה';
    if (_userReportsCount >= 20) return 'מומחה';
    if (_userReportsCount >= 10) return 'מנוסה';
    if (_userReportsCount >= 5) return 'פעיל';
    return 'חדש';
  }

  Widget _buildPremiumFAB() {
    return PremiumFAB(
      icon: Icons.add_rounded,
      onPressed: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ReportPage()),
      ),
    );
  }

  Widget _buildPremiumBottomNav() {
    return Container(
      margin: const EdgeInsets.fromLTRB(22, 0, 22, 26),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusRound),
        boxShadow: AppTheme.shadowFloat,
        border: Border.all(color: AppTheme.border.withOpacity(0.45), width: 1),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildNavItem(0, Icons.home_rounded, Icons.home_outlined, 'בית'),
          _buildNavItem(1, Icons.folder_rounded, Icons.folder_outlined, 'דיווחים'),
          const SizedBox(width: 68), // Space for FAB
          _buildNavItem(2, Icons.leaderboard_rounded, Icons.leaderboard_outlined, 'דירוג'),
          _buildNavItem(3, Icons.person_rounded, Icons.person_outline_rounded, 'פרופיל'),
        ],
      ),
    );
  }

  Widget _buildNavItem(int index, IconData activeIcon, IconData icon, String label) {
    final isSelected = _currentIndex == index;
    
    return GestureDetector(
      onTap: () {
        setState(() => _currentIndex = index);
        if (index == 1) {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const MyReportsPage()));
        } else if (index == 2) {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const LeaderboardPage()));
        } else if (index == 3) {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfilePage()));
        }
      },
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(
          horizontal: isSelected ? 20 : 14,
          vertical: 12,
        ),
        decoration: BoxDecoration(
          gradient: isSelected ? AppTheme.primaryGradient : null,
          borderRadius: BorderRadius.circular(AppTheme.radiusFull),
          boxShadow: isSelected ? [
            BoxShadow(
              color: AppTheme.primary.withOpacity(0.28),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ] : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSelected ? activeIcon : icon,
              color: isSelected ? Colors.white : AppTheme.textTertiary,
              size: 23,
            ),
            if (isSelected) ...[
              const SizedBox(width: 9),
              Text(
                label,
                style: AppTheme.labelSmall.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
