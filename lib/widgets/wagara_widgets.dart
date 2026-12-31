import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/uwitku_theme.dart';
import '../utils/formatters.dart';

enum SummaryCardTone { income, expense, cream, sakura }

class WagaraCanvasBackground extends StatelessWidget {
  final Widget child;
  final Widget? backgroundOverlay;
  const WagaraCanvasBackground({super.key, required this.child, this.backgroundOverlay});

  @override
  Widget build(BuildContext context) {
    final t = context.uwit;
    return Stack(
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.0, 0.42, 1.0],
                colors: [t.canvasGradTop, t.canvasGradMid, t.canvasGradBot],
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.7, -0.95),
                  radius: 0.9,
                  colors: [t.canvasGlow, Colors.transparent],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: 0,
          right: 0,
          width: 320,
          height: 170,
          child: IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _SeigaihaPainter(
                  baseColor: t.accentPrimary,
                  baseOpacity: t.motifOpacity * 0.65,
                  fadeCenter: const Alignment(0.92, -0.85),
                  fadeRadiusFactor: 0.92,
                  cellWidth: 56,
                  cellHeight: 28,
                ),
              ),
            ),
          ),
        ),
        if (backgroundOverlay != null) Positioned.fill(child: backgroundOverlay!),
        Positioned.fill(child: child),
      ],
    );
  }
}

class AsanohaPatternPainter extends CustomPainter {
  final Color strokeColor;
  const AsanohaPatternPainter({required this.strokeColor});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final paint = Paint()
      ..color = strokeColor
      ..strokeWidth = 0.85
      ..style = PaintingStyle.stroke;

    const w = 48.0;
    const h = 83.14;
    final cols = (size.width / w).ceil() + 1;
    final rows = (size.height / h).ceil() + 1;

    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final ox = c * w;
        final oy = r * h;
        canvas.drawLine(Offset(ox, oy), Offset(ox + w, oy), paint);
        canvas.drawLine(Offset(ox, oy + h * 0.5), Offset(ox + w, oy + h * 0.5), paint);
        canvas.drawLine(Offset(ox, oy), Offset(ox + w * 0.5, oy + h * 0.5), paint);
        canvas.drawLine(Offset(ox + w * 0.5, oy + h * 0.5), Offset(ox + w, oy), paint);
        canvas.drawLine(Offset(ox, oy + h), Offset(ox + w * 0.5, oy + h * 0.5), paint);
        canvas.drawLine(Offset(ox + w * 0.5, oy + h * 0.5), Offset(ox + w, oy + h), paint);
        canvas.drawLine(Offset(ox + w * 0.5, oy + h / 6), Offset(ox + w * 0.5, oy + h * 5 / 6), paint);
        canvas.drawLine(Offset(ox, oy), Offset(ox + w * 0.5, oy + h / 6), paint);
        canvas.drawLine(Offset(ox + w, oy), Offset(ox + w * 0.5, oy + h / 6), paint);
        canvas.drawLine(Offset(ox, oy + h), Offset(ox + w * 0.5, oy + h * 5 / 6), paint);
        canvas.drawLine(Offset(ox + w, oy + h), Offset(ox + w * 0.5, oy + h * 5 / 6), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant AsanohaPatternPainter oldDelegate) =>
      oldDelegate.strokeColor != strokeColor;
}

class _SeigaihaPainter extends CustomPainter {
  final Color baseColor;
  final double baseOpacity;
  final Alignment fadeCenter;
  final double fadeRadiusFactor;
  final double cellWidth;
  final double cellHeight;

