import 'package:flutter/material.dart';

/// 1. Animasi Masuk Bertahap (Fade + Slide Up + Scale Halus)
class GerakEntrance extends StatefulWidget {
  final Widget child;
  final int delayMs;
  final Offset beginOffset;

  const GerakEntrance({
    super.key,
    required this.child,
    this.delayMs = 0,
    this.beginOffset = const Offset(0, 0.06),
  });

  @override
  State<GerakEntrance> createState() => _GerakEntranceState();
}

class _GerakEntranceState extends State<GerakEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );
    final curved =
        CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
    _fade = curved;
    _slide = Tween<Offset>(
      begin: widget.beginOffset,
      end: Offset.zero,
    ).animate(curved);
    _scale = Tween<double>(begin: 0.97, end: 1.0).animate(curved);

    Future.delayed(Duration(milliseconds: widget.delayMs), () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(
        position: _slide,
        child: ScaleTransition(
          scale: _scale,
          child: widget.child,
        ),
      ),
    );
  }
}

/// 2. Animasi Radar / Denyut Energi untuk Indikator Aktif
class GerakPulseBeacon extends StatefulWidget {
  final Widget child;
  final Color pulseColor;
  final bool isActive;

  const GerakPulseBeacon({
    super.key,
    required this.child,
    this.pulseColor = const Color(0xFF0B5A9E),
    this.isActive = true,
  });

  @override
  State<GerakPulseBeacon> createState() => _GerakPulseBeaconState();
}

class _GerakPulseBeaconState extends State<GerakPulseBeacon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    if (widget.isActive) _controller.repeat();
  }

  @override
  void didUpdateWidget(covariant GerakPulseBeacon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.isActive && _controller.isAnimating) {
      _controller.stop();
    }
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
        final scale = 1.0 + (_controller.value * 0.35);
        final opacity = (1.0 - _controller.value).clamp(0.0, 0.45);
        return Stack(
          alignment: Alignment.center,
          children: [
            if (widget.isActive)
              Transform.scale(
                scale: scale,
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.pulseColor.withValues(alpha: opacity),
                  ),
                ),
              ),
            child!,
          ],
        );
      },
      child: widget.child,
    );
  }
}

/// 3. Animasi Angka Menghitung Naik (Langkah, Jarak KM, Kalori)
class GerakAnimatedMetric extends StatelessWidget {
  final double targetValue;
  final int fractionDigits;
  final String suffix;
  final TextStyle style;

  const GerakAnimatedMetric({
    super.key,
    required this.targetValue,
    this.fractionDigits = 0,
    this.suffix = '',
    required this.style,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: targetValue),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutExpo,
      builder: (context, value, _) {
        final formatted = fractionDigits == 0
            ? value.round().toString()
            : value.toStringAsFixed(fractionDigits);
        return FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text('$formatted$suffix', style: style),
        );
      },
    );
  }
}

/// 4. Efek Sentuhan Membal (Spring Press) untuk Kartu & Tombol Interaktif
class GerakBouncyTap extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double scaleDown;

  const GerakBouncyTap({
    super.key,
    required this.child,
    this.onTap,
    this.scaleDown = 0.965,
  });

  @override
  State<GerakBouncyTap> createState() => _GerakBouncyTapState();
}

class _GerakBouncyTapState extends State<GerakBouncyTap>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 110),
      reverseDuration: const Duration(milliseconds: 180),
    );
    _scale = Tween<double>(begin: 1.0, end: widget.scaleDown).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) {
        _controller.reverse();
        widget.onTap?.call();
      },
      onTapCancel: () => _controller.reverse(),
      child: ScaleTransition(
        scale: _scale,
        child: widget.child,
      ),
    );
  }
}

/// 5. Animasi Ikon Mengambang Lembut (Floating Ambient)
class GerakFloatingIcon extends StatefulWidget {
  final Widget child;
  final double distance;

  const GerakFloatingIcon({
    super.key,
    required this.child,
    this.distance = 4.0,
  });

  @override
  State<GerakFloatingIcon> createState() => _GerakFloatingIconState();
}

class _GerakFloatingIconState extends State<GerakFloatingIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _offset;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
    _offset = Tween<double>(begin: -widget.distance, end: widget.distance)
        .animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _offset,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _offset.value),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}