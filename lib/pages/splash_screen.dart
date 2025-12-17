import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:math' as math;
import '../theme/app_theme.dart';
import 'auth_page.dart';
import 'home_page.dart';
import 'admin_page.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  // Animation controllers
  late AnimationController _mainController;
  late AnimationController _pulseController;
  late AnimationController _rotateController;
  late AnimationController _shimmerController;
  late AnimationController _particleController;
  
  // Animations
  late Animation<double> _logoScale;
  late Animation<double> _logoOpacity;
  late Animation<double> _titleSlide;
  late Animation<double> _titleOpacity;
  late Animation<double> _taglineOpacity;
  late Animation<double> _orbPulse;
  late Animation<double> _shimmer;

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _startAnimationSequence();
  }

  void _initAnimations() {
    // Main entrance animations
    _mainController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    );

    // Continuous pulse
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat(reverse: true);

    // Slow rotation
    _rotateController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 30000),
    )..repeat();

    // Shimmer effect
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat();
    
    // Particle animation
    _particleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4000),
    )..repeat();

    // Logo scale with elastic bounce
    _logoScale = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.0, 0.45, curve: Curves.elasticOut),
      ),
    );

    // Logo fade
    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.0, 0.25, curve: Curves.easeOut),
      ),
    );

    // Title slide
    _titleSlide = Tween<double>(begin: 50.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.30, 0.55, curve: Curves.easeOutCubic),
      ),
    );

    // Title opacity
    _titleOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.30, 0.55, curve: Curves.easeOut),
      ),
    );

    // Tagline fade
    _taglineOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.45, 0.70, curve: Curves.easeOut),
      ),
    );

    // Orb pulse
    _orbPulse = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Shimmer
    _shimmer = Tween<double>(begin: -1.5, end: 2.5).animate(
      CurvedAnimation(parent: _shimmerController, curve: Curves.easeInOut),
    );
  }

  Future<void> _startAnimationSequence() async {
    await Future.delayed(const Duration(milliseconds: 300));
    _mainController.forward();
    await Future.delayed(const Duration(milliseconds: 3200));
    _navigateToNextScreen();
  }

  void _navigateToNextScreen() {
    final user = Supabase.instance.client.auth.currentUser;
    
    Widget nextPage;
    if (user == null) {
      nextPage = const AuthPage();
    } else if (user.email?.toLowerCase() == 'elatrshnaghm@gmail.com') {
      nextPage = const AdminPage();
    } else {
      nextPage = const HomePage();
    }

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => nextPage,
        transitionDuration: const Duration(milliseconds: 1000),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: CurvedAnimation(
              parent: animation,
              curve: Curves.easeInOut,
            ),
            child: child,
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _mainController.dispose();
    _pulseController.dispose();
    _rotateController.dispose();
    _shimmerController.dispose();
    _particleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF021818),  // Darkest
              Color(0xFF053333),  // Dark teal
              Color(0xFF0A4D4D),  // Primary
              Color(0xFF0E6262),  // Light teal
            ],
            stops: [0.0, 0.35, 0.65, 1.0],
          ),
        ),
        child: Stack(
          children: [
            // Animated background orbs
            _buildBackgroundOrbs(size),
            
            // Floating particles
            _buildFloatingParticles(size),
            
            // Grid pattern overlay
            _buildGridPattern(size),
            
            // Main content
            Center(
              child: AnimatedBuilder(
                animation: Listenable.merge([
                  _mainController,
                  _pulseController,
                  _shimmerController,
                ]),
                builder: (context, child) => _buildMainContent(),
              ),
            ),
            
            // Bottom branding
            Positioned(
              bottom: 50 + MediaQuery.of(context).padding.bottom,
              left: 0,
              right: 0,
              child: AnimatedBuilder(
                animation: _mainController,
                builder: (context, child) => Opacity(
                  opacity: _taglineOpacity.value,
                  child: _buildBottomBranding(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBackgroundOrbs(Size size) {
    return AnimatedBuilder(
      animation: Listenable.merge([_rotateController, _pulseController]),
      builder: (context, child) {
        return Stack(
          children: [
            // Large orb - top right
            Positioned(
              top: -size.height * 0.20,
              right: -size.width * 0.35,
              child: Transform.rotate(
                angle: _rotateController.value * 2 * math.pi * 0.06,
                child: Transform.scale(
                  scale: _orbPulse.value,
                  child: Container(
                    width: size.width * 0.85,
                    height: size.width * 0.85,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          AppTheme.secondary.withOpacity(0.20),
                          AppTheme.secondary.withOpacity(0.05),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            
            // Medium orb - bottom left
            Positioned(
              bottom: -size.height * 0.15,
              left: -size.width * 0.30,
              child: Transform.rotate(
                angle: -_rotateController.value * 2 * math.pi * 0.03,
                child: Container(
                  width: size.width * 0.65,
                  height: size.width * 0.65,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppTheme.accent.withOpacity(0.18),
                        AppTheme.accent.withOpacity(0.04),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            
            // Small accent orb - center left
            Positioned(
              top: size.height * 0.35,
              left: -size.width * 0.10,
              child: Container(
                width: size.width * 0.22,
                height: size.width * 0.22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppTheme.primaryMuted.withOpacity(0.22),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            
            // Tiny accent - top center
            Positioned(
              top: size.height * 0.10,
              right: size.width * 0.18,
              child: Container(
                width: size.width * 0.12,
                height: size.width * 0.12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Colors.white.withOpacity(0.10),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
  
  Widget _buildFloatingParticles(Size size) {
    return AnimatedBuilder(
      animation: _particleController,
      builder: (context, child) {
        return Stack(
          children: List.generate(8, (index) {
            final progress = (_particleController.value + index * 0.125) % 1.0;
            final xOffset = math.sin(progress * 2 * math.pi + index) * 30;
            final yOffset = size.height * progress;
            final opacity = math.sin(progress * math.pi) * 0.6;
            
            return Positioned(
              left: size.width * (0.1 + index * 0.1) + xOffset,
              top: yOffset,
              child: Opacity(
                opacity: opacity.clamp(0.0, 1.0),
                child: Container(
                  width: 4 + index % 3 * 2.0,
                  height: 4 + index % 3 * 2.0,
                  decoration: BoxDecoration(
                    color: index.isEven 
                        ? AppTheme.secondary.withOpacity(0.7)
                        : AppTheme.accent.withOpacity(0.7),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: (index.isEven ? AppTheme.secondary : AppTheme.accent)
                            .withOpacity(0.4),
                        blurRadius: 10,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }

  Widget _buildGridPattern(Size size) {
    return Opacity(
      opacity: 0.03,
      child: CustomPaint(
        size: size,
        painter: _GridPatternPainter(),
      ),
    );
  }

  Widget _buildMainContent() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Logo with glow
        Transform.scale(
          scale: _logoScale.value,
          child: Opacity(
            opacity: _logoOpacity.value,
            child: _buildLogo(),
          ),
        ),
        
        const SizedBox(height: 48),
        
        // App name
        Transform.translate(
          offset: Offset(0, _titleSlide.value),
          child: Opacity(
            opacity: _titleOpacity.value,
            child: _buildAppName(),
          ),
        ),
        
        const SizedBox(height: 20),
        
        // Tagline
        Opacity(
          opacity: _taglineOpacity.value,
          child: _buildTagline(),
        ),
        
        const SizedBox(height: 70),
        
        // Loading indicator
        Opacity(
          opacity: _taglineOpacity.value,
          child: _buildLoadingIndicator(),
        ),
      ],
    );
  }

  Widget _buildLogo() {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Outer glow rings
        ...List.generate(4, (index) {
          final ringSize = 160.0 + (index * 40);
          final opacity = 0.12 - (index * 0.025);
          return AnimatedBuilder(
            animation: _pulseController,
            builder: (context, child) => Transform.scale(
              scale: _orbPulse.value + (index * 0.02),
              child: Container(
                width: ringSize,
                height: ringSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppTheme.secondaryLight.withOpacity(opacity.clamp(0.0, 1.0)),
                    width: 1.2,
                  ),
                ),
              ),
            ),
          );
        }),
        
        // Main logo container
        Container(
          width: 140,
          height: 140,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFF0F9F9),  // Mint cream
                Color(0xFF8FCCC8),  // Soft teal
              ],
            ),
            borderRadius: BorderRadius.circular(42),
            boxShadow: [
              BoxShadow(
                color: AppTheme.secondaryLight.withOpacity(0.55),
                blurRadius: 55,
                spreadRadius: 10,
              ),
              BoxShadow(
                color: AppTheme.primary.withOpacity(0.30),
                blurRadius: 30,
                offset: const Offset(0, 15),
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Shimmer effect
              ClipRRect(
                borderRadius: BorderRadius.circular(42),
                child: AnimatedBuilder(
                  animation: _shimmer,
                  builder: (context, child) => Transform.translate(
                    offset: Offset(_shimmer.value * 180, 0),
                    child: Container(
                      width: 80,
                      height: 180,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.transparent,
                            Colors.white.withOpacity(0.40),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              
              // Icon
              const Icon(
                Icons.location_on_rounded,
                color: AppTheme.primary,
                size: 68,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAppName() {
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) => const LinearGradient(
        colors: [
          Color(0xFFFFFFFF),
          Color(0xFFE0F5F4),
        ],
      ).createShader(bounds),
      child: Text(
        'MAPIX',
        style: AppTheme.displayHero.copyWith(
          fontSize: 58,
          fontWeight: FontWeight.w800,
          letterSpacing: 12,
        ),
      ),
    );
  }

  Widget _buildTagline() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(AppTheme.radiusFull),
        border: Border.all(
          color: Colors.white.withOpacity(0.12),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: AppTheme.secondary,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppTheme.secondary.withOpacity(0.7),
                  blurRadius: 12,
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Text(
            'דיווח עירוני חכם',
            style: AppTheme.bodyLarge.copyWith(
              color: Colors.white.withOpacity(0.92),
              fontWeight: FontWeight.w500,
              letterSpacing: 2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingIndicator() {
    return SizedBox(
      width: 180,
      child: Column(
        children: [
          // Progress bar
          Container(
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.10),
              borderRadius: BorderRadius.circular(2),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                return AnimatedBuilder(
                  animation: _mainController,
                  builder: (context, child) {
                    return Stack(
                      children: [
                        Positioned(
                          left: 0,
                          top: 0,
                          bottom: 0,
                          width: constraints.maxWidth * _mainController.value,
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  AppTheme.secondary,
                                  AppTheme.secondaryLight,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(2),
                              boxShadow: [
                                BoxShadow(
                                  color: AppTheme.secondary.withOpacity(0.6),
                                  blurRadius: 12,
                                  spreadRadius: 1,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 28),
          Text(
            'מאתחל...',
            style: AppTheme.labelMedium.copyWith(
              color: Colors.white.withOpacity(0.50),
              letterSpacing: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBranding() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 35,
              height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.transparent,
                    Colors.white.withOpacity(0.30),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'SMART CITY SOLUTIONS',
                style: AppTheme.badge.copyWith(
                  color: Colors.white.withOpacity(0.40),
                  letterSpacing: 5,
                  fontSize: 9,
                ),
              ),
            ),
            Container(
              width: 35,
              height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.white.withOpacity(0.30),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _GridPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 0.5
      ..style = PaintingStyle.stroke;
    
    const spacing = 50.0;
    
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
