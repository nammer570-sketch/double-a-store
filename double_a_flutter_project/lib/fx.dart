import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';

import 'core.dart';

/// Short sound effects + haptics. Sounds can be switched off in Profile.
class Sfx {
  static bool get enabled => Prefs.get('pref:sound') != '0';

  static Future<void> setEnabled(bool v) =>
      Prefs.set('pref:sound', v ? '1' : '0');

  static final Map<String, AudioPlayer> _players = {};

  static Future<void> play(String name) async {
    HapticFeedback.selectionClick();
    if (!enabled) return;
    try {
      final p = _players.putIfAbsent(name, () => AudioPlayer());
      await p.stop();
      await p.play(AssetSource('sounds/$name.wav'), volume: 0.55);
    } catch (_) {}
  }
}

/// A soft light sweep that glides over its child every few seconds.
class Shimmer extends StatefulWidget {
  final Widget child;
  final double radius;
  const Shimmer({super.key, required this.child, this.radius = 28});

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 3600))
    ..repeat();

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(widget.radius),
              child: AnimatedBuilder(
                animation: c,
                builder: (_, __) {
                  final t = (c.value / 0.4).clamp(0.0, 1.0);
                  final x = -1.6 + t * 3.2;
                  return DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment(x - 0.5, -0.4),
                        end: Alignment(x + 0.5, 0.4),
                        colors: [
                          Colors.white.withOpacity(0),
                          Colors.white.withOpacity(0.38),
                          Colors.white.withOpacity(0),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Card with a slowly rotating iridescent "hologram" border and foil sheen.
class HoloCard extends StatefulWidget {
  final Widget child;
  final Color fill;
  final EdgeInsets margin;
  final EdgeInsets padding;
  final double radius;

  const HoloCard({
    super.key,
    required this.child,
    required this.fill,
    this.margin = EdgeInsets.zero,
    this.padding = const EdgeInsets.all(14),
    this.radius = 16,
  });

  @override
  State<HoloCard> createState() => _HoloCardState();
}

class _HoloCardState extends State<HoloCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(
      vsync: this, duration: const Duration(seconds: 7))
    ..repeat();

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.radius;
    return Padding(
      padding: widget.margin,
      child: AnimatedBuilder(
        animation: c,
        builder: (_, child) {
          final a = c.value * 2 * math.pi;
          return Container(
            padding: const EdgeInsets.all(1.8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(r),
              gradient: SweepGradient(
                transform: GradientRotation(a),
                colors: const [
                  gold,
                  Color(0xFFFFF1B8),
                  Color(0xFF7FE3FF),
                  Color(0xFFD9A6FF),
                  Color(0xFFFF9EC7),
                  gold,
                ],
              ),
              boxShadow: [
                BoxShadow(
                    color: gold.withOpacity(0.28),
                    blurRadius: 16,
                    spreadRadius: 1),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(r - 1.5),
              child: Stack(
                children: [
                  Container(
                      color: widget.fill,
                      padding: widget.padding,
                      width: double.infinity,
                      child: child),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment(-1 + math.sin(a) * 0.8, -1),
                            end: Alignment(1 + math.cos(a) * 0.8, 1),
                            colors: [
                              const Color(0xFF7FE3FF).withOpacity(0.10),
                              Colors.transparent,
                              const Color(0xFFD9A6FF).withOpacity(0.12),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
        child: widget.child,
      ),
    );
  }
}

/// Expanding glowing rings behind [child] (used on the order-confirmed check).
class PulseRings extends StatefulWidget {
  final Widget child;
  final double size;
  const PulseRings({super.key, required this.child, this.size = 200});

  @override
  State<PulseRings> createState() => _PulseRingsState();
}

class _PulseRingsState extends State<PulseRings>
    with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2400))
    ..repeat();

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: c,
        builder: (_, child) {
          final rings = <Widget>[];
          for (var i = 0; i < 3; i++) {
            final t = (c.value + i / 3) % 1.0;
            rings.add(Opacity(
              opacity: (1 - t) * 0.5,
              child: Container(
                width: 120 + (widget.size - 120) * t,
                height: 120 + (widget.size - 120) * t,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: Color.lerp(gold, const Color(0xFF7FE3FF), t)!,
                      width: 2),
                ),
              ),
            ));
          }
          return Stack(
              alignment: Alignment.center, children: [...rings, child!]);
        },
        child: widget.child,
      ),
    );
  }
}

/// Plays the success sound and rains confetti once over [child].
class ConfettiOverlay extends StatefulWidget {
  final Widget child;
  const ConfettiOverlay({super.key, required this.child});

  @override
  State<ConfettiOverlay> createState() => _ConfettiOverlayState();
}

class _ConfettiOverlayState extends State<ConfettiOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 3600))
    ..forward();
  late final List<_Bit> bits;

  @override
  void initState() {
    super.initState();
    final r = math.Random(11);
    const colors = [
      gold,
      Color(0xFFFFF1B8),
      Color(0xFF7FE3FF),
      Color(0xFFD9A6FF),
      Color(0xFFFF9EC7),
      Colors.white,
    ];
    bits = List.generate(
        46,
        (i) => _Bit(
              x: r.nextDouble(),
              speed: 0.8 + r.nextDouble() * 0.9,
              phase: r.nextDouble() * 6.28,
              size: 6 + r.nextDouble() * 7,
              color: colors[r.nextInt(colors.length)],
              delay: r.nextDouble() * 0.25,
            ));
    Sfx.play('success');
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: c,
              builder: (_, __) =>
                  CustomPaint(painter: _ConfettiPainter(bits, c.value)),
            ),
          ),
        ),
      ],
    );
  }
}