  const _SeigaihaPainter({
    required this.baseColor,
    required this.baseOpacity,
    this.fadeCenter = const Alignment(0.94, 0.96),
    this.fadeRadiusFactor = 0.85,
    this.cellWidth = 46,
    this.cellHeight = 23,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0 || baseOpacity <= 0.01) return;
    canvas.clipRect(Offset.zero & size);

    final centerX = size.width * ((fadeCenter.x + 1) * 0.5);
    final centerY = size.height * ((fadeCenter.y + 1) * 0.5);
    final rx = math.max(1.0, size.width * fadeRadiusFactor);
    final ry = math.max(1.0, size.height * fadeRadiusFactor);

    final paint = Paint()
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;

    final cols = (size.width / cellWidth).ceil() + 2;
    final rows = (size.height / cellHeight).ceil() + 2;
    final r1 = cellWidth * 0.5;
    final r2 = cellWidth / 3;
    final r3 = cellWidth / 6;

    for (var row = 0; row < rows; row++) {
      final y = row * cellHeight;
      final offset = (row % 2 == 1) ? -cellWidth * 0.5 : 0.0;
      for (var col = -1; col < cols; col++) {
        final cx = col * cellWidth + offset + cellWidth * 0.5;
        final dx = (cx - centerX) / rx;
        final dy = (y - centerY) / ry;
        final dist = math.sqrt(dx * dx + dy * dy);
        final t = (1.0 - dist).clamp(0.0, 1.0);
        final alpha = baseOpacity * t * t;
        if (alpha <= 0.01) continue;

        paint.color = baseColor.withValues(alpha: alpha);
        final center = Offset(cx, y);
        canvas.drawArc(Rect.fromCircle(center: center, radius: r1), math.pi, math.pi, false, paint);
        canvas.drawArc(Rect.fromCircle(center: center, radius: r2), math.pi, math.pi, false, paint);
        canvas.drawArc(Rect.fromCircle(center: center, radius: r3), math.pi, math.pi, false, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SeigaihaPainter oldDelegate) =>
      oldDelegate.baseColor != baseColor ||
      oldDelegate.baseOpacity != baseOpacity ||
      oldDelegate.fadeCenter != fadeCenter ||
      oldDelegate.fadeRadiusFactor != fadeRadiusFactor ||
      oldDelegate.cellWidth != cellWidth ||
      oldDelegate.cellHeight != cellHeight;
}

class SeigaihaCard extends StatelessWidget {
  final Widget child;
  final bool highlight;
  final bool pinkMotif;
  final bool showMotif;
  final EdgeInsetsGeometry padding;

  const SeigaihaCard({
    super.key,
    required this.child,
    this.highlight = false,
    this.pinkMotif = false,
    this.showMotif = true,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    final t = context.uwit;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final motifBase = pinkMotif ? t.accentPrimary : t.income;

    return Container(
      decoration: BoxDecoration(
        color: highlight ? t.bgSurfaceCream : t.bgSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: highlight ? t.borderStrong : t.borderSubtle),
        boxShadow: [
          BoxShadow(
            color: isDark ? const Color(0x47000000) : const Color(0x14B03F5F),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: Stack(
          children: [
            if (showMotif)
              Positioned(
                right: 0,
                bottom: 0,
                width: 150,
                height: 88,
                child: IgnorePointer(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _SeigaihaPainter(
                        baseColor: motifBase,
                        baseOpacity: t.motifOpacity,
                        fadeCenter: const Alignment(0.94, 0.96),
                        fadeRadiusFactor: 0.88,
                      ),
                    ),
                  ),
                ),
              ),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );
  }
}

class AnimatedKpiCounter extends StatefulWidget {
  final double value;
  final String currency;
  final bool hidden;
  final TextStyle? style;
  final String? suffix;
  final TextStyle? suffixStyle;
  final Duration duration;

  const AnimatedKpiCounter({
    super.key,
    required this.value,
    required this.currency,
    this.hidden = false,
    this.style,
    this.suffix,
    this.suffixStyle,
    this.duration = const Duration(milliseconds: 560),
  });

  @override
  State<AnimatedKpiCounter> createState() => _AnimatedKpiCounterState();
}

class _AnimatedKpiCounterState extends State<AnimatedKpiCounter> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late Animation<double> _animation;
  late Tween<double> _tween;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: widget.duration);
    final curve = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic);
    _tween = Tween<double>(begin: 0, end: widget.value);
    _animation = _tween.animate(curve);
    if (!widget.hidden && widget.value != 0) {
      _ctrl.forward(from: 0);
    } else {
      _ctrl.value = 1;
    }
  }

  @override
  void didUpdateWidget(covariant AnimatedKpiCounter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration) {
      _ctrl.duration = widget.duration;
    }
    if (widget.hidden) {
      _tween = Tween<double>(begin: widget.value, end: widget.value);
      _ctrl.value = 1;
      return;
    }
    if (oldWidget.hidden && !widget.hidden) {
      _tween = Tween<double>(begin: 0, end: widget.value);
      _animation = _tween.animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
      _ctrl.forward(from: 0);
      return;
    }
    if (oldWidget.value != widget.value) {
      final current = _ctrl.isAnimating ? _animation.value : oldWidget.value;
      _tween = Tween<double>(begin: current, end: widget.value);
      _animation = _tween.animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
      _ctrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final displayed = (widget.hidden || reduceMotion || _ctrl.isCompleted)
            ? widget.value
            : _animation.value.roundToDouble();
        return RichText(
          text: TextSpan(
            children: [
              TextSpan(
                text: formatCurrency(displayed, widget.currency, hidden: widget.hidden),
                style: tabularStyle(widget.style),
              ),
              if (widget.suffix != null)
                TextSpan(
                  text: ' ${widget.suffix}',
                  style: widget.suffixStyle,
                ),
            ],
          ),
        );
      },
    );
  }
}

