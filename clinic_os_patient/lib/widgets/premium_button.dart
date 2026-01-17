import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

enum ButtonVariant { primary, secondary, outline, ghost }
enum ButtonSize { small, medium, large }

class PremiumButton extends StatefulWidget {
  final String text;
  final VoidCallback? onPressed;
  final ButtonVariant variant;
  final ButtonSize size;
  final IconData? icon;
  final bool isLoading;
  final bool isDisabled;
  final double? width;

  const PremiumButton({
    super.key,
    required this.text,
    this.onPressed,
    this.variant = ButtonVariant.primary,
    this.size = ButtonSize.medium,
    this.icon,
    this.isLoading = false,
    this.isDisabled = false,
    this.width,
  });

  @override
  State<PremiumButton> createState() => _PremiumButtonState();
}

class _PremiumButtonState extends State<PremiumButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: AppTheme.animationFast,
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.95,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails details) {
    if (!widget.isDisabled && !widget.isLoading) {
      setState(() => _isPressed = true);
      _animationController.forward();
      HapticFeedback.lightImpact();
    }
  }

  void _handleTapUp(TapUpDetails details) {
    if (!widget.isDisabled && !widget.isLoading) {
      setState(() => _isPressed = false);
      _animationController.reverse();
      widget.onPressed?.call();
    }
  }

  void _handleTapCancel() {
    if (!widget.isDisabled && !widget.isLoading) {
      setState(() => _isPressed = false);
      _animationController.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEnabled = !widget.isDisabled && !widget.isLoading && widget.onPressed != null;
    
    return AnimatedBuilder(
      animation: _scaleAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: GestureDetector(
            onTapDown: _handleTapDown,
            onTapUp: _handleTapUp,
            onTapCancel: _handleTapCancel,
            child: AnimatedContainer(
              duration: AppTheme.animationFast,
              width: widget.width,
              height: _getHeight(),
              decoration: BoxDecoration(
                gradient: _getGradient(),
                color: _getBackgroundColor(),
                borderRadius: BorderRadius.circular(AppTheme.radiusM),
                border: _getBorder(),
                boxShadow: isEnabled && widget.variant == ButtonVariant.primary
                    ? AppTheme.shadowSoft
                    : null,
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: isEnabled ? () {} : null,
                  borderRadius: BorderRadius.circular(AppTheme.radiusM),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: _getHorizontalPadding(),
                      vertical: _getVerticalPadding(),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (widget.isLoading)
                          SizedBox(
                            width: _getIconSize(),
                            height: _getIconSize(),
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                _getTextColor(),
                              ),
                            ),
                          )
                        else if (widget.icon != null) ...[
                          Icon(
                            widget.icon,
                            size: _getIconSize(),
                            color: _getTextColor(),
                          ),
                          const SizedBox(width: AppTheme.spacingS),
                        ],
                        if (!widget.isLoading)
                          Text(
                            widget.text,
                            style: _getTextStyle(),
                            textAlign: TextAlign.center,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  double _getHeight() {
    switch (widget.size) {
      case ButtonSize.small:
        return 36;
      case ButtonSize.medium:
        return 48;
      case ButtonSize.large:
        return 56;
    }
  }

  double _getHorizontalPadding() {
    switch (widget.size) {
      case ButtonSize.small:
        return AppTheme.spacingM;
      case ButtonSize.medium:
        return AppTheme.spacingL;
      case ButtonSize.large:
        return AppTheme.spacingXL;
    }
  }

  double _getVerticalPadding() {
    switch (widget.size) {
      case ButtonSize.small:
        return AppTheme.spacingS;
      case ButtonSize.medium:
        return AppTheme.spacingM;
      case ButtonSize.large:
        return AppTheme.spacingM;
    }
  }

  double _getIconSize() {
    switch (widget.size) {
      case ButtonSize.small:
        return 16;
      case ButtonSize.medium:
        return 20;
      case ButtonSize.large:
        return 24;
    }
  }

  TextStyle _getTextStyle() {
    final baseStyle = Theme.of(context).textTheme.titleMedium!;
    
    switch (widget.size) {
      case ButtonSize.small:
        return baseStyle.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: _getTextColor(),
        );
      case ButtonSize.medium:
        return baseStyle.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: _getTextColor(),
        );
      case ButtonSize.large:
        return baseStyle.copyWith(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: _getTextColor(),
        );
    }
  }

  Color _getTextColor() {
    if (widget.isDisabled) {
      return AppTheme.textTertiary;
    }

    switch (widget.variant) {
      case ButtonVariant.primary:
        return Colors.white;
      case ButtonVariant.secondary:
        return Colors.white;
      case ButtonVariant.outline:
        return AppTheme.primaryColor;
      case ButtonVariant.ghost:
        return AppTheme.primaryColor;
    }
  }

  Color? _getBackgroundColor() {
    if (widget.isDisabled) {
      return Colors.grey.shade200;
    }

    switch (widget.variant) {
      case ButtonVariant.primary:
        return null; // Uses gradient
      case ButtonVariant.secondary:
        return AppTheme.secondaryColor;
      case ButtonVariant.outline:
        return Colors.transparent;
      case ButtonVariant.ghost:
        return _isPressed ? AppTheme.primaryColor.withOpacity(0.1) : Colors.transparent;
    }
  }

  Gradient? _getGradient() {
    if (widget.isDisabled || widget.variant != ButtonVariant.primary) {
      return null;
    }
    return AppTheme.primaryGradient;
  }

  Border? _getBorder() {
    switch (widget.variant) {
      case ButtonVariant.outline:
        return Border.all(
          color: widget.isDisabled ? Colors.grey.shade300 : AppTheme.primaryColor,
          width: 1.5,
        );
      default:
        return null;
    }
  }
}
