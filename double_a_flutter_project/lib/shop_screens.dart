import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart' hide Text;

import 'package:flutter/services.dart';

import 'admin.dart';
import 'catalog.dart';
import 'core.dart';
import 'product3d.dart';
import 'fx.dart';
import 'extras.dart';
import 'extras2.dart';
import 'info_screens.dart';
import 'orders.dart';
import 'reviews.dart';
import 'search.dart';

// ---------------------------------------------------------------------------
// Home
// ---------------------------------------------------------------------------

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final bannerC = PageController(viewportFraction: 0.86);
  int bannerIndex = 0;
  Timer? bannerTimer;

  static const banners = [
    'assets/images/banner_train.jpg',
    'assets/images/banner_style.jpg',
  ];

  @override
  void initState() {
    super.initState();
    bannerTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || !bannerC.hasClients) return;
      final next = (bannerIndex + 1) % banners.length;
      bannerC.animateToPage(
        next,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    bannerTimer?.cancel();
    bannerC.dispose();
    super.dispose();
  }

  void _open(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AppDrawer(),
      body: Column(
        children: [
          Container(
            color: headerC,
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
                    child: Row(
                      children: [
                        Builder(
                          builder: (ctx) => IconButton(
                            onPressed: () => Scaffold.of(ctx).openDrawer(),
                            icon: const Icon(Icons.menu, color: Colors.white),
                          ),
                        ),
                        const Spacer(),
                        Directionality(
                          textDirection: TextDirection.ltr,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              Text(
                                'Double ',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                'A',
                                style: TextStyle(
                                  color: gold,
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          onPressed: () => _open(const NotificationsScreen()),
                          icon: const Icon(Icons.notifications,
                              color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(30),
                      onTap: () => _open(const SearchScreen()),
                      child: Container(
                        height: 46,
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(color: Colors.white54, width: 1.2),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.search, color: Colors.white70),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Search products, brands, categories',
                                style: TextStyle(color: Colors.white60),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Icon(Icons.tune, color: Colors.white70, size: 20),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SizedBox(
                      height: 150,
                      child: PageView.builder(
                        controller: bannerC,
                        onPageChanged: (i) => setState(() => bannerIndex = i),
                        itemCount: banners.length,
                        itemBuilder: (_, i) => Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          child: GestureDetector(
                            onTap: () => _open(const OffersScreen()),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: Image.asset(banners[i], fit: BoxFit.cover),
                            ),
                          ),
                        ),
                      ),
                    ),
                  Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < banners.length; i++)
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              width: i == bannerIndex ? 20 : 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: i == bannerIndex ? gold : Colors.white38,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 14),
                ],
              ),
            ),
          ),
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              children: [
                for (final c in allCategories)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ActionChip(
                      label: Text(c),
                      backgroundColor: fillC,
                      side: BorderSide.none,
                      onPressed: () => _open(ProductGridScreen(
                        title: '$c :',
                        items: productsIn([c]),
                      )),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
 onRefresh: () async {
 await Catalog.init();
 if (mounted) setState(() {});
 },
 child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      ValueListenableBuilder<bool>(
                        valueListenable: Catalog.offline,
                        builder: (_, off, __) => off
                            ? Container(
                                margin:
                                    const EdgeInsets.fromLTRB(20, 10, 20, 0),
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: noteBgC,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                    'You seem to be offline. Showing saved data.',
                                    style: TextStyle(
                                        color: noteTextC, fontSize: 13)),
                              )
                            : const SizedBox.shrink(),
                      ),
                      const ActiveOrderCard(),
                      const BirthdayCard(),
                      const DealOfTheDay(),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _CategoryIcon(
                            'assets/images/cat_wraps.jpg',
                            'Bands & Wraps',
                            () => _open(ProductGridScreen(
                              title: 'Bands and wraps :',
                              items: productsIn(['Bands and wraps']),
                            )),
                          ),
                          _CategoryIcon(
                            'assets/images/cat_shirt.jpg',
                            'Gym Wear',
                            () => _open(ProductGridScreen(
                              title: 'Gym Wear:',
                              items: productsIn(['Gym Wear']),
                            )),
                          ),
                          _CategoryIcon(
                            'assets/images/cat_barbell.jpg',
                            'Equipments',
                            () => _open(ProductGridScreen(
                              title: 'Equipments :',
                              items: productsIn(['Equipments']),
                            )),
                          ),
                          _CategoryIcon(
                            'assets/images/cat_supplements.jpg',
                            'Supplements',
                            () => _open(const CategoriesScreen()),
                          ),
                        ],
                      ),
                      Container(
                        margin: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: noteBgC,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.local_shipping_outlined,
                                color: noteTextC),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Free shipping on orders above EGP 2,500',
                                style: TextStyle(
                                  color: noteTextC,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      _sectionHeader(
                        'Best Seller:',
                        () => _open(ProductGridScreen(
                          title: 'Best sellers :',
                          items: bestSellers,
                        )),
                      ),
                      _productRow(bestSellers, 'best', ranked: true),
                      _sectionHeader(
                        'New Arrivals:',
                        () => _open(ProductGridScreen(
                          title: 'New arrivals :',
                          items: newArrivals,
                        )),
                      ),
                      _productRow(newArrivals, 'new'),
                      const RecentlyViewedRow(),
                      const SizedBox(height: 12),
                    ],
                  )),
          ),
        ],
      ),
      bottomNavigationBar: const BottomBar(index: 0),
    );
  }

  Widget _sectionHeader(String title, VoidCallback onSeeAll) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 6),
        child: Row(
          children: [
            Container(
              width: 4,
              height: 24,
              margin: const EdgeInsetsDirectional.only(end: 10),
              decoration: BoxDecoration(
                color: gold,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Text(
              title,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const Spacer(),
            GestureDetector(
              onTap: onSeeAll,
              child: const Text(
                'see all',
                style: TextStyle(
                  color: gold,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      );

  Widget _productRow(List<Product> items, String scope,
          {bool ranked = false}) =>
      SizedBox(
        height: 330,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(width: 12),
          itemBuilder: (_, i) => SizedBox(
            width: 170,
            child: Stack(
              children: [
                ProductCard(product: items[i], heroScope: scope),
                if (ranked && i < 5)
                  Positioned(
                    top: 14,
                    left: 0,
                    right: 0,
                    child: IgnorePointer(
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: ink,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text('#${i + 1}',
                              style: const TextStyle(
                                  color: gold,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800)),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
}

class _CategoryIcon extends StatelessWidget {
  final String image, label;
  final VoidCallback onTap;

  const _CategoryIcon(this.image, this.label, this.onTap);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: const [
                BoxShadow(
                    color: Colors.black26, blurRadius: 6, offset: Offset(0, 2)),
              ],
            ),
            child: ClipOval(child: Image.asset(image, fit: BoxFit.cover)),
          ),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(fontSize: 11)),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Lists
// ---------------------------------------------------------------------------

class ProductGridScreen extends StatefulWidget {
  final String title;
  final List<Product> items;

  const ProductGridScreen({super.key, required this.title, required this.items});

  @override
  State<ProductGridScreen> createState() => _ProductGridScreenState();
}

class _ProductGridScreenState extends State<ProductGridScreen> {
  SortOption sort = SortOption.featured;
  bool onSale = false;
  bool inStockOnly = false;
  int band = 0; // 0 any, 1 under 500, 2 500-2000, 3 over 2000
  final scrollC = ScrollController();

  @override
  void dispose() {
    scrollC.dispose();
    super.dispose();
  }

  bool _passes(Product p) {
    if (onSale && p.oldPrice == null) return false;
    if (inStockOnly && !p.available) return false;
    if (band == 1 && p.price >= 500) return false;
    if (band == 2 && (p.price < 500 || p.price > 2000)) return false;
    if (band == 3 && p.price <= 2000) return false;
    return true;
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: FilterChip(
          label: Text(label),
          selected: selected,
          showCheckmark: false,
          selectedColor: gold,
          labelStyle: TextStyle(color: selected ? ink : textC),
          onSelected: (_) => onTap(),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final items =
        sortProducts(widget.items, sort).where(_passes).toList();
    return PageShell(
      title: widget.title,
      child: widget.items.isEmpty
          ? const EmptyState('Products coming soon.')
          : Column(
              children: [
                SortButton(
                  value: sort,
                  onChanged: (o) => setState(() => sort = o),
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      _chip('On sale', onSale,
                          () => setState(() => onSale = !onSale)),
                      _chip('In stock', inStockOnly,
                          () => setState(() => inStockOnly = !inStockOnly)),
                      _chip('Under 500', band == 1,
                          () => setState(() => band = band == 1 ? 0 : 1)),
                      _chip('500 - 2000', band == 2,
                          () => setState(() => band = band == 2 ? 0 : 2)),
                      _chip('Over 2000', band == 3,
                          () => setState(() => band = band == 3 ? 0 : 3)),
                    ],
                  ),
                ),
                Expanded(
                  child: items.isEmpty
                      ? const EmptyState('No products match your filters.')
                      : ScrollTopWrap(
                          controller: scrollC,
                          child: GridView.builder(
                          controller: scrollC,
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                          itemCount: items.length,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            childAspectRatio: 0.58,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                          ),
                          itemBuilder: (_, i) => TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: 1),
                            duration:
                                Duration(milliseconds: 280 + (i % 6) * 60),
                            curve: Curves.easeOut,
                            builder: (_, v, child) => Opacity(
                              opacity: v,
                              child: Transform.translate(
                                  offset: Offset(0, 16 * (1 - v)), child: child),
                            ),
                            child: ProductCard(product: items[i]),
                          ),
                        )),
                ),
              ],
            ),
    );
  }
}

class OffersScreen extends StatelessWidget {
  const OffersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final items = products.where((p) => p.oldPrice != null).toList();
    return ProductGridScreen(title: 'Exclusive Offers:', items: items);
  }
}

class FreeSampleScreen extends StatefulWidget {
  const FreeSampleScreen({super.key});

  @override
  State<FreeSampleScreen> createState() => _FreeSampleScreenState();
}

class _FreeSampleScreenState extends State<FreeSampleScreen> {
  SortOption sort = SortOption.featured;

  @override
  Widget build(BuildContext context) {
    final items = sortProducts(
        products.where((p) => p.freeSample).toList(), sort);
    return PageShell(
      title: 'Order free sample:',
      child: items.isEmpty
          ? const EmptyState('No samples available right now.')
          : Column(
              children: [
                SortButton(
                  value: sort,
                  onChanged: (o) => setState(() => sort = o),
                ),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (_, i) {
                      final p = items[i];
                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: borderC),
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 90,
                              height: 110,
                              child: ProductImage(p.image, fit: BoxFit.contain),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(p.name,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16)),
                                  Text(p.subtitle),
                                  const SizedBox(height: 6),
                                  const SizedBox.shrink(),
                                  const SizedBox(height: 8),
                                  SizedBox(
                                    height: 36,
                                    child: FilledButton(
                                      style: FilledButton.styleFrom(
                                        backgroundColor: btnC,
                                        shape: const StadiumBorder(),
                                      ),
                                      onPressed: () => showMsg(context,
                                          'Sample request received. We will contact you.'),
                                      child: const Text('Order sample'),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}

class FavouritesScreen extends StatefulWidget {
  const FavouritesScreen({super.key});

  @override
  State<FavouritesScreen> createState() => _FavouritesScreenState();
}

class _FavouritesScreenState extends State<FavouritesScreen> {
  SortOption sort = SortOption.featured;

  @override
  Widget build(BuildContext context) {
    return PageShell(
      title: 'Favourites:',
      navIndex: 3,
      child: ListenableBuilder(
        listenable: app,
        builder: (context, _) {
          final items = sortProducts(
              products.where((p) => app.isFav(p.id)).toList(), sort);
          if (items.isEmpty) {
            return const EmptyState(
              'No favourites yet. Tap the heart on a product to save it.',
              icon: Icons.favorite_border,
            );
          }
          return Column(
            children: [
              SortButton(
                value: sort,
                onChanged: (o) => setState(() => sort = o),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) {
                    final p = items[i];
                    return GestureDetector(
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => ProductDetailsScreen(product: p))),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: borderC),
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 90,
                              height: 110,
                              child: ProductImage(p.image, fit: BoxFit.contain),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(p.name,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16)),
                                  const SizedBox(height: 4),
                                  Text(p.subtitle),
                                  const SizedBox(height: 4),
                                  PriceText(p, size: 16),
                                  const SizedBox(height: 4),
                                  const SizedBox.shrink(),
                                ],
                              ),
                            ),
                            HeartButton(p.id),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  static const names = [
    'Creatine',
    'Whey protein',
    'Pre-workout',
    'Carb',
    'Mass gainer',
    'Vitamins',
    'Gym Wear',
    'Equipments',
    'Bands and wraps',
  ];

  @override
  Widget build(BuildContext context) {
    return PageShell(
      title: 'Categories :',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
        children: [
          for (final n in names)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Material(
                color: surfaceC,
                elevation: 3,
                shadowColor: Colors.black26,
                borderRadius: BorderRadius.circular(22),
                child: InkWell(
                  borderRadius: BorderRadius.circular(22),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => ProductGridScreen(
                      title: '$n :',
                      items: productsIn([n]),
                    ),
                  )),
                  child: SizedBox(
                    height: 50,
                    child: Center(
                      child: Text(
                        n,
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 4),
          GoldButton(
            label: 'Order free sample',
            height: 52,
            fontSize: 18,
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const FreeSampleScreen())),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Product details
// ---------------------------------------------------------------------------

class ProductDetailsScreen extends StatefulWidget {
  final Product product;
  final String? heroTag;
  const ProductDetailsScreen({super.key, required this.product, this.heroTag});

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  int qty = 1;
  bool expanded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance
        .addPostFrameCallback((_) => Recent.add(widget.product.id));
  }

  Widget _pill(String text, {Color? bg, Color? fg}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
            color: bg ?? fillC, borderRadius: BorderRadius.circular(20)),
        child: Text(text,
            style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w700, color: fg ?? softTextC)),
      );

  String _deliveryLine() {
    final gov = savedGovernorate;
    final fee = governorateFees[gov];
    if (fee == null) return 'Choose your governorate at checkout to see the delivery time.';
    final days = fee <= 60 ? '1 - 2' : (fee <= 80 ? '2 - 3' : '3 - 5');
    return 'Delivery to $gov: $days business days';
  }

  Widget _infoRow(IconData icon, String text, [VoidCallback? onTap]) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Icon(icon, size: 22, color: noteTextC),
              const SizedBox(width: 12),
              Expanded(child: Text(text, style: const TextStyle(fontSize: 14))),
              if (onTap != null) const Icon(Icons.chevron_right, color: Colors.black38),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final discount = p.oldPrice == null ? 0 : (100 - p.price * 100 / p.oldPrice!).round();
    final related = products.where((x) => x.category == p.category && x.id != p.id).take(8).toList();
    return Scaffold(
      body: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: settings.dark
                    ? const [Color(0xFF3E3E42), Color(0xFF303034)]
                    : const [Color(0xFFFFFFFF), Color(0xFFEDEDED)],
              ),
              borderRadius:
                  const BorderRadius.vertical(bottom: Radius.circular(36)),
            ),
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Row(
                      children: [
                        SoftIconButton(
                          icon: Icons.arrow_back,
                          onTap: () => Navigator.of(context).pop(),
                        ),
                        const Spacer(),
                        SoftIconButton(
                          icon: Icons.shopping_cart_outlined,
                          onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) => const CartScreen())),
                        ),
                        const SizedBox(width: 12),
                        HeartButton(p.id),
                      ],
                    ),
                  ),
                  Column(
                    children: [
                      SizedBox(
                    height: MediaQuery.of(context).size.height * 0.36,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(40, 6, 40, 24),
                      child: ProductGallery(
                        sources: [p.image, ...p.images],
                        onTap: (src) => showProductZoom(context, src),
                      ),
                    ),
                  ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                        child: Row(
                          children: [
                            Expanded(child: Pressable(
                          onTap: () => compareTap(context, p),
                          child: Container(
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 11),
                            decoration: BoxDecoration(
                              color: surfaceC,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: borderC),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.compare_arrows,
                                    color: textC, size: 18),
                                const SizedBox(width: 6),
                                Text('Compare',
                                    style: TextStyle(
                                        color: textC,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ),
                        )),
                            const SizedBox(width: 12),
                            Expanded(child: Pressable(
                          onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) =>
                                      Product3DViewScreen(product: p))),
                          child: Container(
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 11),
                            decoration: BoxDecoration(
                              color: ink,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: const [
                                BoxShadow(
                                    color: Colors.black26,
                                    blurRadius: 8,
                                    offset: Offset(0, 3)),
                              ],
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.view_in_ar_outlined,
                                    color: gold, size: 18),
                                SizedBox(width: 6),
                                Text('3D view',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ),
                        )),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.name,
                    style: const TextStyle(
                        fontSize: 24, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 2),
                  Text(p.subtitle,
                      style:
                          TextStyle(color: mutedC, fontSize: 14)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _pill(p.category),
                      if (p.bestSeller) _pill('Best seller', bg: gold, fg: Colors.black),
                      if (p.isNew) _pill('New', bg: Colors.black, fg: gold),
                      if (p.freeSample) _pill('Free sample available'),
                      if (discount > 0) _pill('\u200E-$discount%', bg: Colors.red, fg: Colors.white),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${p.price} EGP',
                        style: const TextStyle(
                          color: gold,
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      if (p.oldPrice != null) ...[
                        const SizedBox(width: 8),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            '${p.oldPrice} EGP',
                            style: const TextStyle(
                              color: Colors.red,
                              fontSize: 15,
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                        ),
                      ],
                      const Spacer(),
                      QtyControl(
                        qty: qty,
                        onMinus: () => setState(() => qty = max(1, qty - 1)),
                        onPlus: () => setState(() => qty = min(99, qty + 1)),
                      ),
                    ],
                  ),
                  if (p.oldPrice != null) ...[
                    const SizedBox(height: 6),
                    Text('You save ${p.oldPrice! - p.price} EGP',
                        style: const TextStyle(
                            color: Color(0xFF2E7D32),
                            fontWeight: FontWeight.bold)),
                  ],
                  const SizedBox(height: 16),
                  const Text('Description',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(p.description,
                      maxLines: expanded ? null : 4,
                      overflow:
                          expanded ? TextOverflow.visible : TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 14, height: 1.45, color: softTextC)),
                  if (p.description.length > 150)
                    TextButton(
                      style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(0, 32),
                          alignment: Alignment.centerLeft),
                      onPressed: () => setState(() => expanded = !expanded),
                      child: Text(expanded ? 'Show less' : 'Read more'),
                    ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: noteBgC,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        _infoRow(Icons.schedule, _deliveryLine()),
                        _infoRow(Icons.local_shipping_outlined,
                            'Free shipping on orders above $freeShippingFrom EGP'),
                        _infoRow(Icons.payments_outlined, 'Cash on delivery available'),
                        _infoRow(Icons.replay, 'Return and exchange policy', () {
                          Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) => const ReturnPolicyScreen()));
                        }),
                        _infoRow(Icons.share_outlined, 'Share on WhatsApp', () {
                          openLink(
                              context,
                              'https://wa.me/?text=${Uri.encodeComponent('${p.name} - ${p.price} EGP at Double A Store')}');
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  ReviewsSection(productId: p.id),
                  if (related.isNotEmpty) ...[
                    const SizedBox(height: 22),
                    const Text('You may also like',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    SizedBox(
                      height: 330,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: related.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 12),
                        itemBuilder: (_, i) => SizedBox(
                          width: 170,
                          child: ProductCard(product: related[i], heroScope: 'related'),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
            decoration: BoxDecoration(
              color: surfaceC,
              boxShadow: [
                BoxShadow(
                    color: Color(0x1A000000),
                    blurRadius: 12,
                    offset: Offset(0, -3)),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: GoldButton(
                      label: p.available ? 'Buy now' : 'Sold out',
                      height: 52,
                      fontSize: 19,
                      onPressed: !p.available
                          ? null
                          : () {
                              HapticFeedback.lightImpact();
                              app.add(p.id, qty);
                              Navigator.of(context).push(MaterialPageRoute(
                                  builder: (_) => const CartScreen()));
                            },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: btnC,
                          foregroundColor: Colors.white,
                          shape: const StadiumBorder(),
                        ),
                        onPressed: !p.available
                            ? null
                            : () {
                                HapticFeedback.lightImpact();
                                app.add(p.id, qty);
                                showMsg(context, 'Added to cart');
                              },
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(p.available ? 'Add to cart' : 'Out of stock',
                              maxLines: 1,
                              style: TextStyle(
                                  fontSize: 19, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Cart
// ---------------------------------------------------------------------------

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final promoC = TextEditingController();
  final scrollC = ScrollController();

  void _removeWithUndo(Product p, int n) {
    app.removeAll(p.id);
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      content: Text('${p.name} removed'),
      action: SnackBarAction(
        label: 'Undo',
        textColor: gold,
        onPressed: () => app.add(p.id, n),
      ),
    ));
  }

  @override
  void dispose() {
    scrollC.dispose();
    promoC.dispose();
    super.dispose();
  }

  Widget _summaryBlock() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 6, 4, 8),
      child: Column(
        children: [
                    if (app.subtotal < freeShippingFrom) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: app.subtotal / freeShippingFrom,
                          minHeight: 7,
                          color: gold,
                          backgroundColor: fillC,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Add ${freeShippingFrom - app.subtotal} EGP more for FREE shipping',
                        style: TextStyle(fontSize: 12, color: mutedC),
                      ),
                    ] else
                      const Text(
                        'You got FREE shipping!',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF2E7D32)),
                      ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: LightField(
                            hint: 'Enter promo code',
                            controller: promoC,
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          height: 48,
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                                backgroundColor: gold,
                                foregroundColor: ink,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14))),
                            onPressed: () async {
                              final err = await app.applyPromo(promoC.text);
                              if (!mounted) return;
                              showMsg(context, err ?? 'Promo code applied');
                            },
                            child: const Text('Apply'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SummaryRow('Subtotal:', '${app.subtotal} EGP'),
                    if (app.discount > 0)
                      SummaryRow('Promo discount:', '-${app.discount} EGP'),
                    SummaryRow(
                        'Shipping:',
                        app.standardShipping == 0
                            ? 'FREE'
                            : '${app.standardShipping} EGP${app.shippingKnown ? '' : ' (est.)'}'),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PageShell(
      title: 'My Cart :',
      navIndex: 1,
      bell: false,
      child: ListenableBuilder(
        listenable: app,
        builder: (context, _) {
          final ids = app.cart.keys.toList();
          if (ids.isEmpty) {
            return EmptyState(
              'Your cart is empty.',
              icon: Icons.shopping_cart_outlined,
              actionLabel: 'Start shopping',
              onAction: () => Navigator.of(context).popUntil((r) => r.isFirst),
            );
          }
          return Column(
            children: [
              Expanded(
                child: ScrollTopWrap(
                  controller: scrollC,
                  child: ListView.separated(
                  controller: scrollC,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  itemCount: ids.length + 2,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    if (i == ids.length) return const CartSuggestions();
                    if (i == ids.length + 1) return _summaryBlock();
                    final p = productById(ids[i]);
                    final n = app.cart[p.id] ?? 0;
                    return Dismissible(
                      key: ValueKey('cart-${p.id}'),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 24),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Icon(Icons.delete_outline,
                            color: Colors.white, size: 30),
                      ),
                      onDismissed: (_) {
                        final removed = n;
                        app.removeAll(p.id);
                        final messenger = ScaffoldMessenger.of(context);
                        messenger.hideCurrentSnackBar();
                        messenger.showSnackBar(SnackBar(
                          content: Text('${p.name} removed'),
                          action: SnackBarAction(
                            label: 'Undo',
                            textColor: gold,
                            onPressed: () => app.add(p.id, removed),
                          ),
                        ));
                      },
                      child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: borderC),
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 70,
                            height: 90,
                            child: ProductImage(p.image, fit: BoxFit.contain),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(p.name,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600)),
                                Text(p.subtitle,
                                    style: const TextStyle(fontSize: 12)),
                                const SizedBox(height: 4),
                                Text('${p.price * n} EGP',
                                    style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.bold)),
                                const SizedBox(height: 6),
                                QtyControl(
                                  qty: n,
                                  onMinus: () => app.removeOne(p.id),
                                  onPlus: () => app.add(p.id),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => _removeWithUndo(p, n),
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ),
                    ),
                    );
                  },
                )),
              ),
              Container(
                decoration: BoxDecoration(
                  color: surfaceC,
                  border: Border(top: BorderSide(color: borderC)),
                ),
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SummaryRow('Total:', '${app.total} EGP', bold: true),
                    const SizedBox(height: 8),
                    GoldButton(
                      label: 'Proceed to checkout',
                      height: 54,
                      fontSize: 19,
                      onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const CheckoutShippingScreen())),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Checkout (3 steps)
// ---------------------------------------------------------------------------

class CheckoutData {
  static bool express = false;
  static String notes = '';
  static String payment = 'Cash On Delivery (COD)';

  static bool get expressAvailable =>
      expressGovernorates.contains(savedGovernorate);

  static int get shipping =>
      (express && expressAvailable) ? expressShippingFee : app.standardShipping;

  static int get total => app.subtotal - app.discount + shipping;
}

class _StepBar extends StatelessWidget {
  final int step;
  final String label;

  const _StepBar(this.step, this.label);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: List.generate(
            3,
            (i) => Expanded(
              child: Container(
                height: 4,
                margin: const EdgeInsets.symmetric(horizontal: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFDDDDDD),
                  borderRadius: BorderRadius.circular(2),
                ),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(
                      begin: i < step - 1 ? 1.0 : 0.0,
                      end: i < step ? 1.0 : 0.0),
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeOutCubic,
                  builder: (_, v, __) => Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: FractionallySizedBox(
                      widthFactor: v,
                      child: Container(
                        decoration: BoxDecoration(
                          color: gold,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 400),
          builder: (_, v, child) => Opacity(
            opacity: v,
            child: Transform.translate(
                offset: Offset(0, 6 * (1 - v)), child: child),
          ),
          child: Text('Step $step of 3 : $label'),
        ),
      ],
    );
  }
}

Widget _optionTile({
  required String title,
  String? subtitle,
  String? trailing,
  required bool selected,
  required VoidCallback onTap,
}) {
  return GestureDetector(
    onTap: onTap,
    child: Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: selected ? gold : borderC,
          width: selected ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16)),
                if (subtitle != null)
                  Text(subtitle, style: const TextStyle(fontSize: 12)),
              ],
            ),
          ),
          if (trailing != null)
            Text(trailing,
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
        ],
      ),
    ),
  );
}

class CheckoutShippingScreen extends StatefulWidget {
  const CheckoutShippingScreen({super.key});

  @override
  State<CheckoutShippingScreen> createState() => _CheckoutShippingScreenState();
}

class _CheckoutShippingScreenState extends State<CheckoutShippingScreen> {
  late final nameC = TextEditingController(text: Prefs.get(pk('fullName')));
  late final phoneC = TextEditingController(text: Prefs.get(pk('phone')));
  late final addressC = TextEditingController(text: Prefs.get(pk('address')));
  late final notesC = TextEditingController(text: CheckoutData.notes);
  String gov = savedGovernorate;

  @override
  void dispose() {
    nameC.dispose();
    phoneC.dispose();
    addressC.dispose();
    notesC.dispose();
    super.dispose();
  }

  Future<void> next() async {
    if (nameC.text.trim().isEmpty ||
        phoneC.text.trim().isEmpty ||
        addressC.text.trim().isEmpty) {
      showMsg(context, 'Please enter your name, phone and address.');
      return;
    }
    final digits = phoneC.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (!RegExp(r'^01[0125][0-9]{8}$').hasMatch(digits)) {
      showMsg(context,
          'Enter a valid Egyptian mobile number, 11 digits, for example 01012345678.');
      return;
    }
    if (!governorateFees.containsKey(gov)) {
      showMsg(context, 'Please choose your governorate.');
      return;
    }
    if (addressC.text.trim().length < 8) {
      showMsg(context,
          'Please write a full address: street, building, area and city.');
      return;
    }
    await Prefs.set(pk('fullName'), nameC.text.trim());
    await Prefs.set(pk('phone'), phoneC.text.trim());
    await Prefs.set(pk('address'), addressC.text.trim());
    await Prefs.set(pk('governorate'), gov);
    await rememberAddress(gov, addressC.text.trim());
    CheckoutData.notes = notesC.text.trim();
    if (!CheckoutData.expressAvailable) CheckoutData.express = false;
    if (!mounted) return;
    Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const CheckoutPaymentScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return PageShell(
      title: 'Checkout',
      centerTitle: true,
      bell: false,
      showNav: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        children: [
          const _StepBar(1, 'Shipping'),
          const SizedBox(height: 14),
          const Text('Shipping Address:',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          LightField(hint: 'Full name', controller: nameC, icon: Icons.person_outline),
          const SizedBox(height: 10),
          LightField(
              hint: 'Phone number',
              controller: phoneC,
              keyboard: TextInputType.phone,
              icon: Icons.phone),
          const SizedBox(height: 10),
          if (savedAddresses.isNotEmpty) ...[
            const Text('Saved addresses',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (var i = 0; i < savedAddresses.length; i++)
                  InputChip(
                    label: Text(
                        '${savedAddresses[i]['gov']} - ${savedAddresses[i]['address']!.length > 22 ? savedAddresses[i]['address']!.substring(0, 22) : savedAddresses[i]['address']}'),
                    onPressed: () async {
                      final a = savedAddresses[i];
                      await Prefs.set(pk('governorate'), a['gov']!);
                      setState(() {
                        gov = a['gov']!;
                        addressC.text = a['address']!;
                        if (!CheckoutData.expressAvailable) {
                          CheckoutData.express = false;
                        }
                      });
                    },
                    onDeleted: () async {
                      await forgetAddress(i);
                      setState(() {});
                    },
                  ),
              ],
            ),
            const SizedBox(height: 10),
          ],
          DropdownButtonFormField<String>(
            value: governorateFees.containsKey(gov) ? gov : null,
            isExpanded: true,
            decoration: InputDecoration(
              hintText: tr('Governorate'),
              prefixIcon: const Icon(Icons.map_outlined),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Color(0xFFDDDDDD)),
              ),
            ),
            items: [
              for (final g in governorateFees.keys)
                DropdownMenuItem(value: g, child: Text(g)),
            ],
            onChanged: (v) async {
              if (v == null) return;
              await Prefs.set(pk('governorate'), v);
              setState(() {
                gov = v;
                if (!CheckoutData.expressAvailable) CheckoutData.express = false;
              });
            },
          ),
          const SizedBox(height: 10),
          LightField(
              hint: 'Address (street, building, area)',
              controller: addressC,
              maxLines: 2,
              icon: Icons.location_on_outlined),
          const SizedBox(height: 10),
          LightField(
              hint: 'Delivery notes (optional)',
              controller: notesC,
              maxLines: 2,
              icon: Icons.edit_note),
          const SizedBox(height: 18),
          const Text('Delivery Methods :',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          _optionTile(
            title: 'Standard Delivery :',
            subtitle: '2-3 Business Days',
            trailing: app.standardShipping == 0
                ? 'FREE'
                : '${app.standardShipping} EGP',
            selected: !CheckoutData.express,
            onTap: () => setState(() => CheckoutData.express = false),
          ),
          Opacity(
            opacity: CheckoutData.expressAvailable ? 1 : 0.45,
            child: _optionTile(
              title: 'Express Delivery :',
              subtitle: CheckoutData.expressAvailable
                  ? 'Next day'
                  : 'Next day (Cairo, Giza and Alexandria only)',
              trailing: '$expressShippingFee EGP',
              selected: CheckoutData.express && CheckoutData.expressAvailable,
              onTap: () {
                if (!CheckoutData.expressAvailable) {
                  showMsg(context,
                      'Express delivery is available in Cairo, Giza and Alexandria only.');
                  return;
                }
                setState(() => CheckoutData.express = true);
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: borderC),
            ),
            child: Column(
              children: [
                SummaryRow('Subtotal:', '${app.subtotal} EGP'),
                SummaryRow(
                    'Shipping:',
                    CheckoutData.shipping == 0
                        ? 'FREE'
                        : '${CheckoutData.shipping} EGP'),
                Divider(color: dividerC),
                SummaryRow('Total:', '${CheckoutData.total} EGP', bold: true),
                const SizedBox(height: 8),
                GoldButton(
                    label: 'Proceed to payment',
                    height: 52,
                    fontSize: 19,
                    onPressed: next),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class CheckoutPaymentScreen extends StatefulWidget {
  const CheckoutPaymentScreen({super.key});

  @override
  State<CheckoutPaymentScreen> createState() => _CheckoutPaymentScreenState();
}

class _CheckoutPaymentScreenState extends State<CheckoutPaymentScreen> {
  final promoC = TextEditingController();

  @override
  void dispose() {
    promoC.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PageShell(
      title: 'Payment',
      centerTitle: true,
      bell: false,
      showNav: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        children: [
          const _StepBar(2, 'Payment'),
          const SizedBox(height: 14),
          const Text('Select Payment Method :',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          _optionTile(
            title: 'Cash On Delivery (COD)',
            selected: CheckoutData.payment == 'Cash On Delivery (COD)',
            onTap: () => setState(
                () => CheckoutData.payment = 'Cash On Delivery (COD)'),
          ),
          _optionTile(
            title: 'Credit / Debit Card',
            subtitle: 'Online card payment is coming soon',
            selected: false,
            onTap: () => showMsg(context, 'Card payment is coming soon.'),
          ),
          _optionTile(
            title: 'Instapay / Digital Wallet',
            subtitle: 'Coming soon',
            selected: false,
            onTap: () => showMsg(context, 'Instapay and wallets are coming soon.'),
          ),
          const SizedBox(height: 10),
          const Text('Promo Code :',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                  child: LightField(
                      hint: app.promo == null ? 'Enter promo code' : 'Applied: ${app.promo}',
                      controller: promoC)),
              const SizedBox(width: 10),
              SizedBox(
                height: 48,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                      backgroundColor: gold,
                      foregroundColor: ink,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14))),
                  onPressed: () async {
                    final err = await app.applyPromo(promoC.text);
                    if (!mounted) return;
                    setState(() {});
                    showMsg(context, err ?? 'Promo code applied');
                  },
                  child: const Text('Apply'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: borderC),
            ),
            child: Column(
              children: [
                SummaryRow('Total:', '${CheckoutData.total} EGP', bold: true),
                const SizedBox(height: 8),
                GoldButton(
                  label: 'Review Order',
                  height: 52,
                  fontSize: 19,
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => const CheckoutReviewScreen())),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class CheckoutReviewScreen extends StatelessWidget {
  const CheckoutReviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ids = app.cart.keys.toList();
    final name = Prefs.get(pk('fullName'));
    final address = Prefs.get(pk('address'));

    return PageShell(
      title: 'Order Review',
      centerTitle: true,
      bell: false,
      showNav: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        children: [
          const _StepBar(3, 'Review'),
          const SizedBox(height: 14),
          Text('Items : (${app.cartCount})',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: borderC),
            ),
            child: Column(
              children: [
                for (final id in ids)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        SizedBox(
                            width: 40,
                            height: 50,
                            child: ProductImage(productById(id).image, fit: BoxFit.contain)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                              '${productById(id).name}  x${app.cart[id]}',
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                        ),
                        Text('${productById(id).price * (app.cart[id] ?? 0)} EGP',
                            style: const TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _infoBox('Shipping To :', '$name\n$address'),
          const SizedBox(height: 12),
          _infoBox('Payment Method :', CheckoutData.payment),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: borderC),
            ),
            child: Column(
              children: [
                SummaryRow('Subtotal:', '${app.subtotal} EGP'),
                SummaryRow(
                    'Shipping:',
                    CheckoutData.shipping == 0
                        ? 'FREE'
                        : '${CheckoutData.shipping} EGP'),
                SummaryRow('Promo Discount', '${app.discount} EGP'),
                Divider(color: dividerC),
                SummaryRow('Estimated Total:', '${CheckoutData.total} EGP',
                    bold: true),
                const SizedBox(height: 8),
                GoldButton(
                  label: 'Place Order',
                  height: 52,
                  fontSize: 19,
                  onPressed: ids.isEmpty
                      ? null
                      : () async {
                          final total = CheckoutData.total;
                          final method = CheckoutData.payment;
                          final number =
                              'DA-${100000 + Random().nextInt(899999)}';
                          final nav = Navigator.of(context);
                          showDialog(
                            context: context,
                            barrierDismissible: false,
                            builder: (_) => const Center(
                                child: CircularProgressIndicator()),
                          );
                          final error = await saveOrder(
                            number: number,
                            payment: method,
                            express: CheckoutData.express,
                            shipping: CheckoutData.shipping,
                            total: total,
                          );
                          nav.pop();
                          if (error != null) {
                            if (context.mounted) showMsg(context, error);
                            return;
                          }
                          app.clearCart();
                          nav.pushAndRemoveUntil(
                            MaterialPageRoute(
                              builder: (_) => OrderConfirmedScreen(
                                  number: number, total: total, method: method),
                            ),
                            (r) => r.isFirst,
                          );
                        },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoBox(String title, String body) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderC),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(body),
        ],
      ),
    );
  }
}

class OrderConfirmedScreen extends StatelessWidget {
  final String number, method;
  final int total;

  const OrderConfirmedScreen({
    super.key,
    required this.number,
    required this.total,
    required this.method,
  });

  @override
  Widget build(BuildContext context) {
    final from = DateTime.now().add(Duration(days: CheckoutData.express ? 1 : 3));
    final to = DateTime.now().add(Duration(days: CheckoutData.express ? 1 : 5));
    return Scaffold(
      body: ConfettiOverlay(child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            children: [
              const Text('Order Confirmed',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              const Spacer(),
              PulseRings(
                child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: gold,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                        color: gold.withOpacity(0.45),
                        blurRadius: 40,
                        spreadRadius: 12),
                  ],
                ),
                child: const Icon(Icons.check, color: ink, size: 70),
              ),
              ),
              const SizedBox(height: 30),
              const Text('Order Placed Successfully',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Text(
                'Thanks For Your Shopping With Double A!\nYour Order #$number Has Been Placed',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: borderC),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.local_shipping_outlined, size: 34),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Estimated Delivery :'),
                          Text(
                            '${shortDate(from).toUpperCase()} - ${shortDate(to).toUpperCase()}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: borderC),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Text('Total :',
                            style: TextStyle(
                                fontSize: 22, fontWeight: FontWeight.bold)),
                        const Spacer(),
                        Text('$total EGP',
                            style: const TextStyle(
                                fontSize: 22, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Text('Payment :'),
                        const Spacer(),
                        Text(method),
                      ],
                    ),
                  ],
                ),
              ),
              const Spacer(),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  shape: const StadiumBorder(),
                  side: BorderSide(color: textC, width: 1.4),
                ),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const MyOrdersScreen())),
                child: Text('Track my order',
                    style: TextStyle(
                        color: textC,
                        fontSize: 17,
                        fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 10),
              GoldButton(
                label: 'Continue Shopping',
                onPressed: () =>
                    Navigator.of(context).popUntil((r) => r.isFirst),
              ),
            ],
          ),
        ),
      )),
    );
  }
}
