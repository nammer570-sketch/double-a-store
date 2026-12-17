import 'dart:async';
import 'package:flutter/material.dart' hide Text;

import 'core.dart';
import 'fx.dart';
import 'shop_screens.dart';

// ---------------------------------------------------------------------------
// Smooth page transitions (fade + gentle slide up)
// ---------------------------------------------------------------------------

class SmoothTransitions extends PageTransitionsBuilder {
  const SmoothTransitions();

  @override
  Widget buildTransitions<T>(
      PageRoute<T> route,
      BuildContext context,
      Animation<double> animation,
      Animation<double> secondaryAnimation,
      Widget child) {
    final curved =
        CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
    final out = CurvedAnimation(
        parent: secondaryAnimation, curve: Curves.easeInCubic);
    return FadeTransition(
      opacity: Tween<double>(begin: 0, end: 1).animate(curved),
      child: SlideTransition(
        position: Tween<Offset>(
                begin: const Offset(0, 0.05), end: Offset.zero)
            .animate(curved),
        child: FadeTransition(
          opacity: Tween<double>(begin: 1, end: 0.92).animate(out),
          child: child,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Deal of the day (rotates daily, live countdown to midnight)
// ---------------------------------------------------------------------------

class DealOfTheDay extends StatefulWidget {
  const DealOfTheDay({super.key});

  @override
  State<DealOfTheDay> createState() => _DealOfTheDayState();
}

class _DealOfTheDayState extends State<DealOfTheDay>
    with SingleTickerProviderStateMixin {
  Timer? timer;
  late final AnimationController bob = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2600))
    ..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    bob.dispose();
    super.dispose();
  }

  Product? _pick() {
    final deals = products
        .where((p) => p.available && p.oldPrice != null && p.oldPrice! > p.price)
        .toList();
    if (deals.isEmpty) return null;
    final day = DateTime.now().difference(DateTime(2024)).inDays;
    return deals[day % deals.length];
  }

  String _left() {
    final now = DateTime.now();
    final end = DateTime(now.year, now.month, now.day + 1);
    final d = end.difference(now);
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
  }

  @override
  Widget build(BuildContext context) {
    final p = _pick();
    if (p == null) return const SizedBox.shrink();
    final pct = (((p.oldPrice! - p.price) * 100) / p.oldPrice!).round();
    return GestureDetector(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => ProductDetailsScreen(product: p))),
      child: HoloCard(
        fill: const Color(0xFF15151A),
        margin: const EdgeInsets.fromLTRB(20, 18, 20, 0),
        padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
        radius: 20,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                        color: gold, borderRadius: BorderRadius.circular(8)),
                    child: const Text('DEAL OF THE DAY',
                        style: TextStyle(
                            color: ink,
                            fontSize: 11,
                            fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(height: 10),
                  Text(p.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text('${p.price} EGP',
                          style: const TextStyle(
                              color: gold,
                              fontSize: 18,
                              fontWeight: FontWeight.w800)),
                      const SizedBox(width: 8),
                      Text('${p.oldPrice} EGP',
                          style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 12,
                              decoration: TextDecoration.lineThrough)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                            color: const Color(0xFFD93025),
                            borderRadius: BorderRadius.circular(8)),
                        child: Text('\u200E-$pct%',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w800)),
                      ),
                      const SizedBox(width: 10),
                      const Icon(Icons.timer_outlined,
                          color: Colors.white70, size: 16),
                      const SizedBox(width: 4),
                      Text(_left(),
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w700)),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 118,
              height: 130,
              child: AnimatedBuilder(
                animation: bob,
                builder: (_, child) {
                  final t = Curves.easeInOut.transform(bob.value);
                  final m = Matrix4.identity()
                    ..setEntry(3, 2, 0.001)
                    ..rotateY((t - 0.5) * 0.5)
                    ..translate(0.0, -6 * t, 0.0);
                  return Transform(
                      alignment: Alignment.center, transform: m, child: child);
                },
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F3F3),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                          color: gold.withOpacity(0.35),
                          blurRadius: 22,
                          spreadRadius: 1),
                    ],
                  ),
                  child: ProductImage(p.image, fit: BoxFit.contain),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Compare two products
// ---------------------------------------------------------------------------

class Compare extends ChangeNotifier {
  final List<String> ids = [];

