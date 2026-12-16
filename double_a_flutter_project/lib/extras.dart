import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide Text;

import 'core.dart';

/// Remembers the last products the customer opened (on this phone).
class Recent {
  static final ValueNotifier<int> tick = ValueNotifier<int>(0);

  static List<String> get ids {
    final raw = Prefs.get(pk('recent'));
    return raw.isEmpty ? <String>[] : raw.split(',');
  }

  static Future<void> add(String id) async {
    final list = ids;
    list.remove(id);
    list.insert(0, id);
    if (list.length > 10) list.removeRange(10, list.length);
    await Prefs.set(pk('recent'), list.join(','));
    tick.value++;
  }
}

/// "Recently viewed" row on the home screen.
class RecentlyViewedRow extends StatelessWidget {
  const RecentlyViewedRow({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: Recent.tick,
      builder: (context, _, __) {
        final items = <Product>[];
        for (final id in Recent.ids) {
          final p = findProduct(id);
          if (p != null && p.available) items.add(p);
          if (items.length >= 8) break;
        }
        if (items.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 18, 20, 6),
              child: Text('Recently viewed:',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            ),
            SizedBox(
              height: 330,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (_, i) => SizedBox(
                  width: 170,
                  child: ProductCard(product: items[i], heroScope: 'recent'),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Birthday offer: shown on the customer's birthday when the admin created a
/// promo code named BIRTHDAY (Admin > Promos).
class BirthdayCard extends StatefulWidget {
  const BirthdayCard({super.key});

  @override
  State<BirthdayCard> createState() => _BirthdayCardState();
}

class _BirthdayCardState extends State<BirthdayCard> {
  late final Future<String?> _future = _load();

  Future<String?> _load() async {
    final parts = Prefs.get(pk('birth')).split('-');
    if (parts.length != 3) return null;
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    final now = DateTime.now();
    if (m != now.month || d != now.day) return null;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('promos')
          .doc('BIRTHDAY')
          .get()
          .timeout(const Duration(seconds: 6));
      final data = doc.data();
      if (data == null || data['active'] == false) return null;
      final exp = data['expiresAt'];
      if (exp is Timestamp && exp.toDate().isBefore(now)) return null;
      return '${data['percent']}';
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _future,
      builder: (context, snap) {
        final pct = snap.data;
        if (pct == null) return const SizedBox.shrink();
        return Container(
          margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: gold,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              const Icon(Icons.cake_outlined, color: ink, size: 30),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Happy birthday!',
                        style: TextStyle(
                            color: ink,
                            fontWeight: FontWeight.bold,
                            fontSize: 17)),
                    Text('Use code BIRTHDAY for $pct% off today.',
                        style: const TextStyle(color: ink, fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Opens a product photo full screen with pinch-to-zoom.
void showProductZoom(BuildContext context, String src) {
  showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      insetPadding: const EdgeInsets.all(12),
      backgroundColor: const Color(0xFF2A2A2D),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              height: MediaQuery.of(ctx).size.height * 0.6,
              width: double.infinity,
              child: InteractiveViewer(
                minScale: 1,
                maxScale: 4,
                child: ProductImage(src, fit: BoxFit.contain),
              ),
            ),
          ),
          Positioned(
            top: 4,
            right: 4,
            child: IconButton(
              icon: const Icon(Icons.close, color: Colors.white),
              onPressed: () => Navigator.pop(ctx),
            ),
          ),
        ],
      ),
    ),
  );
}

/// First-launch welcome slides.
class OnboardingScreen extends StatefulWidget {
  final Widget next;
  const OnboardingScreen({super.key, required this.next});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final controller = PageController();
  int page = 0;

  static const slides = [
    [Icons.fitness_center, 'Gear up for your goals',
        'Supplements, gym wear and equipment in one place.'],
    [Icons.local_shipping_outlined, 'Delivery across Egypt',
        'Cash on delivery, and free shipping on orders above EGP 2,500.'],
    [Icons.receipt_long, 'Track every order',
        'Follow your order from confirmation to your door.'],
  ];

  Future<void> _finish() async {
    await Prefs.set('pref:onboarded', '1');
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => widget.next));
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: darkBg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Row(
                children: [
                  TextButton(
                    onPressed: () => settings.setArabic(!settings.ar),
                    child: Text(settings.ar ? 'English' : 'العربية',
                        style: const TextStyle(color: gold)),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: _finish,
                    child: const Text('Skip',
                        style: TextStyle(color: Colors.white70)),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: controller,
                itemCount: slides.length,
                onPageChanged: (i) => setState(() => page = i),
                itemBuilder: (_, i) {
                  final s = slides[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 130,
                          height: 130,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: gold, width: 3),
                          ),
                          child: Icon(s[0] as IconData, color: gold, size: 64),
                        ),
                        const SizedBox(height: 32),
                        Text(s[1] as String,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 26,
                                fontWeight: FontWeight.bold)),
                        const SizedBox(height: 12),
                        Text(s[2] as String,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 16)),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < slides.length; i++)
                  Container(
                    margin: const EdgeInsets.all(4),
                    width: i == page ? 22 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == page ? gold : Colors.white24,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: GoldButton(
                label: page == slides.length - 1 ? 'Get started' : 'Next',
                height: 54,
                fontSize: 19,
                onPressed: () {
                  if (page == slides.length - 1) {
                    _finish();
                  } else {
                    controller.nextPage(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOut);
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}


/// "You may also like" row at the bottom of the cart: best sellers and new
/// products that are not in the cart yet.
class CartSuggestions extends StatelessWidget {
  const CartSuggestions({super.key});

  @override
  Widget build(BuildContext context) {
    final items = <Product>[];
    for (final p in [...bestSellers, ...newArrivals]) {
      if (!p.available || app.cart.containsKey(p.id)) continue;
      if (items.any((x) => x.id == p.id)) continue;
      items.add(p);
      if (items.length >= 6) break;
    }
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        const Text('You may also like',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        SizedBox(
          height: 330,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) => SizedBox(
              width: 170,
              child: ProductCard(product: items[i], heroScope: 'cart'),
            ),
          ),
        ),
      ],
    );
  }
}