class SummaryCardWidget extends StatelessWidget {
  final String title;
  final String? formattedAmount;
  final double? amount;
  final String currency;
  final bool hidden;
  final IconData icon;
  final String hint;
  final SummaryCardTone tone;
  final bool highlight;
  final bool featured;
  final String? badge;
  final String? suffix;
  final Widget? headerAction;

  const SummaryCardWidget({
    super.key,
    required this.title,
    this.formattedAmount,
    this.amount,
    this.currency = 'IDR',
    this.hidden = false,
    required this.icon,
    required this.hint,
    this.tone = SummaryCardTone.cream,
    this.highlight = false,
    this.featured = false,
    this.badge,
    this.suffix,
    this.headerAction,
  }) : assert(amount != null || formattedAmount != null);

  (Color bg, Color fg, Color hintColor, bool pink) _toneColors(UwitKuColors t) {
    switch (tone) {
      case SummaryCardTone.income:
        return (t.iconCircleIncomeBg, t.iconCircleIncomeFg, t.incomeText, false);
      case SummaryCardTone.expense:
        return (t.iconCircleExpenseBg, t.iconCircleExpenseFg, t.expenseText, true);
      case SummaryCardTone.sakura:
        return (t.iconCircleSakuraBg, t.iconCircleSakuraFg, t.expenseText, true);
      case SummaryCardTone.cream:
        return (t.iconCircleCreamBg, t.iconCircleCreamFg, t.textSecondary, false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.uwit;
    final (iconBg, iconFg, hintColor, pink) = _toneColors(t);
    final iconBoxSize = featured ? 54.0 : 44.0;
    final iconRadius = featured ? 17.0 : 14.0;

    return SeigaihaCard(
      highlight: highlight,
      pinkMotif: pink,
      padding: EdgeInsets.all(featured ? 18 : 15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: iconBoxSize,
            height: iconBoxSize,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(iconRadius),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color.lerp(iconBg, Colors.white, 0.22)!, iconBg],
              ),
              border: Border.all(color: iconFg.withValues(alpha: 0.18)),
              boxShadow: [
                BoxShadow(
                  color: iconFg.withValues(alpha: 0.22),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Icon(icon, color: iconFg, size: featured ? 26 : 21),
          ),
          SizedBox(width: featured ? 16 : 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Text(
                            title,
                            style: TextStyle(
                              fontSize: featured ? 13 : 12,
                              fontWeight: featured ? FontWeight.w700 : FontWeight.w600,
                              color: t.textSecondary,
                            ),
                          ),
                          if (badge != null)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: iconBg,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                badge!,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: iconFg,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (headerAction != null) ...[
                      const SizedBox(width: 8),
                      headerAction!,
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                if (amount != null)
                  AnimatedKpiCounter(
                    value: amount!,
                    currency: currency,
                    hidden: hidden,
                    style: TextStyle(
                      fontSize: featured ? 26 : 20,
                      fontWeight: featured ? FontWeight.w800 : FontWeight.w700,
                      letterSpacing: featured ? -0.5 : -0.2,
                      color: t.textPrimary,
                      height: 1.15,
                    ),
                    suffix: suffix,
                    suffixStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: t.textSecondary,
                    ),
                  )
                else
                  RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text: formattedAmount!,
                          style: tabularStyle(
                            TextStyle(
                              fontSize: featured ? 26 : 20,
                              fontWeight: featured ? FontWeight.w800 : FontWeight.w700,
                              letterSpacing: featured ? -0.5 : -0.2,
                              color: t.textPrimary,
                              height: 1.15,
                            ),
                          ),
                        ),
                        if (suffix != null)
                          TextSpan(
                            text: ' $suffix',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: t.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                const SizedBox(height: 4),
                Text(
                  hint,
                  style: tabularStyle(
                    TextStyle(
                      fontSize: 11.5,
                      fontWeight: tone == SummaryCardTone.cream ? FontWeight.w500 : FontWeight.w600,
                      color: hintColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class SegmentedPillOption<T> {
  final T value;
  final String label;
  final Color? activeColor;
  final Color? activeTextColor;

  const SegmentedPillOption({
    required this.value,
    required this.label,
    this.activeColor,
    this.activeTextColor,
  });
}

class SegmentedPillBar<T> extends StatelessWidget {
  final List<SegmentedPillOption<T>> options;
  final T selectedValue;
  final ValueChanged<T> onChanged;
  final bool enabled;

  const SegmentedPillBar({
    super.key,
    required this.options,
    required this.selectedValue,
    required this.onChanged,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.uwit;
    return Container(
      height: 36,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: t.bgCanvas,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: t.borderSubtle),
      ),
      child: Row(
        children: [
          for (var i = 0; i < options.length; i++) ...[
            if (i > 0) const SizedBox(width: 3),
            Expanded(
              child: _SegmentedPillItem<T>(
                option: options[i],
                selected: options[i].value == selectedValue,
                enabled: enabled,
                onTap: () => onChanged(options[i].value),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SegmentedPillItem<T> extends StatelessWidget {
  final SegmentedPillOption<T> option;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  const _SegmentedPillItem({
    required this.option,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.uwit;
    final bg = selected ? (option.activeColor ?? t.accentPrimarySoft) : Colors.transparent;
    final border = selected ? t.accentPrimary.withValues(alpha: 0.45) : Colors.transparent;
    final fg = selected ? (option.activeTextColor ?? t.textPrimary) : t.textSecondary;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: enabled ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(7.5),
          border: Border.all(color: border),
        ),
          child: Text(
          option.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            letterSpacing: 0.1,
            color: enabled ? fg : fg.withValues(alpha: 0.5),
          ),
        ),
      ),
    );
  }
}

class UwitKuDropdownOption<T> {
  final T value;
  final String label;
  final Color? dotColor;

  const UwitKuDropdownOption({
    required this.value,
    required this.label,
    this.dotColor,
  });
}

class UwitKuDropdownField<T> extends StatefulWidget {
  final T? value;
  final List<UwitKuDropdownOption<T>> options;
  final ValueChanged<T?>? onChanged;
  final String? labelText;
  final String? hintText;
  final EdgeInsetsGeometry? contentPadding;
  final double maxMenuHeight;
  final bool enabled;

  const UwitKuDropdownField({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
    this.labelText,
    this.hintText,
    this.contentPadding,
    this.maxMenuHeight = 256,
    this.enabled = true,
  });

  @override
  State<UwitKuDropdownField<T>> createState() => _UwitKuDropdownFieldState<T>();
}

class _UwitKuDropdownFieldState<T> extends State<UwitKuDropdownField<T>> {
  bool _isOpen = false;

  UwitKuDropdownOption<T>? get _selectedOption {
    for (final opt in widget.options) {
      if (opt.value == widget.value) return opt;
    }
    return null;
  }

  Future<void> _openMenu() async {
    if (!widget.enabled || widget.options.isEmpty) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;

    final offset = box.localToGlobal(Offset.zero);
    final triggerRect = offset & box.size;

    setState(() => _isOpen = true);
    final picked = await Navigator.of(context, rootNavigator: true).push<_PickedDropdownValue<T>>(
      _UwitKuDropdownRoute<T>(
        triggerRect: triggerRect,
        options: widget.options,
        selectedValue: widget.value,
        maxMenuHeight: widget.maxMenuHeight,
      ),
    );
    if (!mounted) return;
    setState(() => _isOpen = false);
    if (picked != null) {
      widget.onChanged?.call(picked.value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.uwit;
    final selected = _selectedOption;
    final effectiveEnabled = widget.enabled && widget.onChanged != null;

    return InkWell(
      onTap: effectiveEnabled ? _openMenu : null,
      borderRadius: BorderRadius.circular(9),
      child: InputDecorator(
        isFocused: _isOpen,
        isEmpty: selected == null,
        decoration: InputDecoration(
          labelText: widget.labelText,
          hintText: widget.hintText,
          enabled: effectiveEnabled,
          contentPadding: widget.contentPadding ?? const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
        ),
        child: Row(
          children: [
            if (selected?.dotColor != null) ...[
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: selected!.dotColor, shape: BoxShape.circle),
              ),
              const SizedBox(width: 7),
            ],
            Expanded(
              child: selected != null
                  ? Text(
                      selected.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: effectiveEnabled ? t.textPrimary : t.textSecondary,
                      ),
                    )
                  : Text(
                      widget.hintText ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: t.textSecondary.withValues(alpha: 0.72),
                      ),
                    ),
            ),
            const SizedBox(width: 4),
            AnimatedRotation(
              turns: _isOpen ? 0.5 : 0.0,
              duration: const Duration(milliseconds: 140),
              child: Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: t.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Distinguish a dismissed overlay (null) from selecting an option whose value may be empty or null.
class _PickedDropdownValue<T> {
  final T value;
  const _PickedDropdownValue(this.value);
}

class _UwitKuDropdownRoute<T> extends PopupRoute<_PickedDropdownValue<T>> {
  final Rect triggerRect;
  final List<UwitKuDropdownOption<T>> options;
  final T? selectedValue;
  final double maxMenuHeight;
  final ScrollController _scrollController = ScrollController();

  _UwitKuDropdownRoute({
    required this.triggerRect,
    required this.options,
    required this.selectedValue,
    required this.maxMenuHeight,
  });

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Color? get barrierColor => Colors.transparent;

  @override
  bool get barrierDismissible => true;

  @override
  String? get barrierLabel => 'Tutup menu';

  @override
  Duration get transitionDuration => const Duration(milliseconds: 130);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final media = MediaQuery.of(context);
    final t = context.uwit;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenW = media.size.width;
    final minW = math.min(screenW - 16, math.max(triggerRect.width, 148.0));
    final maxW = math.min(screenW - 16, math.max(triggerRect.width, 240.0));
    final menuBg = isDark ? t.bgElevated : t.bgSurface;

    return SafeArea(
      child: CustomSingleChildLayout(
        delegate: _DropdownPositionDelegate(
          triggerRect: triggerRect,
          screenSize: media.size,
          viewPadding: media.padding,
        ),
        child: FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.97, end: 1.0).animate(
              CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
            ),
            child: Material(
              color: Colors.transparent,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: minW,
                  maxWidth: maxW,
                  maxHeight: maxMenuHeight,
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: menuBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: t.borderStrong),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: isDark ? 0.40 : 0.12),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(11),
                    child: Scrollbar(
                      controller: _scrollController,
                      thumbVisibility: options.length > 7,
                      child: ListView.builder(
                        controller: _scrollController,
                        primary: false,
                        padding: const EdgeInsets.all(5),
                        shrinkWrap: true,
                        itemCount: options.length,
                        itemBuilder: (ctx, index) {
                          final opt = options[index];
                          final isSelected = opt.value == selectedValue;
                          return Padding(
                            padding: EdgeInsets.only(bottom: index == options.length - 1 ? 0 : 2),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(8),
                                onTap: () => Navigator.of(context).pop(_PickedDropdownValue<T>(opt.value)),
                                child: Container(
                                  height: 34,
                                  padding: const EdgeInsets.symmetric(horizontal: 10),
                                  decoration: BoxDecoration(
                                    color: isSelected ? t.accentPrimarySoft : Colors.transparent,
                                    borderRadius: BorderRadius.circular(8),
                                    border: isSelected
                                        ? Border.all(color: t.accentPrimary.withValues(alpha: 0.35))
                                        : null,
                                  ),
                                  child: Row(
                                    children: [
                                      if (opt.dotColor != null) ...[
                                        Container(
                                          width: 8,
                                          height: 8,
                                          decoration: BoxDecoration(
                                            color: opt.dotColor,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                      ],
                                      Expanded(
                                        child: Text(
                                          opt.label,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                            color: t.textPrimary,
                                          ),
                                        ),
                                      ),
                                      if (isSelected) ...[
                                        const SizedBox(width: 6),
                                        Icon(
                                          Icons.check_rounded,
                                          size: 15,
                                          color: isDark ? t.accentPrimary : t.expenseText,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DropdownPositionDelegate extends SingleChildLayoutDelegate {
  final Rect triggerRect;
  final Size screenSize;
  final EdgeInsets viewPadding;

  _DropdownPositionDelegate({
    required this.triggerRect,
    required this.screenSize,
    required this.viewPadding,
  });

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    return constraints.loosen();
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    const gap = 4.0;
    const edge = 8.0;
    final left = triggerRect.left.clamp(edge, math.max(edge, size.width - childSize.width - edge)).toDouble();
    final spaceBelow = size.height - triggerRect.bottom - viewPadding.bottom - edge;
    final spaceAbove = triggerRect.top - viewPadding.top - edge;
    final showBelow = spaceBelow >= childSize.height || spaceBelow >= spaceAbove;
    final rawTop = showBelow ? triggerRect.bottom + gap : triggerRect.top - childSize.height - gap;
    final top = rawTop.clamp(edge, math.max(edge, size.height - childSize.height - edge)).toDouble();
    return Offset(left, top);
  }

  @override
  bool shouldRelayout(covariant _DropdownPositionDelegate oldDelegate) {
    return triggerRect != oldDelegate.triggerRect ||
        screenSize != oldDelegate.screenSize ||
        viewPadding != oldDelegate.viewPadding;
  }
}