  /// Returns true when two products are ready to compare.
  bool toggle(String id) {
    if (ids.contains(id)) {
      ids.remove(id);
    } else {
      if (ids.length >= 2) ids.removeAt(0);
      ids.add(id);
    }
    notifyListeners();
    return ids.length == 2;
  }

  void clear() {
    ids.clear();
    notifyListeners();
  }
}

final compare = Compare();

void compareTap(BuildContext context, Product p) {
  final ready = compare.toggle(p.id);
  if (ready) {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const CompareScreen()));
  } else if (compare.ids.contains(p.id)) {
    showMsg(context, 'Added to compare. Open another product and tap Compare.');
  } else {
    showMsg(context, 'Removed from compare');
  }
}

class CompareScreen extends StatelessWidget {
  const CompareScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final items = compare.ids.map(findProduct).whereType<Product>().toList();
    return PageShell(
      title: 'Compare',
      centerTitle: true,
      bell: false,
      showNav: false,
      child: items.length < 2
          ? const EmptyState('Pick two products to compare.',
              icon: Icons.compare_arrows)
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final p in items)
                      Expanded(
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 5),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: surfaceC,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: borderC),
                          ),
                          child: Column(
                            children: [
                              Container(
                                height: 130,
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(colors: photoPanelC),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: ProductImage(p.image),
                              ),
                              const SizedBox(height: 10),
                              Text(p.name,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                _row('Price', items.map((p) => '${p.price} EGP').toList(),
                    best: _lowest(items)),
                _row(
                    'Discount',
                    items
                        .map((p) => p.oldPrice != null && p.oldPrice! > p.price
                            ? '\u200E-${(((p.oldPrice! - p.price) * 100) / p.oldPrice!).round()}%'
                            : '-')
                        .toList()),
                _row('Category', items.map((p) => p.category).toList()),
                _row('Details', items.map((p) => p.subtitle).toList()),
                _row('Availability',
                    items.map((p) => p.available ? 'In stock' : 'Sold out').toList()),
                const SizedBox(height: 16),
                Row(
                  children: [
                    for (final p in items)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          child: GoldButton(
                            label: p.available ? 'Add to cart' : 'Sold out',
                            height: 48,
                            fontSize: 14,
                            onPressed: p.available
                                ? () {
                                    app.add(p.id);
                                    showMsg(context, 'Added to cart');
                                  }
                                : null,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: () {
                    compare.clear();
                    Navigator.of(context).pop();
                  },
                  child: const Text('Clear comparison'),
                ),
              ],
            ),
    );
  }

  int _lowest(List<Product> items) {
    var best = 0;
    for (var i = 1; i < items.length; i++) {
      if (items[i].price < items[best].price) best = i;
    }
    return items[0].price == items[1].price ? -1 : best;
  }

  Widget _row(String label, List<String> values, {int best = -1}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: fillC,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(label,
              style: TextStyle(
                  color: mutedC, fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Row(
            children: [
              for (var i = 0; i < values.length; i++)
                Expanded(
                  child: Text(values[i],
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: i == best ? const Color(0xFF2E7D32) : textC)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}


// ---------------------------------------------------------------------------
// Splash screen (plays once per app launch)
// ---------------------------------------------------------------------------

bool _splashShown = false;

class SplashGate extends StatefulWidget {
  final Widget child;
  const SplashGate({super.key, required this.child});

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> {
  bool done = _splashShown;
  Timer? t;

  @override
  void initState() {
    super.initState();
    if (!done) {
      t = Timer(const Duration(milliseconds: 1700), () {
        _splashShown = true;
        if (mounted) setState(() => done = true);
      });
    }
  }

  @override
  void dispose() {
    t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 500),
      child: done
          ? KeyedSubtree(key: const ValueKey('app'), child: widget.child)
          : Scaffold(
              key: const ValueKey('splash'),
              backgroundColor: const Color(0xFF0A0A0A),
              body: Center(
                child: PulseRings(
                  size: 260,
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: gold,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                            color: gold.withOpacity(0.5),
                            blurRadius: 40,
                            spreadRadius: 6),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: const Text('AA',
                        style: TextStyle(
                            color: ink,
                            fontSize: 46,
                            fontWeight: FontWeight.w800)),
                  ),
                ),
              ),
            ),
    );
  }
}
