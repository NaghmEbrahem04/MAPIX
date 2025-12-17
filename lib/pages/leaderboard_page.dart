import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../theme/app_theme.dart';

class LeaderboardPage extends StatefulWidget {
  const LeaderboardPage({super.key});

  @override
  State<LeaderboardPage> createState() => _LeaderboardPageState();
}

class _LeaderboardPageState extends State<LeaderboardPage>
    with TickerProviderStateMixin {
  final SupabaseClient supabase = Supabase.instance.client;
  
  List<Map<String, dynamic>> _leaderboard = [];
  List<Map<String, dynamic>> _challenges = [];
  Map<String, dynamic>? _currentUserStats;
  int _currentUserRank = 0;
  bool _isLoading = true;
  
  late TabController _tabController;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    await Future.wait([
      _loadLeaderboard(),
      _loadChallenges(),
      _loadCurrentUserStats(),
    ]);
    setState(() => _isLoading = false);
    _fadeController.forward();
  }

  Future<void> _loadLeaderboard() async {
    try {
      // 1. Fetch all reports
      final reportsResponse = await supabase
          .from('reports')
          .select('user_id, reporter_email')
          .order('created_at', ascending: false);

      final reports = List<Map<String, dynamic>>.from(reportsResponse);
      
      // 2. Collect unique user IDs
      final userIds = reports
          .map((r) => r['user_id'] as String?)
          .whereType<String>()
          .toSet()
          .toList();
      
      // 3. Fetch profiles for those users
      Map<String, Map<String, dynamic>> profilesMap = {};
      if (userIds.isNotEmpty) {
        final profilesResponse = await supabase
            .from('profiles')
            .select('id, username, avatar_url')
            .inFilter('id', userIds);
        
        for (final profile in profilesResponse) {
          final id = profile['id'] as String?;
          if (id != null) {
            profilesMap[id] = profile;
          }
        }
      }
      
      // 4. Build user stats with combined data
      final Map<String, Map<String, dynamic>> userStats = {};
      
      for (final report in reports) {
        final userId = report['user_id'] as String?;
        if (userId == null) continue;
        
        if (!userStats.containsKey(userId)) {
          userStats[userId] = {
            'user_id': userId,
            'email': report['reporter_email'],
            'profile': profilesMap[userId],
            'reports_count': 0,
            'points': 0,
          };
        }
        
        userStats[userId]!['reports_count'] = 
            (userStats[userId]!['reports_count'] as int) + 1;
        userStats[userId]!['points'] = 
            (userStats[userId]!['points'] as int) + 10;
      }
      
      _leaderboard = userStats.values.toList()
        ..sort((a, b) => (b['points'] as int).compareTo(a['points'] as int));
      
      final currentUserId = supabase.auth.currentUser?.id;
      if (currentUserId != null) {
        _currentUserRank = _leaderboard.indexWhere(
          (u) => u['user_id'] == currentUserId
        ) + 1;
      }
    } catch (e) {
      debugPrint('Error loading leaderboard: $e');
    }
  }

  Future<void> _loadChallenges() async {
    final currentUserId = supabase.auth.currentUser?.id;
    int userReportsThisWeek = 0;
    int userReportsThisMonth = 0;
    
    if (currentUserId != null) {
      try {
        final now = DateTime.now();
        final weekStart = now.subtract(Duration(days: now.weekday - 1));
        final monthStart = DateTime(now.year, now.month, 1);
        
        final weekReports = await supabase
            .from('reports')
            .select('id')
            .eq('user_id', currentUserId)
            .gte('created_at', weekStart.toIso8601String());
        
        final monthReports = await supabase
            .from('reports')
            .select('id')
            .eq('user_id', currentUserId)
            .gte('created_at', monthStart.toIso8601String());
        
        userReportsThisWeek = (weekReports as List).length;
        userReportsThisMonth = (monthReports as List).length;
      } catch (e) {
        debugPrint('Error loading user stats: $e');
      }
    }
    
    _challenges = [
      {
        'id': '1',
        'title': 'מדווח שבועי',
        'description': 'דווחו על 5 מפגעים השבוע',
        'icon': Icons.calendar_today_rounded,
        'color': AppTheme.accent,
        'target': 5,
        'progress': userReportsThisWeek,
        'reward': 50,
        'isCompleted': userReportsThisWeek >= 5,
      },
      {
        'id': '2',
        'title': 'אלוף החודש',
        'description': 'דווחו על 20 מפגעים החודש',
        'icon': Icons.emoji_events_rounded,
        'color': AppTheme.warning,
        'target': 20,
        'progress': userReportsThisMonth,
        'reward': 200,
        'isCompleted': userReportsThisMonth >= 20,
      },
      {
        'id': '3',
        'title': 'סטריק יומי',
        'description': 'דווחו 7 ימים ברציפות',
        'icon': Icons.local_fire_department_rounded,
        'color': AppTheme.error,
        'target': 7,
        'progress': 3,
        'reward': 100,
        'isCompleted': false,
      },
      {
        'id': '4',
        'title': 'מגוון',
        'description': 'דווחו על מפגע בכל רמת דחיפות',
        'icon': Icons.category_rounded,
        'color': AppTheme.success,
        'target': 3,
        'progress': 2,
        'reward': 30,
        'isCompleted': false,
      },
    ];
  }

  Future<void> _loadCurrentUserStats() async {
    final currentUserId = supabase.auth.currentUser?.id;
    if (currentUserId == null) return;
    
    try {
      final reports = await supabase
          .from('reports')
          .select('id')
          .eq('user_id', currentUserId);
      
      final profile = await supabase
          .from('profiles')
          .select('username, avatar_url')
          .eq('id', currentUserId)
          .maybeSingle();
      
      final reportsCount = (reports as List).length;
      
      _currentUserStats = {
        'reports_count': reportsCount,
        'points': reportsCount * 10,
        'profile': profile,
        'level': _getLevel(reportsCount),
      };
    } catch (e) {
      debugPrint('Error loading current user stats: $e');
    }
  }

  String _getLevel(int reports) {
    if (reports >= 100) return 'אגדה';
    if (reports >= 50) return 'מומחה';
    if (reports >= 20) return 'מנוסה';
    if (reports >= 10) return 'פעיל';
    if (reports >= 5) return 'חדש';
    return 'מתחיל';
  }

  @override
  void dispose() {
    _tabController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: _isLoading
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(color: AppTheme.accent),
                  const SizedBox(height: 16),
                  Text(
                    'טוען דירוגים...',
                    style: AppTheme.bodyMedium,
                  ),
                ],
              ),
            )
          : FadeTransition(
              opacity: _fadeAnimation,
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  _buildAppBar(),
                  SliverToBoxAdapter(
                    child: _buildCurrentUserCard(),
                  ),
                  SliverToBoxAdapter(
                    child: _buildTabBar(),
                  ),
                  SliverFillRemaining(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _buildLeaderboardList(),
                        _buildChallengesList(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 100,
      pinned: true,
      backgroundColor: AppTheme.background,
      leading: IconButton(
        icon: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            shape: BoxShape.circle,
            border: Border.all(color: AppTheme.border, width: 1),
          ),
          child: const Icon(Icons.arrow_back_rounded, color: AppTheme.textPrimary, size: 18),
        ),
        onPressed: () => Navigator.pop(context),
      ),
      flexibleSpace: FlexibleSpaceBar(
        background: SafeArea(
          child: Padding(
            padding: const EdgeInsets.only(top: 50),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceElevated,
                    borderRadius: BorderRadius.circular(AppTheme.radiusMD),
                  ),
                  child: const Icon(
                    Icons.emoji_events_rounded,
                    color: AppTheme.warning,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'לוח מובילים',
                  style: AppTheme.headlineLarge,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentUserCard() {
    if (_currentUserStats == null) return const SizedBox.shrink();
    
    final profile = _currentUserStats!['profile'] as Map<String, dynamic>?;
    final reportsCount = _currentUserStats!['reports_count'] as int;
    
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusXL),
        border: Border.all(color: AppTheme.border, width: 1),
        boxShadow: AppTheme.shadowSM,
      ),
      child: Row(
        children: [
          // Avatar with rank
          Stack(
            children: [
              Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppTheme.primary, width: 2),
                ),
                child: CircleAvatar(
                  radius: 28,
                  backgroundColor: AppTheme.surfaceElevated,
                  backgroundImage: profile?['avatar_url'] != null
                      ? NetworkImage(profile!['avatar_url'])
                      : null,
                  child: profile?['avatar_url'] == null
                      ? const Icon(Icons.person, color: AppTheme.textSecondary, size: 28)
                      : null,
                ),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppTheme.primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '#$_currentUserRank',
                    style: AppTheme.labelSmall.copyWith(
                      color: AppTheme.textOnPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 16),
          
          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile?['username'] ?? 'המיקום שלך',
                  style: AppTheme.headlineSmall.copyWith(
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceElevated,
                        borderRadius: BorderRadius.circular(AppTheme.radiusSM),
                      ),
                      child: Text(
                        _currentUserStats!['level'] as String,
                        style: AppTheme.labelSmall.copyWith(
                          color: AppTheme.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${_currentUserStats!['points']} נקודות',
                      style: AppTheme.bodySmall.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          // Reports count
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppTheme.surfaceElevated,
              borderRadius: BorderRadius.circular(AppTheme.radiusMD),
            ),
            child: Column(
              children: [
                Text(
                  '$reportsCount',
                  style: AppTheme.displaySmall.copyWith(
                    color: AppTheme.textPrimary,
                  ),
                ),
                Text(
                  'דיווחים',
                  style: AppTheme.labelSmall.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(AppTheme.radiusMD),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          color: AppTheme.primary,
          borderRadius: BorderRadius.circular(AppTheme.radiusSM),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        indicatorPadding: const EdgeInsets.all(4),
        labelColor: AppTheme.textOnPrimary,
        unselectedLabelColor: AppTheme.textSecondary,
        labelStyle: AppTheme.labelLarge,
        dividerColor: Colors.transparent,
        tabs: const [
          Tab(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.leaderboard_rounded, size: 18),
                SizedBox(width: 8),
                Text('דירוג'),
              ],
            ),
          ),
          Tab(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.flag_rounded, size: 18),
                SizedBox(width: 8),
                Text('אתגרים'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLeaderboardList() {
    if (_leaderboard.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppTheme.surfaceElevated,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.leaderboard_rounded,
                size: 40,
                color: AppTheme.textTertiary,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'עדיין אין דיווחים',
              style: AppTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              'היו הראשונים לדווח!',
              style: AppTheme.bodySmall,
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _leaderboard.length,
      itemBuilder: (context, index) {
        final user = _leaderboard[index];
        final rank = index + 1;
        final profile = user['profile'] as Map<String, dynamic>?;
        final reportsCount = user['reports_count'] as int;
        
        return _buildLeaderboardItem(
          rank: rank,
          name: profile?['username'] ?? user['email']?.toString().split('@').first ?? 'משתמש',
          avatarUrl: profile?['avatar_url'],
          points: user['points'] as int,
          reportsCount: reportsCount,
          isCurrentUser: user['user_id'] == supabase.auth.currentUser?.id,
        );
      },
    );
  }

  Widget _buildLeaderboardItem({
    required int rank,
    required String name,
    String? avatarUrl,
    required int points,
    required int reportsCount,
    required bool isCurrentUser,
  }) {
    Widget getRankWidget() {
      if (rank <= 3) {
        final colors = [AppTheme.warning, AppTheme.textTertiary, const Color(0xFFCD7F32)];
        return Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: colors[rank - 1],
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              '$rank',
              style: AppTheme.labelMedium.copyWith(
                color: AppTheme.textOnPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        );
      }
      return Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: AppTheme.surfaceElevated,
          shape: BoxShape.circle,
        ),
        child: Center(
          child: Text(
            '$rank',
            style: AppTheme.labelMedium.copyWith(
              color: AppTheme.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isCurrentUser ? AppTheme.accentSoft : AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusLG),
        border: Border.all(
          color: isCurrentUser ? AppTheme.accent.withOpacity(0.3) : AppTheme.border, 
          width: 1,
        ),
      ),
      child: Row(
        children: [
          getRankWidget(),
          const SizedBox(width: 12),
          
          // Avatar
          CircleAvatar(
            radius: 20,
            backgroundColor: AppTheme.surfaceElevated,
            backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl) : null,
            child: avatarUrl == null
                ? Icon(Icons.person, color: AppTheme.textTertiary, size: 20)
                : null,
          ),
          const SizedBox(width: 12),
          
          // Name & Level
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: AppTheme.headlineSmall.copyWith(
                    color: AppTheme.textPrimary,
                  ),
                ),
                Text(
                  _getLevel(reportsCount),
                  style: AppTheme.labelSmall,
                ),
              ],
            ),
          ),
          
          // Points
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: rank <= 3 ? AppTheme.accentSoft : AppTheme.surfaceElevated,
              borderRadius: BorderRadius.circular(AppTheme.radiusSM),
            ),
            child: Text(
              '$points pts',
              style: AppTheme.labelMedium.copyWith(
                color: rank <= 3 ? AppTheme.accent : AppTheme.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChallengesList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _challenges.length,
      itemBuilder: (context, index) {
        final challenge = _challenges[index];
        return _buildChallengeItem(challenge);
      },
    );
  }

  Widget _buildChallengeItem(Map<String, dynamic> challenge) {
    final progress = challenge['progress'] as int;
    final target = challenge['target'] as int;
    final isCompleted = challenge['isCompleted'] as bool;
    final color = challenge['color'] as Color;
    
    final softColor = color == AppTheme.accent ? AppTheme.accentSoft
        : color == AppTheme.success ? AppTheme.successSoft
        : color == AppTheme.warning ? AppTheme.warningSoft
        : AppTheme.errorSoft;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusLG),
        border: Border.all(
          color: isCompleted ? color.withOpacity(0.3) : AppTheme.border, 
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Icon
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: softColor,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMD),
                ),
                child: Icon(
                  challenge['icon'] as IconData,
                  color: color,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              
              // Title & description
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          challenge['title'] as String,
                          style: AppTheme.headlineSmall,
                        ),
                        if (isCompleted) ...[
                          const SizedBox(width: 8),
                          Icon(
                            Icons.check_circle_rounded,
                            color: color,
                            size: 16,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      challenge['description'] as String,
                      style: AppTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              
              // Reward
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.warningSoft,
                  borderRadius: BorderRadius.circular(AppTheme.radiusSM),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.star_rounded,
                      color: AppTheme.warning,
                      size: 14,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '+${challenge['reward']}',
                      style: AppTheme.labelSmall.copyWith(
                        color: AppTheme.warning,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          
          // Progress bar
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                  child: LinearProgressIndicator(
                    value: (progress / target).clamp(0.0, 1.0),
                    backgroundColor: AppTheme.border,
                    valueColor: AlwaysStoppedAnimation(color),
                    minHeight: 6,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '$progress / $target',
                style: AppTheme.labelSmall.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

