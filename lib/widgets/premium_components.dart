import 'package:flutter/material.dart';
import 'dart:ui';
import '../theme/app_theme.dart';

/// ═══════════════════════════════════════════════════════════════════════════
/// ✨ MAPIX WORLD-CLASS COMPONENT LIBRARY
/// Premium components inspired by top logistics & delivery apps
/// ═══════════════════════════════════════════════════════════════════════════

// ═══════════════════════════════════════════════════════════════════════════
// 🎯 ELEGANT BUTTON - Premium animated button with glow
// ═══════════════════════════════════════════════════════════════════════════

class ElegantButton extends StatefulWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isPrimary;
  final bool isAccent;
  final IconData? icon;
  final bool isLoading;
  final double height;
  final double? width;
  final LinearGradient? gradient;

  const ElegantButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isPrimary = true,
    this.isAccent = false,
    this.icon,
    this.isLoading = false,
    this.height = 58,
    this.width,
    this.gradient,
  });

  @override
  State<ElegantButton> createState() => _ElegantButtonState();
}

class _ElegantButtonState extends State<ElegantButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.96).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDisabled = widget.onPressed == null || widget.isLoading;
    final gradient = widget.gradient ?? 
        (widget.isAccent ? AppTheme.accentGradient : AppTheme.primaryGradient);
    
    return AnimatedBuilder(
      animation: _scaleAnimation,
      builder: (context, child) => Transform.scale(
        scale: _scaleAnimation.value,
        child: child,
      ),
      child: GestureDetector(
        onTapDown: isDisabled ? null : (_) {
          _controller.forward();
          setState(() => _isPressed = true);
        },
        onTapUp: isDisabled ? null : (_) {
          _controller.reverse();
          setState(() => _isPressed = false);
          widget.onPressed?.call();
        },
        onTapCancel: isDisabled ? null : () {
          _controller.reverse();
          setState(() => _isPressed = false);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: widget.height,
          width: widget.width ?? double.infinity,
          decoration: BoxDecoration(
            gradient: isDisabled ? null : (widget.isPrimary || widget.isAccent ? gradient : null),
            color: isDisabled 
                ? AppTheme.surfaceDim 
                : (!widget.isPrimary && !widget.isAccent ? AppTheme.surface : null),
            borderRadius: BorderRadius.circular(widget.height / 2),
            border: !widget.isPrimary && !widget.isAccent
                ? Border.all(color: AppTheme.border, width: 1.5)
                : null,
            boxShadow: (widget.isPrimary || widget.isAccent) && !isDisabled
                ? [
                    BoxShadow(
                      color: (widget.isAccent ? AppTheme.accent : AppTheme.primary)
                          .withOpacity(_isPressed ? 0.25 : 0.35),
                      blurRadius: _isPressed ? 18 : 28,
                      offset: Offset(0, _isPressed ? 5 : 10),
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: widget.isLoading
                ? SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation(
                        widget.isPrimary || widget.isAccent 
                            ? Colors.white 
                            : AppTheme.primary,
                      ),
                    ),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (widget.icon != null) ...[
                        Icon(
                          widget.icon, 
                          color: isDisabled 
                              ? AppTheme.textTertiary 
                              : (widget.isPrimary || widget.isAccent 
                                  ? Colors.white 
                                  : AppTheme.textPrimary),
                          size: 21,
                        ),
                        const SizedBox(width: 10),
                      ],
                      Text(
                        widget.text,
                        style: AppTheme.labelLarge.copyWith(
                          color: isDisabled 
                              ? AppTheme.textTertiary 
                              : (widget.isPrimary || widget.isAccent 
                                  ? Colors.white 
                                  : AppTheme.textPrimary),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 💎 GLASS CARD - Premium glassmorphism card
// ═══════════════════════════════════════════════════════════════════════════

class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double borderRadius;
  final Color? borderColor;
  final double blur;
  final Color? backgroundColor;
  final VoidCallback? onTap;
  final List<BoxShadow>? boxShadow;

  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius = AppTheme.radiusXL,
    this.borderColor,
    this.blur = 25,
    this.backgroundColor,
    this.onTap,
    this.boxShadow,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Container(
            padding: padding ?? const EdgeInsets.all(AppTheme.space20),
            decoration: BoxDecoration(
              color: backgroundColor ?? AppTheme.glassWhite,
              borderRadius: BorderRadius.circular(borderRadius),
              border: Border.all(
                color: borderColor ?? Colors.white.withOpacity(0.4),
                width: 1.5,
              ),
              boxShadow: boxShadow ?? AppTheme.shadowMD,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🎫 ELEGANT CARD - Premium card with hover effects
// ═══════════════════════════════════════════════════════════════════════════

class ElegantCard extends StatefulWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final Color? backgroundColor;
  final bool hasBorder;
  final bool hasShadow;
  final double borderRadius;
  final LinearGradient? gradient;

  const ElegantCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.onTap,
    this.backgroundColor,
    this.hasBorder = false,
    this.hasShadow = true,
    this.borderRadius = AppTheme.radiusLG,
    this.gradient,
  });

  @override
  State<ElegantCard> createState() => _ElegantCardState();
}

class _ElegantCardState extends State<ElegantCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 80),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.985).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _scaleAnimation,
      builder: (context, child) => Transform.scale(
        scale: widget.onTap != null ? _scaleAnimation.value : 1.0,
        child: child,
      ),
      child: GestureDetector(
        onTapDown: widget.onTap != null ? (_) => _controller.forward() : null,
        onTapUp: widget.onTap != null
            ? (_) {
                _controller.reverse();
                widget.onTap?.call();
              }
            : null,
        onTapCancel: widget.onTap != null ? () => _controller.reverse() : null,
        child: Container(
          margin: widget.margin,
          padding: widget.padding ?? const EdgeInsets.all(AppTheme.space16),
          decoration: BoxDecoration(
            gradient: widget.gradient,
            color: widget.gradient == null 
                ? (widget.backgroundColor ?? AppTheme.surface) 
                : null,
            borderRadius: BorderRadius.circular(widget.borderRadius),
            border: widget.hasBorder 
                ? Border.all(color: AppTheme.border, width: 1) 
                : null,
            boxShadow: widget.hasShadow ? AppTheme.cardShadow : null,
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

// Alias for backward compatibility
class PremiumCard extends ElegantCard {
  const PremiumCard({
    super.key,
    required super.child,
    super.padding,
    super.margin,
    super.onTap,
    super.backgroundColor,
    super.hasBorder = false,
    super.hasShadow = true,
    super.gradient,
    double borderRadius = AppTheme.radiusLG,
    List<BoxShadow>? boxShadow,
    bool enableHover = true,
  }) : super(borderRadius: borderRadius);
}

class GradientButton extends ElegantButton {
  GradientButton({
    super.key,
    required super.text,
    super.onPressed,
    super.gradient,
    super.icon,
    super.isLoading,
    super.height = 58,
    super.width,
    double borderRadius = AppTheme.radiusFull,
    bool outlined = false,
  }) : super(
    isPrimary: !outlined,
    isAccent: gradient != null,
  );
}

// ═══════════════════════════════════════════════════════════════════════════
// 🏷️ STATUS BADGE - Clean status indicator
// ═══════════════════════════════════════════════════════════════════════════

class StatusBadge extends StatelessWidget {
  final String status;
  final bool showIcon;
  final bool animate;
  final bool compact;

  const StatusBadge({
    super.key,
    required this.status,
    this.showIcon = true,
    this.animate = false,
    this.compact = false,
  });

  Color get _color {
    switch (status.toLowerCase()) {
      case 'completed':
        return AppTheme.success;
      case 'in_progress':
        return AppTheme.warning;
      case 'blocked':
        return AppTheme.error;
      case 'pending':
      default:
        return AppTheme.textTertiary;
    }
  }
  
  Color get _bgColor {
    switch (status.toLowerCase()) {
      case 'completed':
        return AppTheme.successSoft;
      case 'in_progress':
        return AppTheme.warningSoft;
      case 'blocked':
        return AppTheme.errorSoft;
      case 'pending':
      default:
        return AppTheme.surfaceElevated;
    }
  }

  IconData get _icon {
    switch (status.toLowerCase()) {
      case 'completed':
        return Icons.check_circle_rounded;
      case 'in_progress':
        return Icons.schedule_rounded;
      case 'blocked':
        return Icons.block_rounded;
      case 'pending':
      default:
        return Icons.hourglass_empty_rounded;
    }
  }

  String get _label {
    switch (status.toLowerCase()) {
      case 'completed':
        return 'הושלם';
      case 'in_progress':
        return 'בטיפול';
      case 'blocked':
        return 'חסום';
      case 'pending':
      default:
        return 'ממתין';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? AppTheme.space8 : AppTheme.space12,
        vertical: compact ? AppTheme.space4 : AppTheme.space6,
      ),
      decoration: BoxDecoration(
        color: _bgColor,
        borderRadius: BorderRadius.circular(AppTheme.radiusFull),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showIcon) ...[
            Icon(_icon, color: _color, size: compact ? 12 : 14),
            SizedBox(width: compact ? 4 : 6),
          ],
          Text(
            _label,
            style: (compact ? AppTheme.caption : AppTheme.labelSmall).copyWith(
              color: _color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🎫 LOGISTICS TASK CARD - Like the reference image
// ═══════════════════════════════════════════════════════════════════════════

class TaskCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String status;
  final String? badge;
  final Color? badgeColor;
  final String? location;
  final String? time;
  final String? distance;
  final VoidCallback? onTap;
  final bool showArrow;
  final Widget? leading;

  const TaskCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.status,
    this.badge,
    this.badgeColor,
    this.location,
    this.time,
    this.distance,
    this.onTap,
    this.showArrow = true,
    this.leading,
  });

  @override
  Widget build(BuildContext context) {
    return ElegantCard(
      onTap: onTap,
      hasBorder: true,
      padding: const EdgeInsets.all(AppTheme.space18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Leading icon
              leading ?? Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  gradient: AppTheme.softGradient,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMD),
                  border: Border.all(color: AppTheme.border.withOpacity(0.5), width: 1),
                ),
                child: const Icon(
                  Icons.location_on_rounded,
                  color: AppTheme.primary,
                  size: 24,
                ),
              ),
              const SizedBox(width: AppTheme.space14),
              
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTheme.headlineSmall.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: AppTheme.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              
              // Badge (like PICKUP in reference)
              if (badge != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.space12,
                    vertical: AppTheme.space6,
                  ),
                  decoration: BoxDecoration(
                    color: badgeColor ?? AppTheme.primary,
                    borderRadius: BorderRadius.circular(AppTheme.radiusSM),
                  ),
                  child: Text(
                    badge!,
                    style: AppTheme.badge.copyWith(
                      color: Colors.white,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
            ],
          ),
          
          if (location != null || time != null) ...[
            const SizedBox(height: AppTheme.space14),
            Container(
              padding: const EdgeInsets.all(AppTheme.space12),
              decoration: BoxDecoration(
                color: AppTheme.backgroundGreen,
                borderRadius: BorderRadius.circular(AppTheme.radiusMD),
              ),
              child: Row(
                children: [
                  if (location != null) ...[
                    Icon(
                      Icons.place_outlined,
                      size: 16,
                      color: AppTheme.textSecondary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        location!,
                        style: AppTheme.bodySmall.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                  if (distance != null) ...[
                    Container(
                      height: 14,
                      width: 1,
                      color: AppTheme.border,
                      margin: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    Icon(
                      Icons.directions_outlined,
                      size: 16,
                      color: AppTheme.textTertiary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      distance!,
                      style: AppTheme.labelSmall.copyWith(
                        color: AppTheme.textTertiary,
                      ),
                    ),
                  ],
                  if (time != null) ...[
                    Container(
                      height: 14,
                      width: 1,
                      color: AppTheme.border,
                      margin: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    Icon(
                      Icons.access_time_rounded,
                      size: 16,
                      color: AppTheme.textTertiary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      time!,
                      style: AppTheme.labelSmall.copyWith(
                        color: AppTheme.textTertiary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
          
          const SizedBox(height: AppTheme.space14),
          Row(
            children: [
              StatusBadge(status: status, compact: true),
              const Spacer(),
              if (showArrow)
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceElevated,
                    borderRadius: BorderRadius.circular(AppTheme.radiusSM),
                  ),
                  child: const Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: AppTheme.textTertiary,
                    size: 14,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 👤 USER PROFILE CARD - Like the reference image
// ═══════════════════════════════════════════════════════════════════════════

class UserProfileCard extends StatelessWidget {
  final String name;
  final String? subtitle;
  final String? avatarUrl;
  final bool isOnline;
  final VoidCallback? onTap;
  final String? badgeText;
  final String? statusTime;

  const UserProfileCard({
    super.key,
    required this.name,
    this.subtitle,
    this.avatarUrl,
    this.isOnline = false,
    this.onTap,
    this.badgeText,
    this.statusTime,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppTheme.space20),
        decoration: BoxDecoration(
          gradient: AppTheme.heroGradient,
          borderRadius: BorderRadius.circular(AppTheme.radiusXL),
          boxShadow: AppTheme.shadowPrimary,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Avatar with online indicator
                Stack(
                  children: [
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(AppTheme.radiusMD),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.25),
                          width: 2,
                        ),
                      ),
                      child: avatarUrl != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(AppTheme.radiusMD - 2),
                              child: Image.network(
                                avatarUrl!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Icon(
                                  Icons.person_rounded,
                                  color: Colors.white.withOpacity(0.8),
                                  size: 28,
                                ),
                              ),
                            )
                          : Icon(
                              Icons.person_rounded,
                              color: Colors.white.withOpacity(0.8),
                              size: 28,
                            ),
                    ),
                    if (isOnline)
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            color: AppTheme.online,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2.5),
                            boxShadow: AppTheme.glowEffect(AppTheme.online, intensity: 0.5),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: AppTheme.space16),
                
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              name,
                              style: AppTheme.headlineMedium.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (badgeText != null) ...[
                            const SizedBox(width: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.18),
                                borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.1),
                                ),
                              ),
                              child: Text(
                                badgeText!,
                                style: AppTheme.labelSmall.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          subtitle!,
                          style: AppTheme.bodySmall.copyWith(
                            color: Colors.white.withOpacity(0.75),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                
                if (isOnline)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.online,
                      borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                      boxShadow: AppTheme.glowEffect(AppTheme.online, intensity: 0.35),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'ONLINE',
                          style: AppTheme.badge.copyWith(
                            color: Colors.white,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            
            if (statusTime != null) ...[
              const SizedBox(height: AppTheme.space16),
              Row(
                children: [
                  Icon(
                    Icons.schedule_rounded,
                    size: 16,
                    color: Colors.white.withOpacity(0.6),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    statusTime!,
                    style: AppTheme.bodySmall.copyWith(
                      color: Colors.white.withOpacity(0.75),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📝 PREMIUM TEXT FIELD
// ═══════════════════════════════════════════════════════════════════════════

class PremiumTextField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final IconData? prefixIcon;
  final Widget? suffix;
  final bool obscureText;
  final int maxLines;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;

  const PremiumTextField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.prefixIcon,
    this.suffix,
    this.obscureText = false,
    this.maxLines = 1,
    this.keyboardType,
    this.validator,
  });

  @override
  State<PremiumTextField> createState() => _PremiumTextFieldState();
}

class _PremiumTextFieldState extends State<PremiumTextField> {
  bool _isFocused = false;
  bool _obscureText = true;

  @override
  void initState() {
    super.initState();
    _obscureText = widget.obscureText;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (widget.prefixIcon != null) ...[
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _isFocused ? AppTheme.primarySoft : AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  widget.prefixIcon,
                  color: _isFocused ? AppTheme.primary : AppTheme.textTertiary,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
            ],
            Text(
              widget.label,
              style: AppTheme.labelMedium.copyWith(
                color: _isFocused ? AppTheme.primary : AppTheme.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: AppTheme.surfaceElevated,
            borderRadius: BorderRadius.circular(AppTheme.radiusMD),
            border: Border.all(
              color: _isFocused ? AppTheme.primary : AppTheme.border,
              width: _isFocused ? 2 : 1,
            ),
            boxShadow: _isFocused ? AppTheme.shadowSM : null,
          ),
          child: Focus(
            onFocusChange: (focused) => setState(() => _isFocused = focused),
            child: TextFormField(
              controller: widget.controller,
              obscureText: widget.obscureText && _obscureText,
              maxLines: widget.maxLines,
              keyboardType: widget.keyboardType,
              validator: widget.validator,
              style: AppTheme.bodyLarge.copyWith(color: AppTheme.textPrimary),
              decoration: InputDecoration(
                hintText: widget.hint,
                hintStyle: AppTheme.bodyMedium.copyWith(color: AppTheme.textMuted),
                suffixIcon: widget.obscureText
                    ? IconButton(
                        icon: Icon(
                          _obscureText
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          color: AppTheme.textTertiary,
                          size: 22,
                        ),
                        onPressed: () => setState(() => _obscureText = !_obscureText),
                      )
                    : widget.suffix,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: AppTheme.space18,
                  vertical: widget.maxLines > 1 ? AppTheme.space16 : AppTheme.space18,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🎯 PRIORITY SELECTOR
// ═══════════════════════════════════════════════════════════════════════════

class PrioritySelector extends StatelessWidget {
  final String? value;
  final Function(String?) onChanged;

  const PrioritySelector({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: _buildOption('Low', 'נמוכה', AppTheme.success)),
        const SizedBox(width: 12),
        Expanded(child: _buildOption('Medium', 'בינונית', AppTheme.warning)),
        const SizedBox(width: 12),
        Expanded(child: _buildOption('High', 'גבוהה', AppTheme.error)),
      ],
    );
  }

  Widget _buildOption(String val, String label, Color color) {
    final isSelected = value == val;
    final bgColor = isSelected
        ? (val == 'Low' ? AppTheme.successSoft 
           : val == 'Medium' ? AppTheme.warningSoft 
           : AppTheme.errorSoft)
        : AppTheme.surfaceElevated;
    
    return GestureDetector(
      onTap: () => onChanged(val),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(AppTheme.radiusMD),
          border: Border.all(
            color: isSelected ? color : AppTheme.border,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected ? AppTheme.coloredShadow(color) : null,
        ),
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: isSelected ? 18 : 12,
              height: isSelected ? 18 : 12,
              decoration: BoxDecoration(
                color: isSelected ? color : AppTheme.border,
                shape: BoxShape.circle,
                boxShadow: isSelected 
                    ? [BoxShadow(color: color.withOpacity(0.4), blurRadius: 10)]
                    : null,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              label,
              style: AppTheme.labelMedium.copyWith(
                color: isSelected ? color : AppTheme.textSecondary,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// ✨ SHIMMER LOADING
// ═══════════════════════════════════════════════════════════════════════════

class ShimmerLoading extends StatefulWidget {
  final double width;
  final double height;
  final double borderRadius;

  const ShimmerLoading({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius = AppTheme.radiusMD,
  });

  @override
  State<ShimmerLoading> createState() => _ShimmerLoadingState();
}

class _ShimmerLoadingState extends State<ShimmerLoading>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            gradient: LinearGradient(
              begin: Alignment(-1.0 + 2.0 * _controller.value, 0),
              end: Alignment(1.0 + 2.0 * _controller.value, 0),
              colors: const [
                AppTheme.border,
                AppTheme.surfaceElevated,
                AppTheme.border,
              ],
              stops: const [0.0, 0.5, 1.0],
            ),
          ),
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📊 STAT CARD
// ═══════════════════════════════════════════════════════════════════════════

class StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final String? subtitle;
  final VoidCallback? onTap;
  final bool animateValue;
  final bool compact;

  const StatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.subtitle,
    this.onTap,
    this.animateValue = true,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return ElegantCard(
      onTap: onTap,
      padding: EdgeInsets.all(compact ? AppTheme.space14 : AppTheme.space18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(compact ? 10 : 12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(AppTheme.radiusMD),
            ),
            child: Icon(icon, color: color, size: compact ? 20 : 24),
          ),
          SizedBox(height: compact ? AppTheme.space12 : AppTheme.space16),
          Text(
            value,
            style: (compact ? AppTheme.headlineLarge : AppTheme.displaySmall).copyWith(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: compact ? 2 : 4),
          Text(
            title,
            style: AppTheme.labelMedium.copyWith(color: AppTheme.textSecondary),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: AppTheme.space4),
            Text(
              subtitle!,
              style: AppTheme.labelSmall.copyWith(color: color),
            ),
          ],
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔥 ANIMATED ICON BUTTON
// ═══════════════════════════════════════════════════════════════════════════

class AnimatedIconButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback onPressed;
  final Color? backgroundColor;
  final Color? iconColor;
  final double size;
  final LinearGradient? gradient;
  final bool hasShadow;

  const AnimatedIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.backgroundColor,
    this.iconColor,
    this.size = 48,
    this.gradient,
    this.hasShadow = false,
  });

  @override
  State<AnimatedIconButton> createState() => _AnimatedIconButtonState();
}

class _AnimatedIconButtonState extends State<AnimatedIconButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 80),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.92).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _scaleAnimation,
      builder: (context, child) => Transform.scale(
        scale: _scaleAnimation.value,
        child: child,
      ),
      child: GestureDetector(
        onTapDown: (_) => _controller.forward(),
        onTapUp: (_) {
          _controller.reverse();
          widget.onPressed();
        },
        onTapCancel: () => _controller.reverse(),
        child: Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            gradient: widget.gradient,
            color: widget.gradient == null 
                ? (widget.backgroundColor ?? AppTheme.surfaceElevated) 
                : null,
            borderRadius: BorderRadius.circular(AppTheme.radiusMD),
            boxShadow: widget.hasShadow ? AppTheme.shadowSM : null,
            border: widget.gradient == null 
                ? Border.all(color: AppTheme.border, width: 1) 
                : null,
          ),
          child: Icon(
            widget.icon,
            color: widget.iconColor ?? AppTheme.textSecondary,
            size: widget.size * 0.45,
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📌 FILTER CHIP BAR
// ═══════════════════════════════════════════════════════════════════════════

class FilterChipBar extends StatelessWidget {
  final List<String> filters;
  final int selectedIndex;
  final Function(int) onSelected;

  const FilterChipBar({
    super.key,
    required this.filters,
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: filters.asMap().entries.map((entry) {
          final index = entry.key;
          final label = entry.value;
          final isSelected = index == selectedIndex;
          
          return Padding(
            padding: EdgeInsets.only(left: index == 0 ? 0 : 10),
            child: GestureDetector(
              onTap: () => onSelected(index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                decoration: BoxDecoration(
                  gradient: isSelected ? AppTheme.primaryGradient : null,
                  color: isSelected ? null : AppTheme.surface,
                  borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                  border: isSelected 
                      ? null 
                      : Border.all(color: AppTheme.border, width: 1),
                  boxShadow: isSelected 
                      ? [
                          BoxShadow(
                            color: AppTheme.primary.withOpacity(0.28),
                            blurRadius: 14,
                            offset: const Offset(0, 5),
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  label,
                  style: AppTheme.labelMedium.copyWith(
                    color: isSelected ? Colors.white : AppTheme.textSecondary,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📱 PREMIUM BOTTOM NAV BAR
// ═══════════════════════════════════════════════════════════════════════════

class PremiumBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;
  final List<PremiumNavItem> items;

  const PremiumBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      padding: const EdgeInsets.symmetric(horizontal: AppTheme.space8, vertical: AppTheme.space10),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusRound),
        boxShadow: AppTheme.shadowFloat,
        border: Border.all(color: AppTheme.border.withOpacity(0.5), width: 1),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: items.asMap().entries.map((entry) {
          final index = entry.key;
          final item = entry.value;
          final isSelected = currentIndex == index;

          return GestureDetector(
            onTap: () => onTap(index),
            behavior: HitTestBehavior.opaque,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutCubic,
              padding: EdgeInsets.symmetric(
                horizontal: isSelected ? 22 : 16,
                vertical: 12,
              ),
              decoration: BoxDecoration(
                gradient: isSelected ? AppTheme.primaryGradient : null,
                borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                boxShadow: isSelected 
                    ? [
                        BoxShadow(
                          color: AppTheme.primary.withOpacity(0.28),
                          blurRadius: 14,
                          offset: const Offset(0, 5),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isSelected ? item.activeIcon : item.icon,
                    color: isSelected ? Colors.white : AppTheme.textTertiary,
                    size: 22,
                  ),
                  if (isSelected) ...[
                    const SizedBox(width: 8),
                    Text(
                      item.label,
                      style: AppTheme.labelMedium.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class PremiumNavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const PremiumNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

// ═══════════════════════════════════════════════════════════════════════════
// 🎯 PREMIUM FAB
// ═══════════════════════════════════════════════════════════════════════════

class PremiumFAB extends StatefulWidget {
  final IconData icon;
  final VoidCallback onPressed;
  final String? label;
  final LinearGradient? gradient;

  const PremiumFAB({
    super.key,
    required this.icon,
    required this.onPressed,
    this.label,
    this.gradient,
  });

  @override
  State<PremiumFAB> createState() => _PremiumFABState();
}

class _PremiumFABState extends State<PremiumFAB>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 80),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.92).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _scaleAnimation,
      builder: (context, child) => Transform.scale(
        scale: _scaleAnimation.value,
        child: child,
      ),
      child: GestureDetector(
        onTapDown: (_) => _controller.forward(),
        onTapUp: (_) {
          _controller.reverse();
          widget.onPressed();
        },
        onTapCancel: () => _controller.reverse(),
        child: Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            gradient: widget.gradient ?? AppTheme.heroGradient,
            shape: BoxShape.circle,
            boxShadow: AppTheme.shadowPrimary,
          ),
          child: Icon(widget.icon, color: Colors.white, size: 28),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔮 ANIMATED WAVE BACKGROUND (Stub)
// ═══════════════════════════════════════════════════════════════════════════

class AnimatedWaveBackground extends StatelessWidget {
  final Color color;
  final double height;
  
  const AnimatedWaveBackground({
    super.key,
    this.color = AppTheme.primary,
    this.height = 200,
  });
  
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

// ═══════════════════════════════════════════════════════════════════════════
// 🎊 CONFETTI OVERLAY (Stub)
// ═══════════════════════════════════════════════════════════════════════════

class ConfettiOverlay extends StatelessWidget {
  final bool show;
  final Widget child;

  const ConfettiOverlay({
    super.key,
    required this.show,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return child;
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🏠 QUICK ACTION TILE
// ═══════════════════════════════════════════════════════════════════════════

class QuickActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final Color? iconColor;
  final Color? backgroundColor;

  const QuickActionTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
    this.iconColor,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return ElegantCard(
      onTap: onTap,
      hasBorder: true,
      padding: const EdgeInsets.all(AppTheme.space16),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: backgroundColor ?? AppTheme.primarySoft,
              borderRadius: BorderRadius.circular(AppTheme.radiusMD),
            ),
            child: Icon(icon, color: iconColor ?? AppTheme.primary, size: 26),
          ),
          const SizedBox(width: AppTheme.space16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTheme.headlineSmall.copyWith(fontWeight: FontWeight.w600),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(subtitle!, style: AppTheme.bodySmall),
                ],
              ],
            ),
          ),
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppTheme.surfaceElevated,
              borderRadius: BorderRadius.circular(AppTheme.radiusSM),
            ),
            child: const Icon(
              Icons.arrow_forward_ios_rounded,
              color: AppTheme.textTertiary,
              size: 14,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📊 PROGRESS RING
// ═══════════════════════════════════════════════════════════════════════════

class ProgressRing extends StatelessWidget {
  final double progress;
  final double size;
  final double strokeWidth;
  final Color? color;
  final Widget? child;

  const ProgressRing({
    super.key,
    required this.progress,
    this.size = 80,
    this.strokeWidth = 8,
    this.color,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: 1,
              strokeWidth: strokeWidth,
              backgroundColor: AppTheme.border,
              valueColor: const AlwaysStoppedAnimation(AppTheme.border),
            ),
          ),
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: progress.clamp(0, 1),
              strokeWidth: strokeWidth,
              strokeCap: StrokeCap.round,
              backgroundColor: Colors.transparent,
              valueColor: AlwaysStoppedAnimation(color ?? AppTheme.primary),
            ),
          ),
          if (child != null) child!,
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🎖️ ACHIEVEMENT CARD
// ═══════════════════════════════════════════════════════════════════════════

class AchievementCard extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final bool isUnlocked;
  final int? progress;
  final int? total;

  const AchievementCard({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    this.isUnlocked = false,
    this.progress,
    this.total,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.space18),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusLG),
        boxShadow: AppTheme.cardShadow,
        border: isUnlocked 
            ? Border.all(color: color.withOpacity(0.35), width: 2)
            : Border.all(color: AppTheme.border, width: 1),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              gradient: isUnlocked 
                  ? LinearGradient(colors: [color, color.withOpacity(0.75)])
                  : null,
              color: isUnlocked ? null : AppTheme.surfaceElevated,
              borderRadius: BorderRadius.circular(AppTheme.radiusMD),
              boxShadow: isUnlocked ? AppTheme.coloredShadow(color) : null,
            ),
            child: Icon(
              isUnlocked ? icon : Icons.lock_outline_rounded,
              color: isUnlocked ? Colors.white : AppTheme.textTertiary,
              size: 26,
            ),
          ),
          const SizedBox(width: AppTheme.space16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: AppTheme.headlineSmall.copyWith(
                          color: isUnlocked ? color : AppTheme.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (isUnlocked)
                      Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.check_rounded, color: Colors.white, size: 14),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(description, style: AppTheme.bodySmall),
                if (progress != null && total != null) ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 6,
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceElevated,
                            borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                          ),
                          child: FractionallySizedBox(
                            alignment: Alignment.centerRight,
                            widthFactor: (progress! / total!).clamp(0.0, 1.0),
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [color, color.withOpacity(0.7)],
                                ),
                                borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(AppTheme.radiusSM),
                        ),
                        child: Text(
                          '$progress/$total',
                          style: AppTheme.labelSmall.copyWith(
                            color: color,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
