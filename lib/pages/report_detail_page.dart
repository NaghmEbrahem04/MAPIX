import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:share_plus/share_plus.dart';
import 'package:geocoding/geocoding.dart';
import 'package:url_launcher/url_launcher.dart';

class ReportDetailPage extends StatefulWidget {
  final Map<String, dynamic> report;

  const ReportDetailPage({super.key, required this.report});

  @override
  State<ReportDetailPage> createState() => _ReportDetailPageState();
}

class _ReportDetailPageState extends State<ReportDetailPage>
    with SingleTickerProviderStateMixin {
  final SupabaseClient supabase = Supabase.instance.client;
  final TextEditingController _commentController = TextEditingController();
  
  List<Map<String, dynamic>> _comments = [];
  int _votesCount = 0;
  int _thanksCount = 0;
  bool _hasVoted = false;
  bool _hasThanked = false;
  bool _isLoading = true;
  String? _address;
  
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _loadData();
    _getAddress();
    
    // Setup Hebrew locale for timeago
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

  Future<void> _getAddress() async {
    try {
      final placemarks = await placemarkFromCoordinates(
        widget.report['latitude'] ?? 0.0,
        widget.report['longitude'] ?? 0.0,
      );
      if (placemarks.isNotEmpty) {
        final place = placemarks.first;
        setState(() {
          _address = "${place.street ?? ''}, ${place.locality ?? ''}";
        });
      }
    } catch (e) {
      setState(() => _address = "כתובת לא זמינה");
    }
  }

  Future<void> _loadData() async {
    await Future.wait([
      _loadVotes(),
      _loadThanks(),
      _loadComments(),
    ]);
    setState(() => _isLoading = false);
  }

  Future<void> _loadVotes() async {
    try {
      final reportId = widget.report['id'];
      final userId = supabase.auth.currentUser?.id;

      // Get total votes
      final votesResponse = await supabase
          .from('report_votes')
          .select('id')
          .eq('report_id', reportId);
      
      _votesCount = (votesResponse as List).length;

      // Check if user has voted
      if (userId != null) {
        final userVote = await supabase
            .from('report_votes')
            .select('id')
            .eq('report_id', reportId)
            .eq('user_id', userId)
            .maybeSingle();
        
        _hasVoted = userVote != null;
      }
    } catch (e) {
      print('Error loading votes: $e');
    }
  }

  Future<void> _loadThanks() async {
    try {
      final reportId = widget.report['id'];
      final userId = supabase.auth.currentUser?.id;

      // Get total thanks
      final thanksResponse = await supabase
          .from('report_thanks')
          .select('id')
          .eq('report_id', reportId);
      
      _thanksCount = (thanksResponse as List).length;

      // Check if user has thanked
      if (userId != null) {
        final userThanks = await supabase
            .from('report_thanks')
            .select('id')
            .eq('report_id', reportId)
            .eq('user_id', userId)
            .maybeSingle();
        
        _hasThanked = userThanks != null;
      }
    } catch (e) {
      print('Error loading thanks: $e');
    }
  }

  Future<void> _loadComments() async {
    try {
      final reportId = widget.report['id'];
      
      final response = await supabase
          .from('report_comments')
          .select('*, profiles(username, avatar_url)')
          .eq('report_id', reportId)
          .order('created_at', ascending: true);
      
      _comments = List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error loading comments: $e');
    }
  }

  Future<void> _toggleVote() async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return;

    final reportId = widget.report['id'];

    try {
      if (_hasVoted) {
        await supabase
            .from('report_votes')
            .delete()
            .eq('report_id', reportId)
            .eq('user_id', userId);
        
        setState(() {
          _hasVoted = false;
          _votesCount--;
        });
      } else {
        await supabase.from('report_votes').insert({
          'report_id': reportId,
          'user_id': userId,
        });
        
        setState(() {
          _hasVoted = true;
          _votesCount++;
        });
      }
    } catch (e) {
      _showErrorSnackBar('שגיאה בהצבעה');
    }
  }

  Future<void> _toggleThanks() async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return;

    final reportId = widget.report['id'];

    try {
      if (_hasThanked) {
        await supabase
            .from('report_thanks')
            .delete()
            .eq('report_id', reportId)
            .eq('user_id', userId);
        
        setState(() {
          _hasThanked = false;
          _thanksCount--;
        });
      } else {
        await supabase.from('report_thanks').insert({
          'report_id': reportId,
          'user_id': userId,
        });
        
        setState(() {
          _hasThanked = true;
          _thanksCount++;
        });
        
        _showSuccessSnackBar('תודה נשלחה למדווח! 🙏');
      }
    } catch (e) {
      _showErrorSnackBar('שגיאה בשליחת תודה');
    }
  }

  Future<void> _addComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return;

    try {
      await supabase.from('report_comments').insert({
        'report_id': widget.report['id'],
        'user_id': userId,
        'content': text,
      });

      _commentController.clear();
      await _loadComments();
      setState(() {});
      
      _showSuccessSnackBar('התגובה נוספה!');
    } catch (e) {
      _showErrorSnackBar('שגיאה בהוספת תגובה');
    }
  }

  void _shareReport() {
    final description = widget.report['description'] ?? 'דיווח עירוני';
    final status = _getStatusLabel(widget.report['status']);
    
    Share.share(
      'דיווח עירוני: $description\nסטטוס: $status\nמיקום: ${_address ?? "לא ידוע"}\n\nנשלח מאפליקציית דיווח עירוני',
      subject: 'דיווח עירוני',
    );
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
              child: const Icon(
                Icons.check_rounded,
                color: Colors.white,
                size: 16,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              message,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ],
        ),
        backgroundColor: _municipalGreen,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        margin: const EdgeInsets.all(16),
        elevation: 8,
      ),
    );
  }

  void _showErrorSnackBar(String message) {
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
              child: const Icon(
                Icons.close_rounded,
                color: Colors.white,
                size: 16,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              message,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFFFF5252),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        margin: const EdgeInsets.all(16),
        elevation: 8,
      ),
    );
  }

  String _getStatusLabel(String? status) {
    switch (status?.toLowerCase()) {
      case 'completed':
        return 'הושלם';
      case 'in_progress':
        return 'בטיפול';
      case 'blocked':
        return 'חסום';
      default:
        return 'ממתין';
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    _commentController.dispose();
    super.dispose();
  }

  // Premium municipal green colors
  static const Color _municipalGreen = Color(0xFF00A86B);
  static const Color _municipalGreenLight = Color(0xFF00C77B);
  static const Color _municipalGreenSoft = Color(0xFFE8F8F2);
  static const Color _premiumBg = Color(0xFFF7FAF9);
  
  // Premium accent colors for icons (no black/blue)
  static const Color _coral = Color(0xFFFF6B6B);
  static const Color _amber = Color(0xFFFFB347);
  static const Color _teal = Color(0xFF20B2AA);
  static const Color _rose = Color(0xFFFF6B8A);
  static const Color _mint = Color(0xFF00D9A5);
  static const Color _purple = Color(0xFF9B6DFF);
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _premiumBg,
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            _buildAppBar(),
            SliverToBoxAdapter(
              child: _isLoading
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(40),
                        child: CircularProgressIndicator(
                          color: _municipalGreen,
                          strokeWidth: 3,
                        ),
                      ),
                    )
                  : _buildContent(),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildCommentInput(),
    );
  }

  Widget _buildAppBar() {
    final hasImage = widget.report['image_url'] != null;
    return SliverAppBar(
      expandedHeight: hasImage ? 300 : 120,
      pinned: true,
      backgroundColor: hasImage ? Colors.transparent : _premiumBg,
      elevation: 0,
      leading: Padding(
        padding: const EdgeInsets.all(8),
        child: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            decoration: BoxDecoration(
              color: hasImage 
                  ? Colors.black.withOpacity(0.35)
                  : Colors.white,
              shape: BoxShape.circle,
              boxShadow: hasImage ? null : [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: hasImage ? Colors.white : _municipalGreen,
              size: 18,
            ),
          ),
        ),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: GestureDetector(
            onTap: _shareReport,
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: hasImage 
                    ? Colors.black.withOpacity(0.35)
                    : Colors.white,
                shape: BoxShape.circle,
                boxShadow: hasImage ? null : [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(
                Icons.ios_share_rounded,
                color: hasImage ? Colors.white : _municipalGreen,
                size: 18,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: hasImage
            ? Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(
                    widget.report['image_url'],
                    fit: BoxFit.cover,
                  ),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withOpacity(0.5),
                          Colors.transparent,
                          _municipalGreen.withOpacity(0.3),
                        ],
                        stops: const [0.0, 0.5, 1.0],
                      ),
                    ),
                  ),
                ],
              )
            : Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      _premiumBg,
                      _municipalGreenSoft.withOpacity(0.5),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildContent() {
    final report = widget.report;
    final createdAt = DateTime.tryParse(report['created_at'] ?? '');
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Premium Header Card
        Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.white,
                _municipalGreenSoft.withOpacity(0.4),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: _municipalGreen.withOpacity(0.1),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: _municipalGreen.withOpacity(0.12),
                blurRadius: 28,
                offset: const Offset(0, 10),
              ),
              BoxShadow(
                color: Colors.white.withOpacity(0.9),
                blurRadius: 1,
                offset: const Offset(-1, -1),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Status & Priority Row
              Row(
                children: [
                  _buildPremiumStatusBadge(report['status'] ?? 'pending'),
                  const SizedBox(width: 10),
                  _buildPriorityBadge(report['priority']),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: _municipalGreenSoft,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '#${report['id']}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _municipalGreen,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Description
              Text(
                report['description'] ?? 'ללא תיאור',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1A1A1A),
                  height: 1.4,
                  letterSpacing: -0.3,
                ),
              ),
              
              if (createdAt != null) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: _amber.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.schedule_rounded,
                        size: 14,
                        color: _amber,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      timeago.format(createdAt, locale: 'he'),
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),

        // Info Section
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              _buildLocationCard(),
              const SizedBox(height: 12),
              _buildInfoCard(
                icon: Icons.person_rounded,
                title: 'דווח על ידי',
                value: report['reporter_email'] ?? 'לא ידוע',
                color: _municipalGreen,
              ),
            ],
          ),
        ),
        
        const SizedBox(height: 24),

        // Action buttons
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _buildActionButtons(),
        ),
        
        const SizedBox(height: 24),
        
        // Divider with style
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.transparent,
                  _municipalGreen.withOpacity(0.2),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
        
        const SizedBox(height: 24),

        // Comments section
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _buildCommentsSection(),
        ),
        
        const SizedBox(height: 100),
      ],
    );
  }
  
  Widget _buildPremiumStatusBadge(String status) {
    Color bgColor;
    Color textColor;
    String label;
    IconData icon;
    
    switch (status.toLowerCase()) {
      case 'completed':
        bgColor = _municipalGreen;
        textColor = Colors.white;
        label = 'הושלם';
        icon = Icons.check_circle_rounded;
        break;
      case 'in_progress':
        bgColor = _amber;
        textColor = Colors.white;
        label = 'בטיפול';
        icon = Icons.autorenew_rounded;
        break;
      case 'blocked':
        bgColor = _coral;
        textColor = Colors.white;
        label = 'חסום';
        icon = Icons.block_rounded;
        break;
      default:
        bgColor = _teal;
        textColor = Colors.white;
        label = 'ממתין';
        icon = Icons.hourglass_empty_rounded;
    }
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [bgColor, bgColor.withOpacity(0.85)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: bgColor.withOpacity(0.35),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: textColor, size: 16),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: textColor,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildPriorityBadge(String? priority) {
    Color color;
    String label;
    
    switch (priority) {
      case 'High':
        color = const Color(0xFFFF6B6B);
        label = 'דחוף';
        break;
      case 'Medium':
        color = const Color(0xFFFFB347);
        label = 'בינוני';
        break;
      case 'Low':
        color = const Color(0xFF87CEEB);
        label = 'נמוך';
        break;
      default:
        color = Colors.grey;
        label = 'לא ידוע';
    }
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3), width: 1),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color.withOpacity(0.9),
        ),
      ),
    );
  }

  // Navigation Methods
  Future<void> _openGoogleMaps() async {
    final lat = widget.report['latitude'] ?? 0.0;
    final lng = widget.report['longitude'] ?? 0.0;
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

  Widget _buildLocationCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.white,
            _teal.withOpacity(0.06),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _teal.withOpacity(0.12),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: _teal.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      _teal.withOpacity(0.2),
                      _mint.withOpacity(0.15),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: _teal.withOpacity(0.2),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.location_on_rounded,
                  color: _teal,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'מיקום הדיווח',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _teal.withOpacity(0.7),
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _address ?? 'טוען...',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1A1A1A),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Premium Navigation button
          GestureDetector(
            onTap: _openGoogleMaps,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [_municipalGreen, _municipalGreenLight],
                  begin: Alignment.centerRight,
                  end: Alignment.centerLeft,
                ),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: _municipalGreen.withOpacity(0.4),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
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
                  const SizedBox(width: 8),
                  const Text(
                    'נווט למיקום',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: 0.3,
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

  Widget _buildInfoCard({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.white,
            color.withOpacity(0.05),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: color.withOpacity(0.12),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  color.withOpacity(0.2),
                  color.withOpacity(0.12),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: color.withOpacity(0.7),
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1A1A1A),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.white,
            _municipalGreenSoft.withOpacity(0.3),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: _municipalGreen.withOpacity(0.1),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: _municipalGreen.withOpacity(0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: Colors.white.withOpacity(0.8),
            blurRadius: 1,
            offset: const Offset(0, -1),
          ),
        ],
      ),
      child: Row(
        children: [
          // Vote button
          Expanded(
            child: _buildActionButton(
              icon: _hasVoted ? Icons.thumb_up_rounded : Icons.thumb_up_outlined,
              label: '$_votesCount',
              sublabel: 'הצבעות',
              isActive: _hasVoted,
              color: _municipalGreen,
              onTap: _toggleVote,
            ),
          ),
          Container(
            width: 1.5,
            height: 50,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.transparent,
                  _municipalGreen.withOpacity(0.15),
                  Colors.transparent,
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
          
          // Thanks button
          Expanded(
            child: _buildActionButton(
              icon: _hasThanked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              label: '$_thanksCount',
              sublabel: 'תודות',
              isActive: _hasThanked,
              color: _rose,
              onTap: _toggleThanks,
            ),
          ),
          Container(
            width: 1.5,
            height: 50,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.transparent,
                  _municipalGreen.withOpacity(0.15),
                  Colors.transparent,
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
          
          // Comments count
          Expanded(
            child: _buildActionButton(
              icon: Icons.chat_bubble_outline_rounded,
              label: '${_comments.length}',
              sublabel: 'תגובות',
              isActive: false,
              color: _purple,
              onTap: () {},
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required String sublabel,
    required bool isActive,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          gradient: isActive 
              ? LinearGradient(
                  colors: [color.withOpacity(0.15), color.withOpacity(0.08)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                )
              : null,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(isActive ? 0.2 : 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: color.withOpacity(isActive ? 1.0 : 0.7),
                size: 22,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: isActive ? color : const Color(0xFF1A1A1A),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              sublabel,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: color.withOpacity(0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCommentsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    _purple.withOpacity(0.2),
                    _purple.withOpacity(0.1),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: _purple.withOpacity(0.15),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Icon(
                Icons.forum_rounded,
                color: _purple,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'תגובות',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1A1A1A),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [_purple, _purple.withOpacity(0.85)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: _purple.withOpacity(0.3),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                '${_comments.length}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        
        if (_comments.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.white,
                  _purple.withOpacity(0.05),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _purple.withOpacity(0.1),
                width: 1,
              ),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        _purple.withOpacity(0.15),
                        _purple.withOpacity(0.08),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: _purple.withOpacity(0.15),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.chat_bubble_outline_rounded,
                    size: 36,
                    color: _purple,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'אין תגובות עדיין',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'היו הראשונים להגיב על הדיווח הזה!',
                  style: TextStyle(
                    fontSize: 14,
                    color: _purple.withOpacity(0.6),
                  ),
                ),
              ],
            ),
          )
        else
          ...List.generate(_comments.length, (index) {
            return _buildCommentItem(_comments[index]);
          }),
      ],
    );
  }

  Widget _buildCommentItem(Map<String, dynamic> comment) {
    final profile = comment['profiles'] as Map<String, dynamic>?;
    final createdAt = DateTime.tryParse(comment['created_at'] ?? '');
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.white,
            _purple.withOpacity(0.03),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _purple.withOpacity(0.08),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: _purple.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [_municipalGreen, _mint],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _municipalGreen.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: CircleAvatar(
                  radius: 20,
                  backgroundColor: Colors.transparent,
                  backgroundImage: profile?['avatar_url'] != null
                      ? NetworkImage(profile!['avatar_url'])
                      : null,
                  child: profile?['avatar_url'] == null
                      ? const Icon(Icons.person_rounded, color: Colors.white, size: 20)
                      : null,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile?['username'] ?? 'משתמש',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1A1A1A),
                      ),
                    ),
                    if (createdAt != null)
                      Row(
                        children: [
                          Icon(
                            Icons.access_time_rounded,
                            size: 12,
                            color: _amber.withOpacity(0.7),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            timeago.format(createdAt, locale: 'he'),
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _municipalGreenSoft.withOpacity(0.4),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              comment['content'] ?? '',
              style: const TextStyle(
                fontSize: 15,
                color: Color(0xFF2D3436),
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCommentInput() {
    return Container(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).padding.bottom + 16,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.white,
            _municipalGreenSoft.withOpacity(0.3),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        boxShadow: [
          BoxShadow(
            color: _municipalGreen.withOpacity(0.1),
            blurRadius: 24,
            offset: const Offset(0, -10),
          ),
          BoxShadow(
            color: Colors.white.withOpacity(0.9),
            blurRadius: 1,
            offset: const Offset(0, -1),
          ),
        ],
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(
            color: _municipalGreen.withOpacity(0.1),
            width: 1,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.white,
                      _premiumBg,
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: _municipalGreen.withOpacity(0.18),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _municipalGreen.withOpacity(0.06),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: TextField(
                  controller: _commentController,
                  decoration: InputDecoration(
                    hintText: 'כתבו תגובה...',
                    hintStyle: TextStyle(
                      color: _municipalGreen.withOpacity(0.4),
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  style: const TextStyle(
                    fontSize: 15,
                    color: Color(0xFF1A1A1A),
                  ),
                  maxLines: 1,
                ),
              ),
            ),
            const SizedBox(width: 12),
            GestureDetector(
              onTap: _addComment,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [_municipalGreen, _mint],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: _municipalGreen.withOpacity(0.5),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.send_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

