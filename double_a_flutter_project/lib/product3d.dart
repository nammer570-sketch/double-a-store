import 'dart:math' as math;

import 'package:flutter/material.dart' hide Text;

import 'core.dart';
import 'fx.dart';

/// Interactive "3D" product viewer: drag to spin, pinch to zoom, auto-rotate,
/// holographic platform and moving light. Built from the product photo as a
/// layered slab, so it works without 3D model files.
class Product3DViewScreen extends StatefulWidget {
  final Product product;
  const Product3DViewScreen({super.key, required this.product});

  @override
  State<Product3DViewScreen> createState() => _Product3DViewScreenState();
}

class _Product3DViewScreenState extends State<Product3DViewScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController ticker = AnimationController(
      vsync: this, duration: const Duration(seconds: 1))
    ..addListener(_tick)
    ..repeat();

  double rotY = 0.55, rotX = -0.12, scale = 1, baseScale = 1, vel = 0;
  bool auto = true, dragging = false;

  void _tick() {
    if (!mounted) return;
    setState(() {
      if (dragging) return;
      if (vel.abs() > 0.0008) {
        rotY += vel;
        vel *= 0.94;
      } else if (auto) {
        rotY += 0.012;
      }
    });
  }

  @override
  void dispose() {
    ticker.dispose();
    super.dispose();
  }

  void _reset() {
    setState(() {
      rotY = 0;
      rotX = -0.12;
      scale = 1;
      vel = 0;
    });
  }

  Widget _layer(String src, double size, double z, int kind, {double? yaw}) {
    // kind: 0 back, 1 middle, 2 front
    final m = Matrix4.identity()
      ..setEntry(3, 2, 0.0011)
      ..rotateX(rotX)
      ..rotateY(yaw ?? rotY)
      ..translate(0.0, 0.0, z);
    Widget img = Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F3F3),
        borderRadius: BorderRadius.circular(26),
      ),
      child: ProductImage(src, fit: BoxFit.contain),
    );
    if (kind != 2) {
      img = ColorFiltered(
        colorFilter: ColorFilter.mode(
            Colors.black.withOpacity(kind == 0 ? 0.35 : 0.62), BlendMode.srcATop),
        child: img,
      );
    } else {
      final g = math.sin(rotY) * 1.4;
      img = Stack(
        children: [
          img,
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(26),
                  gradient: LinearGradient(
                    begin: Alignment(-1 + g, -1),
                    end: Alignment(0 + g, 1),
                    colors: [
                      Colors.white.withOpacity(0),
                      Colors.white.withOpacity(0.30),
                      Colors.white.withOpacity(0),
                    ],
                    stops: const [0.2, 0.5, 0.8],
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }
    return Transform(alignment: Alignment.center, transform: m, child: img);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final w = MediaQuery.of(context).size.width;
    final size = math.min(w * 0.68, 300.0) * scale;
    final srcs = [p.image, ...p.images];
    final layers = <MapEntry<double, Widget>>[];
    if (srcs.length >= 3) {
      // Real multi-angle spin: the angle picks which photo is shown.
      final k = srcs.length;
      final sector = 2 * math.pi / k;
      var a = rotY % (2 * math.pi);
      if (a < 0) a += 2 * math.pi;
      final idx = (a / sector).floor() % k;
      final within = (a % sector) / sector - 0.5;
      layers.add(MapEntry(
          0.0, _layer(srcs[idx], size, 0, 2, yaw: within * 0.45)));
    } else {
      const n = 9;
      const thick = 34.0;
      for (var i = 0; i < n; i++) {
        final z = (i / (n - 1) - 0.5) * thick;
        final depth = z * math.cos(rotY) * math.cos(rotX);
        layers.add(MapEntry(
            depth,
            _layer(p.image, size, z, i == n - 1 ? 2 : (i == 0 ? 0 : 1))));
      }
      layers.sort((a, b) => a.key.compareTo(b.key));
    }
    // If we are looking at the back, the "front" layer is drawn first; that is
    // fine because the sort follows real depth.
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.2),
            radius: 1.1,
            colors: [Color(0xFF2A2412), Color(0xFF111113), Color(0xFF050506)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(
                  children: [
                    SoftIconButton(
                        icon: Icons.close,
                        onTap: () => Navigator.of(context).pop()),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700)),
                          Text('${p.price} EGP',
                              style: const TextStyle(
                                  color: gold,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: gold,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text('3D',
                          style: TextStyle(
                              color: ink, fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onScaleStart: (d) {
                    dragging = true;
                    baseScale = scale;
                    vel = 0;
                  },
                  onScaleUpdate: (d) {
                    setState(() {
                      rotY += d.focalPointDelta.dx * 0.011;
                      rotX = (rotX - d.focalPointDelta.dy * 0.005)
                          .clamp(-0.55, 0.55);
                      vel = d.focalPointDelta.dx * 0.011;
                      if (d.pointerCount > 1) {
                        scale = (baseScale * d.scale).clamp(0.7, 1.6);
                      }
                    });
                  },
                  onScaleEnd: (_) => dragging = false,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned(
                        bottom: 40,
                        child: CustomPaint(
                          size: Size(w * 0.9, 120),
                          painter: _PlatformPainter(rotY),
                        ),
                      ),
                      for (final e in layers) e.value,
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
                child: Text('Drag to rotate, pinch to zoom',
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.6), fontSize: 12)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 6),
                child: Row(
                  children: [
                    _pill(
                        auto ? Icons.pause_circle_outline : Icons.play_circle_outline,
                        'Auto-rotate',
                        () => setState(() => auto = !auto),
                        on: auto),
                    const SizedBox(width: 10),
                    _pill(Icons.refresh, 'Reset view', _reset),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
                child: GoldButton(
                  label: p.available ? 'Add to cart' : 'Sold out',
                  height: 54,
                  fontSize: 18,
                  onPressed: p.available
                      ? () {
                          app.add(p.id);
                          showMsg(context, 'Added to cart');
                        }
                      : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pill(IconData icon, String label, VoidCallback onTap,
      {bool on = false}) {
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: on ? gold : Colors.white.withOpacity(0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withOpacity(0.14)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: on ? ink : Colors.white),
            const SizedBox(width: 6),
            Text(label,
                style: TextStyle(
                    color: on ? ink : Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

/// Holographic platform under the product: glowing rings with a turning sweep.
class _PlatformPainter extends CustomPainter {
  final double rot;
  _PlatformPainter(this.rot);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final glow = Paint()
      ..shader = RadialGradient(colors: [
        gold.withOpacity(0.35),
        Colors.transparent,
      ]).createShader(Rect.fromCenter(
          center: c, width: size.width, height: size.height));
    canvas.drawOval(
        Rect.fromCenter(center: c, width: size.width, height: size.height),
        glow);
    for (var i = 0; i < 3; i++) {
      final f = 0.45 + i * 0.22;
      final rect = Rect.fromCenter(
          center: c, width: size.width * f, height: size.height * f);
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..shader = SweepGradient(
          transform: GradientRotation(rot * (i.isEven ? 1 : -1)),
          colors: const [
            gold,
            Color(0x00F7BC00),
            Color(0xFF7FE3FF),
            Color(0x00D9A6FF),
            gold,
          ],
        ).createShader(rect);
      canvas.drawOval(rect, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _PlatformPainter old) => old.rot != rot;
}