class _Bit {
  final double x, speed, phase, size, delay;
  final Color color;
  _Bit({
    required this.x,
    required this.speed,
    required this.phase,
    required this.size,
    required this.color,
    required this.delay,
  });
}

class _ConfettiPainter extends CustomPainter {
  final List<_Bit> bits;
  final double t;
  _ConfettiPainter(this.bits, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    for (final b in bits) {
      final lt = ((t - b.delay) / (1 - b.delay)).clamp(0.0, 1.0);
      if (lt <= 0) continue;
      final y = -20 + lt * b.speed * (size.height + 60);
      final x = b.x * size.width + math.sin(lt * 9 + b.phase) * 22;
      final paint = Paint()
        ..color = b.color.withOpacity((1 - lt * lt).clamp(0.0, 1.0));
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(lt * 8 + b.phase);
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromCenter(
                  center: Offset.zero, width: b.size, height: b.size * 0.55),
              const Radius.circular(2)),
          paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) => old.t != t;
}


/// Grey shimmering placeholder shown while an image loads.
class Skeleton extends StatefulWidget {
  final double radius;
  const Skeleton({super.key, this.radius = 12});

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1300))
    ..repeat();

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = settings.dark;
    final base = dark ? const Color(0xFF2A2A2D) : const Color(0xFFEDEDED);
    final hi = dark ? const Color(0xFF3C3C41) : const Color(0xFFF9F9F9);
    return AnimatedBuilder(
      animation: c,
      builder: (_, __) {
        final x = -1.5 + c.value * 3;
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            gradient: LinearGradient(
              begin: Alignment(x - 1, 0),
              end: Alignment(x + 1, 0),
              colors: [base, hi, base],
            ),
          ),
        );
      },
    );
  }
}

/// Gently floats its child up and down.
class Floating extends StatefulWidget {
  final Widget child;
  const Floating({super.key, required this.child});

  @override
  State<Floating> createState() => _FloatingState();
}

class _FloatingState extends State<Floating>
    with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2200))
    ..repeat(reverse: true);

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: c,
      builder: (_, child) => Transform.translate(
          offset: Offset(0, -8 * Curves.easeInOut.transform(c.value)),
          child: child),
      child: widget.child,
    );
  }
}

/// Product photo on a soft "studio" floor shadow.
class StudioPhoto extends StatelessWidget {
  final String src;
  const StudioPhoto(this.src, {super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Align(
          alignment: const Alignment(0, 0.92),
          child: FractionallySizedBox(
            widthFactor: 0.62,
            child: Container(
              height: 12,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(60),
                gradient: RadialGradient(colors: [
                  Colors.black.withOpacity(settings.dark ? 0.45 : 0.16),
                  Colors.transparent,
                ]),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: ProductImage(src, fit: BoxFit.contain),
        ),
      ],
    );
  }
}

/// Swipeable photo gallery with dots (falls back to one photo).
class ProductGallery extends StatefulWidget {
  final List<String> sources;
  final void Function(String src) onTap;
  const ProductGallery({super.key, required this.sources, required this.onTap});

  @override
  State<ProductGallery> createState() => _ProductGalleryState();
}

class _ProductGalleryState extends State<ProductGallery> {
  int page = 0;

  @override
  Widget build(BuildContext context) {
    final s = widget.sources;
    if (s.length < 2) {
      return GestureDetector(
        onTap: () => widget.onTap(s.first),
        child: StudioPhoto(s.first),
      );
    }
    return Stack(
      children: [
        PageView.builder(
          itemCount: s.length,
          onPageChanged: (i) => setState(() => page = i),
          itemBuilder: (_, i) => GestureDetector(
            onTap: () => widget.onTap(s[i]),
            child: StudioPhoto(s[i]),
          ),
        ),
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < s.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == page ? 18 : 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: i == page ? gold : Colors.black26,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}


/// Floating "back to top" button that appears after scrolling down.
class ScrollTopWrap extends StatelessWidget {
  final ScrollController controller;
  final Widget child;

  const ScrollTopWrap({super.key, required this.controller, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        Positioned(
          right: 16,
          bottom: 16,
          child: AnimatedBuilder(
            animation: controller,
            builder: (_, __) {
              final show = controller.hasClients && controller.offset > 500;
              return AnimatedScale(
                scale: show ? 1 : 0,
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutBack,
                child: FloatingActionButton.small(
                  heroTag: null,
                  backgroundColor: gold,
                  foregroundColor: ink,
                  elevation: 3,
                  onPressed: show
                      ? () {
                          Sfx.play('tap');
                          controller.animateTo(0,
                              duration: const Duration(milliseconds: 450),
                              curve: Curves.easeOutCubic);
                        }
                      : null,
                  child: const Icon(Icons.keyboard_arrow_up_rounded),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
