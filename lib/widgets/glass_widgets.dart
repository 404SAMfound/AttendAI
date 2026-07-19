import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final Color? borderColor;
  final Color? backgroundColor;
  final double? width;
  final double? height;

  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.borderRadius = 18,
    this.borderColor,
    this.backgroundColor,
    this.width,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      margin: margin,
      padding: padding ?? const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: backgroundColor ?? AppTheme.warmSurface,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: borderColor ?? AppTheme.glassBorder,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.cardShadow,
            blurRadius: 0,
            offset: const Offset(6, 8),
          ),
        ],
      ),
      child: child,
    );
  }
}

class GradientButton extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  final List<Color>? gradient;
  final double? width;
  final double height;
  final double borderRadius;
  final IconData? icon;
  final bool isLoading;
  final double fontSize;
  final bool isOutline;

  const GradientButton({
    super.key,
    required this.text,
    this.onTap,
    this.gradient,
    this.width,
    this.height = 56,
    this.borderRadius = 28,
    this.icon,
    this.isLoading = false,
    this.fontSize = 16,
    this.isOutline = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Container(
        width: width ?? double.infinity,
        height: height,
        decoration: BoxDecoration(
          color: isOutline ? Colors.white : AppTheme.chocolate,
          borderRadius: BorderRadius.circular(borderRadius),
          border: isOutline ? Border.all(color: AppTheme.chocolate, width: 1.5) : null,
          boxShadow: isOutline
              ? null
              : [
                  BoxShadow(
                    color: AppTheme.chocolate.withValues(alpha: 0.2),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
        ),
        child: Center(
          child: isLoading
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, color: isOutline ? AppTheme.chocolate : Colors.white, size: 20),
                      const SizedBox(width: 8),
                    ],
                    Text(
                      text,
                      style: TextStyle(
                        color: isOutline ? AppTheme.chocolate : Colors.white,
                        fontSize: fontSize,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class GlassTextField extends StatefulWidget {
  final String label;
  final TextEditingController controller;
  final bool obscure;
  final TextInputType keyboardType;
  final IconData? prefixIcon;
  final String? Function(String?)? validator;

  const GlassTextField({
    super.key,
    required this.label,
    required this.controller,
    this.obscure = false,
    this.keyboardType = TextInputType.text,
    this.prefixIcon,
    this.validator,
  });

  @override
  State<GlassTextField> createState() => _GlassTextFieldState();
}

class _GlassTextFieldState extends State<GlassTextField> {
  final FocusNode _focusNode = FocusNode();
  bool _obscured = true;

  @override
  void initState() {
    super.initState();
    _obscured = widget.obscure;
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isFocused = _focusNode.hasFocus;
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xD0FFFDF0),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isFocused ? AppTheme.chocolate : const Color(0xFFC8C3B8),
              width: isFocused ? 1.5 : 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: TextFormField(
            controller: widget.controller,
            focusNode: _focusNode,
            obscureText: widget.obscure ? _obscured : false,
            keyboardType: widget.keyboardType,
            style: const TextStyle(color: Color(0xFF2A2A2A), fontSize: 20),
            decoration: InputDecoration(
              labelText: widget.label,
              labelStyle: TextStyle(
                color: AppTheme.textDark.withValues(alpha: 0.7),
                fontSize: 14,
              ),
              hintStyle: TextStyle(color: Color(0xFF2A2A2A).withValues(alpha: 0.6)),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              prefixIcon: widget.prefixIcon != null
                  ? Padding(
                      padding: const EdgeInsets.only(left: 16, right: 8),
                      child: Icon(widget.prefixIcon, color: const Color(0xFF3A3A3A), size: 24),
                    )
                  : null,
              suffixIcon: widget.obscure
                  ? IconButton(
                      icon: Icon(
                        _obscured ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                        color: const Color(0xFF3A3A3A),
                        size: 22,
                      ),
                      onPressed: () => setState(() => _obscured = !_obscured),
                    )
                  : null,
            ),
            validator: widget.validator ?? (v) => v == null || v.isEmpty ? '${widget.label} is required' : null,
          ),
        ),
      ),
    );
  }
}

class GlassDropdown<T> extends StatefulWidget {
  final String label;
  final T? value;
  final List<T> items;
  final ValueChanged<T?> onChanged;
  final IconData? icon;

  const GlassDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    this.icon,
  });

  @override
  State<GlassDropdown<T>> createState() => _GlassDropdownState<T>();
}

