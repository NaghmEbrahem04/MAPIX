import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../theme/app_theme.dart';
import 'reports_list_page.dart';
import 'reports_map_page.dart';
import 'analytics_page.dart';
import 'route_planner_page.dart';
import 'auth_page.dart';

class AdminPage extends StatefulWidget {
  const AdminPage({super.key});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> with SingleTickerProviderStateMixin {
  int _selectedIndex = 0;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _onItemTapped(int index) {
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: _buildAppBar(),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: IndexedStack(
          index: _selectedIndex,
          children: const [
            ReportsListPage(),
            _UsersManagementPage(),
            _StatisticsPage(),
            _SettingsPage(),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: AppTheme.background,
      elevation: 0,
      title: Text(
        _getTitle(_selectedIndex),
        style: AppTheme.headlineMedium.copyWith(
          color: AppTheme.textPrimary,
          fontWeight: FontWeight.w600,
        ),
      ),
      actions: [
        // Route Planner button
        _buildAppBarButton(
          icon: Icons.route_outlined,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const RoutePlannerPage()),
          ),
        ),
        // Map button
        _buildAppBarButton(
          icon: Icons.map_outlined,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ReportsMapPage()),
          ),
        ),
        // Analytics button
        _buildAppBarButton(
          icon: Icons.insights_outlined,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AnalyticsPage()),
          ),
        ),
        // Logout button
        _buildAppBarButton(
          icon: Icons.logout_rounded,
          onTap: _signOut,
          isDestructive: true,
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildAppBarButton({
    required IconData icon,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: isDestructive 
                ? AppTheme.errorSoft 
                : AppTheme.surfaceElevated,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            size: 20,
            color: isDestructive ? AppTheme.error : AppTheme.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        border: Border(
          top: BorderSide(color: AppTheme.border, width: 1),
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(0, Icons.list_alt_outlined, Icons.list_alt_rounded, 'דיווחים'),
              _buildNavItem(1, Icons.people_outline_rounded, Icons.people_rounded, 'משתמשים'),
              _buildNavItem(2, Icons.bar_chart_outlined, Icons.bar_chart_rounded, 'סטטיסטיקות'),
              _buildNavItem(3, Icons.settings_outlined, Icons.settings_rounded, 'הגדרות'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, IconData activeIcon, String label) {
    final isSelected = _selectedIndex == index;
    return InkWell(
      onTap: () => _onItemTapped(index),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primarySoft : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSelected ? activeIcon : icon,
              size: 22,
              color: isSelected ? AppTheme.primary : AppTheme.textTertiary,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: AppTheme.caption.copyWith(
                color: isSelected ? AppTheme.primary : AppTheme.textTertiary,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _signOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Text(
          'יציאה מהמערכת',
          style: AppTheme.headlineSmall.copyWith(
            color: AppTheme.textPrimary,
          ),
        ),
        content: Text(
          'האם אתם בטוחים שברצונכם להתנתק?',
          style: AppTheme.bodyMedium.copyWith(
            color: AppTheme.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'ביטול',
              style: AppTheme.labelMedium.copyWith(
                color: AppTheme.textTertiary,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              'יציאה',
              style: AppTheme.labelMedium.copyWith(
                color: AppTheme.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await Supabase.instance.client.auth.signOut();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const AuthPage()),
        (route) => false,
      );
    }
  }

  String _getTitle(int index) {
    switch (index) {
      case 0: return 'דיווחים';
      case 1: return 'משתמשים';
      case 2: return 'סטטיסטיקות';
      case 3: return 'הגדרות';
      default: return '';
    }
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// STATISTICS PAGE
// ═══════════════════════════════════════════════════════════════════════════

class _StatisticsPage extends StatefulWidget {
  const _StatisticsPage();

  @override
  State<_StatisticsPage> createState() => _StatisticsPageState();
}

class _StatisticsPageState extends State<_StatisticsPage> {
  final SupabaseClient supabase = Supabase.instance.client;
  bool _loading = true;
  
  int _totalReports = 0;
  int _pendingReports = 0;
  int _inProgressReports = 0;
  int _completedReports = 0;
  int _blockedReports = 0;
  int _highPriority = 0;
  int _mediumPriority = 0;
  int _lowPriority = 0;
  int _totalUsers = 0;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    try {
      final reports = await supabase.from('reports').select();
      final users = await supabase.from('profiles').select('id');
      
      final reportsList = List<Map<String, dynamic>>.from(reports);
      
      setState(() {
        _totalReports = reportsList.length;
        _pendingReports = reportsList.where((r) => r['status'] == 'pending').length;
        _inProgressReports = reportsList.where((r) => r['status'] == 'in_progress').length;
        _completedReports = reportsList.where((r) => r['status'] == 'completed').length;
        _blockedReports = reportsList.where((r) => r['status'] == 'blocked').length;
        _highPriority = reportsList.where((r) => r['priority'] == 'High').length;
        _mediumPriority = reportsList.where((r) => r['priority'] == 'Medium').length;
        _lowPriority = reportsList.where((r) => r['priority'] == 'Low').length;
        _totalUsers = (users as List).length;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.primary),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadStats,
      color: AppTheme.primary,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Overview
            _buildSectionTitle('סקירה כללית'),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _buildStatCard('דיווחים', '$_totalReports', AppTheme.primary)),
                const SizedBox(width: 12),
                Expanded(child: _buildStatCard('משתמשים', '$_totalUsers', AppTheme.secondary)),
              ],
            ),
            
            const SizedBox(height: 28),
            
            // Status
            _buildSectionTitle('סטטוס דיווחים'),
            const SizedBox(height: 12),
            _buildStatusCard(),
            
            const SizedBox(height: 28),
            
            // Priority
            _buildSectionTitle('דחיפות'),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _buildPriorityItem('גבוהה', _highPriority, AppTheme.error)),
                const SizedBox(width: 8),
                Expanded(child: _buildPriorityItem('בינונית', _mediumPriority, AppTheme.warning)),
                const SizedBox(width: 8),
                Expanded(child: _buildPriorityItem('נמוכה', _lowPriority, AppTheme.success)),
              ],
            ),
            
            const SizedBox(height: 28),
            
            // Completion rate
            _buildSectionTitle('אחוז השלמה'),
            const SizedBox(height: 12),
            _buildCompletionCard(),
            
            const SizedBox(height: 28),
            
            // Analytics link
            _buildAnalyticsLink(),
            
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: AppTheme.labelLarge.copyWith(
        color: AppTheme.textSecondary,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  Widget _buildStatCard(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: AppTheme.displaySmall.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: AppTheme.bodySmall.copyWith(
              color: AppTheme.textTertiary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        children: [
          _buildStatusRow('ממתינים', _pendingReports, AppTheme.textTertiary),
          const SizedBox(height: 16),
          _buildStatusRow('בטיפול', _inProgressReports, AppTheme.warning),
          const SizedBox(height: 16),
          _buildStatusRow('הושלמו', _completedReports, AppTheme.success),
          const SizedBox(height: 16),
          _buildStatusRow('חסומים', _blockedReports, AppTheme.error),
        ],
      ),
    );
  }

  Widget _buildStatusRow(String label, int count, Color color) {
    final percentage = _totalReports > 0 ? count / _totalReports : 0.0;
    
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: Text(
            label,
            style: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textPrimary,
            ),
          ),
        ),
        Expanded(
          flex: 4,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: percentage,
              backgroundColor: AppTheme.surfaceElevated,
              valueColor: AlwaysStoppedAnimation(color),
              minHeight: 6,
            ),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 32,
          child: Text(
            '$count',
            style: AppTheme.labelMedium.copyWith(
              color: AppTheme.textSecondary,
            ),
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }

  Widget _buildPriorityItem(String label, int count, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        children: [
          Text(
            '$count',
            style: AppTheme.headlineMedium.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: AppTheme.caption.copyWith(
              color: AppTheme.textTertiary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompletionCard() {
    final percentage = _totalReports > 0 ? (_completedReports / _totalReports) : 0.0;
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'דיווחים שהושלמו',
                style: AppTheme.bodyMedium.copyWith(
                  color: AppTheme.textPrimary,
                ),
              ),
              Text(
                '${(percentage * 100).toStringAsFixed(1)}%',
                style: AppTheme.headlineMedium.copyWith(
                  color: AppTheme.success,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: percentage,
              backgroundColor: AppTheme.surfaceElevated,
              valueColor: const AlwaysStoppedAnimation(AppTheme.success),
              minHeight: 8,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalyticsLink() {
    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const AnalyticsPage()),
      ),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppTheme.primarySoft,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.insights_outlined,
                color: AppTheme.primary,
                size: 22,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'אנליטיקס מתקדם',
                    style: AppTheme.labelLarge.copyWith(
                      color: AppTheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    'גרפים, מפת חום ועוד...',
                    style: AppTheme.caption.copyWith(
                      color: AppTheme.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              color: AppTheme.primary,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// USERS MANAGEMENT PAGE
// ═══════════════════════════════════════════════════════════════════════════

class _UsersManagementPage extends StatefulWidget {
  const _UsersManagementPage();

  @override
  State<_UsersManagementPage> createState() => _UsersManagementPageState();
}

class _UsersManagementPageState extends State<_UsersManagementPage> {
  final SupabaseClient supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _users = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    try {
      final response = await supabase.from('profiles').select();
      setState(() {
        _users = List<Map<String, dynamic>>.from(response);
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.primary),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadUsers,
      color: AppTheme.primary,
      child: _users.isEmpty
          ? _buildEmptyState()
          : ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              itemCount: _users.length,
              itemBuilder: (context, index) => _buildUserCard(_users[index]),
            ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.people_outline,
            size: 48,
            color: AppTheme.textTertiary,
          ),
          const SizedBox(height: 16),
          Text(
            'לא נמצאו משתמשים',
            style: AppTheme.bodyLarge.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserCard(Map<String, dynamic> user) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          // Avatar
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppTheme.primarySoft,
              shape: BoxShape.circle,
              image: user['avatar_url'] != null
                  ? DecorationImage(
                      image: NetworkImage(user['avatar_url']),
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            child: user['avatar_url'] == null
                ? const Icon(Icons.person_outline, color: AppTheme.primary, size: 22)
                : null,
          ),
          const SizedBox(width: 12),
          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user['username'] ?? 'ללא שם',
                  style: AppTheme.labelLarge.copyWith(
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  user['id'] ?? '',
                  style: AppTheme.caption.copyWith(
                    color: AppTheme.textTertiary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Icon(
            Icons.chevron_left_rounded,
            color: AppTheme.textTertiary,
            size: 20,
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// SETTINGS PAGE
// ═══════════════════════════════════════════════════════════════════════════

class _SettingsPage extends StatelessWidget {
  const _SettingsPage();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSection(
            'התראות',
            [
              _buildSettingItem('התראות דוא"ל', 'קבלת התראות על דיווחים חדשים', true),
              _buildSettingItem('התראות דחיפות', 'התראות מיידיות על דיווחים דחופים', true),
            ],
          ),
          const SizedBox(height: 24),
          _buildSection(
            'מערכת',
            [
              _buildSettingLink('גיבוי נתונים', 'גיבוי אוטומטי יומי'),
              _buildSettingLink('ייצוא נתונים', 'ייצוא דיווחים לקובץ Excel'),
            ],
          ),
          const SizedBox(height: 24),
          _buildSection(
            'אודות',
            [
              _buildSettingInfo('גרסה', '1.0.0'),
              _buildSettingLink('תנאי שימוש', ''),
            ],
          ),
          const SizedBox(height: 100),
        ],
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTheme.labelMedium.copyWith(
            color: AppTheme.textTertiary,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.border),
          ),
          child: Column(
            children: children.asMap().entries.map((entry) {
              final isLast = entry.key == children.length - 1;
              return Column(
                children: [
                  entry.value,
                  if (!isLast) Divider(height: 1, color: AppTheme.border, indent: 16, endIndent: 16),
                ],
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildSettingItem(String title, String subtitle, bool value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTheme.bodyMedium.copyWith(
                    color: AppTheme.textPrimary,
                  ),
                ),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppTheme.caption.copyWith(
                      color: AppTheme.textTertiary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Switch.adaptive(
            value: value,
            onChanged: (_) {},
            activeColor: AppTheme.primary,
          ),
        ],
      ),
    );
  }

  Widget _buildSettingLink(String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTheme.bodyMedium.copyWith(
                    color: AppTheme.textPrimary,
                  ),
                ),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppTheme.caption.copyWith(
                      color: AppTheme.textTertiary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Icon(
            Icons.chevron_left_rounded,
            color: AppTheme.textTertiary,
            size: 20,
          ),
        ],
      ),
    );
  }

  Widget _buildSettingInfo(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textPrimary,
            ),
          ),
          Text(
            value,
            style: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textTertiary,
            ),
          ),
        ],
      ),
    );
  }
}

