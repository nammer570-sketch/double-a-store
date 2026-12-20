import 'package:flutter/material.dart' hide Text;

import 'core.dart';
import 'shop_screens.dart';

/// Ordered list of the distinct product categories.
List<String> get allCategories {
  final seen = <String>[];
  for (final p in products) {
    if (!seen.contains(p.category)) seen.add(p.category);
  }
  return seen;
}

int get _maxPrice {
  var m = 0;
  for (final p in products) {
    if (p.price > m) m = p.price;
  }
  return ((m + 499) ~/ 500) * 500;
}

/// Full-screen search with filters (category, price, on sale) and sorting.
class SearchScreen extends StatefulWidget {
  final String? initialCategory;
  const SearchScreen({super.key, this.initialCategory});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final controller = TextEditingController();
  String query = '';
  String? category;
  late RangeValues range = RangeValues(0, _maxPrice.toDouble());
  bool onSale = false;
  bool inStock = false;
  SortOption sort = SortOption.featured;
  List<String> recent = [];

  @override
  void initState() {
    super.initState();
    category = widget.initialCategory;
    final saved = Prefs.get(pk('recentSearches'));
    recent = saved.isEmpty ? [] : saved.split('\n');
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  bool get priceFiltered =>
      range.start > 0 || range.end < _maxPrice.toDouble();

  int get activeFilters =>
      (category != null ? 1 : 0) + (priceFiltered ? 1 : 0) + (onSale ? 1 : 0) +
      (inStock ? 1 : 0);

  bool get searching => query.trim().isNotEmpty || activeFilters > 0;

  List<Product> get results {
    final q = query.trim().toLowerCase();
    final list = products.where((p) {
      if (q.isNotEmpty &&
          !(p.name.toLowerCase().contains(q) ||
              p.category.toLowerCase().contains(q) ||
              p.subtitle.toLowerCase().contains(q))) {
        return false;
      }
      if (category != null && p.category != category) return false;
      if (p.price < range.start || p.price > range.end) return false;
      if (onSale && p.oldPrice == null) return false;
      if (inStock && !p.available) return false;
      return true;
    }).toList();
    return sortProducts(list, sort);
  }

  Future<void> _remember(String text) async {
    final t = text.trim();
    if (t.isEmpty) return;
    recent.remove(t);
    recent.insert(0, t);
    if (recent.length > 6) recent = recent.sublist(0, 6);
    await Prefs.set(pk('recentSearches'), recent.join('\n'));
    if (mounted) setState(() {});
  }

  Future<void> _clearRecent() async {
    recent = [];
    await Prefs.set(pk('recentSearches'), '');
    if (mounted) setState(() {});
  }

  void _reset() => setState(() {
        category = null;
        range = RangeValues(0, _maxPrice.toDouble());
        onSale = false;
        inStock = false;
      });

  Future<void> _openFilters() async {
    String? cat = category;
    var r = range;
    var sale = onSale;
    var stock = inStock;
    final applied = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Filters',
                      style:
                          TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 14),
                  const Text('Category',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      ChoiceChip(
                        label: const Text('All'),
                        selected: cat == null,
                        selectedColor: gold,
                        onSelected: (_) => setSheet(() => cat = null),
                      ),
                      for (final c in allCategories)
                        ChoiceChip(
                          label: Text(c),
                          selected: cat == c,
                          selectedColor: gold,
                          onSelected: (_) => setSheet(() => cat = c),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Text('Price',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      const Spacer(),
                      Text('${r.start.round()} - ${r.end.round()} EGP',
                          style: TextStyle(color: mutedC)),
                    ],
                  ),
                  RangeSlider(
                    values: r,
                    min: 0,
                    max: _maxPrice.toDouble(),
                    divisions: _maxPrice ~/ 50,
                    activeColor: gold,
                    onChanged: (v) => setSheet(() => r = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeColor: gold,
                    title: const Text('On sale only'),
                    value: sale,
                    onChanged: (v) => setSheet(() => sale = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeColor: gold,
                    title: const Text('In stock only'),
                    value: stock,
                    onChanged: (v) => setSheet(() => stock = v),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(50),
                            shape: const StadiumBorder(),
                          ),
                          onPressed: () => setSheet(() {
                            cat = null;
                            r = RangeValues(0, _maxPrice.toDouble());
                            sale = false;
                            stock = false;
                          }),
                          child: const Text('Reset'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: GoldButton(
                          label: 'Show results',
                          height: 50,
                          onPressed: () => Navigator.of(ctx).pop(true),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (applied == true) {
      setState(() {
        category = cat;
        range = r;
        onSale = sale;
        inStock = stock;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = searching ? results : <Product>[];
    return Scaffold(
      body: Column(
        children: [
          Container(
            color: headerC,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(6, 6, 14, 12),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                    ),
                    Expanded(
                      child: TextField(
                        controller: controller,
                        autofocus: widget.initialCategory == null,
                        textInputAction: TextInputAction.search,
                        onChanged: (v) => setState(() => query = v),
                        onSubmitted: _remember,
                        style: const TextStyle(color: Colors.white),
                        cursorColor: gold,
                        decoration: InputDecoration(
                          hintText: tr('Search products, brands, categories'),
                          hintStyle: const TextStyle(color: Colors.white60),
                          prefixIcon:
                              const Icon(Icons.search, color: Colors.white70),
                          suffixIcon: query.isEmpty
                              ? null
                              : IconButton(
                                  onPressed: () {
                                    controller.clear();
                                    setState(() => query = '');
                                  },
                                  icon: const Icon(Icons.close,
                                      color: Colors.white70),
                                ),
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 8),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(30),
                            borderSide: const BorderSide(color: Colors.white54),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(30),
                            borderSide:
                                const BorderSide(color: gold, width: 1.6),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        IconButton(
                          onPressed: _openFilters,
                          icon: const Icon(Icons.tune, color: Colors.white),
                        ),
                        if (activeFilters > 0)
                          Positioned(
                            right: 4,
                            top: 4,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(
                                  color: gold, shape: BoxShape.circle),
                              child: Text('$activeFilters',
                                  style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold)),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: !searching
                ? _suggestions()
                : list.isEmpty
                    ? EmptyState(
                        'No products match your search.',
                        icon: Icons.search_off,
                        actionLabel: activeFilters > 0 ? 'Clear filters' : null,
                        onAction: activeFilters > 0 ? _reset : null,
                      )
                    : Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 8, 12, 0),
                            child: Row(
                              children: [
                                Text('${list.length} products',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600)),
                                const Spacer(),
                                if (activeFilters > 0)
                                  TextButton(
                                      onPressed: _reset,
                                      child: const Text('Clear filters')),
                              ],
                            ),
                          ),
                          SortButton(
                            value: sort,
                            onChanged: (o) => setState(() => sort = o),
                          ),
                          Expanded(
                            child: GridView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: list.length,
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                childAspectRatio: 0.58,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                              ),
                              itemBuilder: (_, i) => ProductCard(
                                  product: list[i], heroScope: 'search'),
                            ),
                          ),
                        ],
                      ),
          ),
        ],
      ),
    );
  }

  Widget _suggestions() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        if (recent.isNotEmpty) ...[
          Row(
            children: [
              const Text('Recent searches',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const Spacer(),
              TextButton(onPressed: _clearRecent, child: const Text('Clear')),
            ],
          ),
          for (final r in recent)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.history),
              title: Text(r),
              onTap: () {
                controller.text = r;
                setState(() => query = r);
              },
            ),
          const SizedBox(height: 12),
        ],
        const Text('Browse by category',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final c in allCategories)
              ActionChip(
                label: Text(c),
                backgroundColor: fillC,
                onPressed: () => setState(() => category = c),
              ),
          ],
        ),
        const SizedBox(height: 22),
        const Text('Best sellers',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        for (final p in bestSellers.take(5))
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: SizedBox(
                width: 44,
                height: 52,
                child: ProductImage(p.image, fit: BoxFit.contain)),
            title: Text(p.name,
                maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text('${p.price} EGP'),
            onTap: () {
              _remember(p.name);
              Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => ProductDetailsScreen(product: p)));
            },
          ),
      ],
    );
  }
}