class _GlassDropdownState<T> extends State<GlassDropdown<T>> {
  final FocusNode _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isFocused = _focusNode.hasFocus;
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xD0FFFDF0),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isFocused ? AppTheme.chocolate : const Color(0xFFC8C3B8),
              width: isFocused ? 1.5 : 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: DropdownButtonFormField<T>(
            focusNode: _focusNode,
            initialValue: widget.value,
            dropdownColor: const Color(0xF0FFFDF0),
            style: const TextStyle(color: Color(0xFF2A2A2A), fontSize: 20),
            icon: Icon(Icons.keyboard_arrow_down, color: const Color(0xFF3A3A3A), size: 24),
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.transparent,
              labelText: widget.label,
              labelStyle: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.7), fontSize: 14),
              hintStyle: TextStyle(color: Color(0xFF2A2A2A).withValues(alpha: 0.6)),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              prefixIcon: widget.icon != null
                  ? Padding(
                      padding: const EdgeInsets.only(left: 16, right: 8),
                      child: Icon(widget.icon, color: const Color(0xFF3A3A3A), size: 24),
                    )
                  : null,
            ),
            items: widget.items.map((item) => DropdownMenuItem<T>(
              value: item,
              child: Text(item.toString(), style: const TextStyle(fontSize: 14, color: AppTheme.textDark)),
            )).toList(),
            onChanged: widget.onChanged,
          ),
        ),
      ),
    );
  }
}

class GradientBackground extends StatelessWidget {
  final Widget child;
  final List<Color>? colors;
  final bool showDecorations;

  const GradientBackground({
    super.key,
    required this.child,
    this.colors,
    this.showDecorations = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors ?? [AppTheme.warmSurface, AppTheme.creamWhite],
        ),
      ),
      child: showDecorations
          ? Stack(
              children: [
                // large circles (edges)
                Positioned(top: -80, right: -60, child: Container(
                  width: 240, height: 240,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: AppTheme.chocolate.withValues(alpha: 0.08)),
                )),
                Positioned(top: 80, left: -80, child: Container(
                  width: 200, height: 200,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: AppTheme.olive.withValues(alpha: 0.07)),
                )),
                Positioned(bottom: 100, right: -60, child: Container(
                  width: 180, height: 180,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: AppTheme.golden.withValues(alpha: 0.08)),
                )),
                Positioned(bottom: -60, left: -60, child: Container(
                  width: 160, height: 160,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: AppTheme.dustyPink.withValues(alpha: 0.06)),
                )),
                Positioned(top: 180, right: -30, child: Container(
                  width: 130, height: 130,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFFB8D4D0).withValues(alpha: 0.18)),
                )),
                // large blobs (edges + middle)
                Positioned(top: 400, left: -40, child: Container(
                  width: 160, height: 90,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.all(Radius.circular(45)),
                    color: const Color(0xFFD4ECE8).withValues(alpha: 0.15),
                  ),
                )),
                Positioned(bottom: 250, left: 20, child: Container(
                  width: 120, height: 180,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.all(Radius.circular(60)),
                    color: AppTheme.olive.withValues(alpha: 0.06),
                  ),
                )),
                Positioned(top: 120, right: -30, child: Container(
                  width: 120, height: 120,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.all(Radius.circular(60)),
                    color: AppTheme.dustyRose.withValues(alpha: 0.06),
                  ),
                )),
                Positioned(bottom: 350, right: -40, child: Container(
                  width: 180, height: 80,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.all(Radius.circular(40)),
                    color: AppTheme.golden.withValues(alpha: 0.07),
                  ),
                )),
                Positioned(top: 280, left: 60, child: Container(
                  width: 100, height: 100,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.all(Radius.circular(50)),
                    color: AppTheme.softOrange.withValues(alpha: 0.06),
                  ),
                )),
                child,
              ],
            )
          : child,
    );
  }
}

class GradientIcon extends StatelessWidget {
  final IconData icon;
  final double size;
  final List<Color>? gradient;

  const GradientIcon({
    super.key,
    required this.icon,
    this.size = 24,
    this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    return Icon(icon, size: size, color: AppTheme.chocolate);
  }
}

class StepIndicator extends StatelessWidget {
  final int currentStep;
  final int totalSteps;
  final List<String> labels;
  final List<bool> completed;

  const StepIndicator({
    super.key,
    required this.currentStep,
    required this.totalSteps,
    required this.labels,
    required this.completed,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(totalSteps, (index) {
        final isDone = index < completed.length ? completed[index] : false;
        final isCurrent = index == currentStep;
        return Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  if (index > 0)
                    Expanded(
                      child: Container(
                        height: 2,
                        decoration: BoxDecoration(
                          color: isDone || isCurrent
                              ? AppTheme.chocolate
                              : AppTheme.textMuted.withValues(alpha: 0.3),
                        ),
                      ),
                    ),
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isDone
                          ? AppTheme.olive
                          : isCurrent
                              ? AppTheme.chocolate
                              : AppTheme.textMuted.withValues(alpha: 0.2),
                      boxShadow: isCurrent
                          ? [
                              BoxShadow(
                                color: AppTheme.chocolate.withValues(alpha: 0.3),
                                blurRadius: 12,
                              ),
                            ]
                          : null,
                    ),
                    child: Center(
                      child: isDone
                          ? const Icon(Icons.check, size: 20, color: Colors.white)
                          : Text(
                              '${index + 1}',
                              style: TextStyle(
                                color: isCurrent ? AppTheme.creamWhite : AppTheme.textMuted,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),
                  if (index < totalSteps - 1)
                    Expanded(
                      child: Container(
                        height: 2,
                        decoration: BoxDecoration(
                          color: isDone
                              ? AppTheme.chocolate
                              : AppTheme.textMuted.withValues(alpha: 0.3),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                labels.length > index ? labels[index] : '',
                style: TextStyle(
                  color: isDone || isCurrent
                      ? AppTheme.textDark.withValues(alpha: 0.7)
                      : AppTheme.textMuted,
                  fontSize: 9,
                  height: 1.2,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        );
      }),
    );
  }
}

class IconChip extends StatelessWidget {
  final IconData icon;
  final double size;
  final double iconSize;
  final Color bgColor;
  final Color iconColor;

  const IconChip({
    super.key,
    required this.icon,
    this.size = 40,
    this.iconSize = 20,
    required this.bgColor,
    required this.iconColor,
  });

  factory IconChip.present({IconData icon = Icons.check_rounded, double size = 40, double iconSize = 20}) {
    return IconChip(
      icon: icon,
      size: size,
      iconSize: iconSize,
      bgColor: AppTheme.successBg,
      iconColor: AppTheme.olive,
    );
  }

  factory IconChip.absent({IconData icon = Icons.close_rounded, double size = 40, double iconSize = 20}) {
    return IconChip(
      icon: icon,
      size: size,
      iconSize: iconSize,
      bgColor: AppTheme.errorBg,
      iconColor: AppTheme.dustyPink,
    );
  }

  factory IconChip.warning({IconData icon = Icons.warning_rounded, double size = 40, double iconSize = 20}) {
    return IconChip(
      icon: icon,
      size: size,
      iconSize: iconSize,
      bgColor: AppTheme.warningBg,
      iconColor: AppTheme.golden,
    );
  }

  factory IconChip.navy({IconData icon = Icons.person, double size = 40, double iconSize = 20}) {
    return IconChip(
      icon: icon,
      size: size,
      iconSize: iconSize,
      bgColor: AppTheme.navyBg,
      iconColor: AppTheme.chocolate,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: bgColor,
        boxShadow: [
          BoxShadow(
            color: AppTheme.cardShadow,
            blurRadius: 0,
            offset: const Offset(4, 6),
          ),
        ],
      ),
      child: Icon(icon, color: iconColor, size: iconSize),
    );
  }
}
