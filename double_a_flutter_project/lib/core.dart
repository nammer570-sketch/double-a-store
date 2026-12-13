import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'info_screens.dart';
import 'shop_screens.dart';

// ---------------------------------------------------------------------------
// Colors and constants
// ---------------------------------------------------------------------------

const gold = Color(0xFFF7BC00);
const ink = Color(0xFF0A0A0A);
const darkBg = Color(0xFF0B0B0B);

const freeShippingFrom = 2500;
const standardShippingFee = 80;
const expressShippingFee = 110;
const promoCode = 'GYM25';

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

void showMsg(BuildContext context, String text) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(SnackBar(content: Text(text)));
}

String authMessage(Object e) {
  if (e is FirebaseAuthException) {
    switch (e.code) {
      case 'invalid-email':
        return 'Invalid email address.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Wrong email or password.';
      case 'email-already-in-use':
        return 'This email is already registered.';
      case 'weak-password':
        return 'Password must be at least 6 characters.';
      case 'network-request-failed':
        return 'No internet connection.';
      case 'too-many-requests':
        return 'Too many attempts. Try again later.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'requires-recent-login':
        return 'Please log out and log in again, then retry.';
    }
    return e.message ?? 'Something went wrong.';
  }
  return 'Something went wrong.';
}

String shortDate(DateTime d) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${months[d.month - 1]} ${d.day}';
}

/// Small key/value storage kept on the phone (profile details, address).
class Prefs {
  static SharedPreferences? _prefs;

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  static String get(String key) => _prefs?.getString(key) ?? '';

  static Future<void> set(String key, String value) async {
    await _prefs?.setString(key, value);
  }
}

/// Storage key that belongs to the signed-in user.
String pk(String key) {
  final uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest';
  return '$uid:$key';
}

Future<void> logout(BuildContext context) async {
  Navigator.of(context).popUntil((r) => r.isFirst);
  app.reset();
  await FirebaseAuth.instance.signOut();
}

// ---------------------------------------------------------------------------
// Products and app state
// ---------------------------------------------------------------------------

class Product {
  final String id, name, subtitle, category, image, description;
  final int price;
  final int? oldPrice;
  final bool freeSample;

  const Product({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.category,
    required this.image,
    required this.description,
    required this.price,
    this.oldPrice,
    this.freeSample = false,
  });
}

const products = <Product>[
  Product(
    id: 'whey',
    name: 'Optimum Whey Protein',
    subtitle: '2.27 kg / 73 servings',
    category: 'Whey protein',
    image: 'assets/images/whey.png',
    description:
        'Optimum Nutrition (ON) Gold Standard 100% Whey Protein Powder, Double Rich Chocolate, 2.27 kg (5 lbs).',
    price: 5600,
  ),
  Product(
    id: 'creatine',
    name: 'Optimum Creatine',
    subtitle: '1.2 kg / 240 servings',
    category: 'Creatine',
    image: 'assets/images/creatine.png',
    description: 'Optimum Nutrition Micronized Creatine Powder, unflavored.',
    price: 1540,
    oldPrice: 2200,
    freeSample: true,
  ),
  Product(
    id: 'shirt',
    name: 'Compression T-Shirt',
    subtitle: 'Black compression fit',
    category: 'Gym Wear',
    image: 'assets/images/shirt.png',
    description: 'Black short-sleeve compression T-shirt for training.',
    price: 700,
  ),
];

Product productById(String id) => products.firstWhere((p) => p.id == id);

List<Product> productsIn(List<String> categories) =>
    products.where((p) => categories.contains(p.category)).toList();

class AppState extends ChangeNotifier {
  final Map<String, int> cart = {};
  final Set<String> favorites = {};
  String? promo;

  int get cartCount => cart.values.fold(0, (a, b) => a + b);

  int get subtotal => cart.entries
      .fold(0, (sum, e) => sum + productById(e.key).price * e.value);

  int get discount => promo == promoCode ? (subtotal * 25 / 100).round() : 0;

  int get standardShipping =>
      (subtotal == 0 || subtotal >= freeShippingFrom) ? 0 : standardShippingFee;

  int get total => subtotal - discount + standardShipping;

  bool isFav(String id) => favorites.contains(id);

  void toggleFav(String id) {
    if (!favorites.remove(id)) favorites.add(id);
    notifyListeners();
  }

  void add(String id, [int n = 1]) {
    cart[id] = (cart[id] ?? 0) + n;
    notifyListeners();
  }

  void removeOne(String id) {
    final n = (cart[id] ?? 0) - 1;
    if (n <= 0) {
      cart.remove(id);
    } else {
      cart[id] = n;
    }
    notifyListeners();
  }

  void removeAll(String id) {
    cart.remove(id);
    notifyListeners();
  }

  bool applyPromo(String code) {
    if (code.trim().toUpperCase() == promoCode) {
      promo = promoCode;
      notifyListeners();
      return true;
    }
    return false;
  }

  void clearCart() {
    cart.clear();
    promo = null;
    notifyListeners();
  }

  void reset() {
    cart.clear();
    favorites.clear();
    promo = null;
    notifyListeners();
  }
}

final app = AppState();

// ---------------------------------------------------------------------------
// Shared widgets
// ---------------------------------------------------------------------------

class SoftIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final Color? color;

  const SoftIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.size = 40,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 3,
      shadowColor: Colors.black38,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon, size: size * 0.55, color: color ?? ink),
        ),
      ),
    );
  }
}

class GoldButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final double height;
  final double fontSize;

  const GoldButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.height = 56,
    this.fontSize = 20,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: height,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: gold,
          foregroundColor: Colors.white,
          disabledBackgroundColor: const Color(0x66F7BC00),
          disabledForegroundColor: Colors.white70,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(height / 2),
          ),
        ),
        onPressed: busy ? null : onPressed,
        child: busy
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              )
            : Text(
                label,
                style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.bold),
              ),
      ),
    );
  }
}

class Stars extends StatelessWidget {
  final double size;
  const Stars({super.key, this.size = 20});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(
        5,
        (_) => Icon(Icons.star, color: gold, size: size),
      ),
    );
  }
}

class QtyControl extends StatelessWidget {
  final int qty;
  final VoidCallback onMinus, onPlus;

  const QtyControl({
    super.key,
    required this.qty,
    required this.onMinus,
    required this.onPlus,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: onMinus,
            child: const SizedBox(
              width: 36,
              height: 34,
              child: Icon(Icons.remove, size: 18),
            ),
          ),
          SizedBox(
            width: 28,
            child: Text(
              '$qty',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          InkWell(
            onTap: onPlus,
            child: const SizedBox(
              width: 36,
              height: 34,
              child: Icon(Icons.add, size: 18),
            ),
          ),
        ],
      ),
    );
  }
}

class SummaryRow extends StatelessWidget {
  final String label, value;
  final bool bold;

  const SummaryRow(this.label, this.value, {super.key, this.bold = false});

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontWeight: bold ? FontWeight.bold : FontWeight.w500,
      fontSize: bold ? 17 : 14,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(label, style: style),
          const Spacer(),
          Text(value, style: style),
        ],
      ),
    );
  }
}

class LightField extends StatelessWidget {
  final String hint;
  final IconData? icon;
  final TextEditingController? controller;
  final TextInputType? keyboard;
  final bool readOnly;
  final bool obscure;
  final int maxLines;
  final VoidCallback? onTap;
  final ValueChanged<String>? onChanged;

  const LightField({
    super.key,
    required this.hint,
    this.icon,
    this.controller,
    this.keyboard,
    this.readOnly = false,
    this.obscure = false,
    this.maxLines = 1,
    this.onTap,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Color(0xFFDDDDDD)),
    );
    return TextField(
      controller: controller,
      keyboardType: keyboard,
      readOnly: readOnly,
      obscureText: obscure,
      maxLines: obscure ? 1 : maxLines,
      onTap: onTap,
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: hint,
        suffixIcon: icon == null ? null : Icon(icon, color: ink),
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: border,
        enabledBorder: border,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: gold, width: 1.5),
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final String text;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyState(
    this.text, {
    super.key,
    this.icon = Icons.inventory_2_outlined,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 90,
              height: 90,
              decoration: const BoxDecoration(
                color: Color(0xFFF6F6F6),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 42, color: Colors.black38),
            ),
            const SizedBox(height: 18),
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Colors.black54, fontSize: 16, height: 1.4),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 22),
              SizedBox(
                width: 220,
                child: GoldButton(
                  label: actionLabel!,
                  height: 48,
                  fontSize: 17,
                  onPressed: onAction,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Standard light page: back button, bell, title and the bottom bar.
class PageShell extends StatelessWidget {
  final String title;
  final Widget child;
  final bool showNav;
  final bool bell;
  final bool centerTitle;
  final int navIndex;

  const PageShell({
    super.key,
    required this.title,
    required this.child,
    this.showNav = true,
    this.bell = true,
    this.centerTitle = false,
    this.navIndex = -1,
  });

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    final bellButton = bell
        ? SoftIconButton(
            icon: Icons.notifications,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const NotificationsScreen()),
            ),
          )
        : const SizedBox(width: 40, height: 40);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                children: [
                  canPop
                      ? SoftIconButton(
                          icon: Icons.arrow_back,
                          onTap: () => Navigator.of(context).pop(),
                        )
                      : const SizedBox(width: 40, height: 40),
                  Expanded(
                    child: centerTitle
                        ? Center(
                            child: Text(
                              title,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          )
                        : const SizedBox(),
                  ),
                  bellButton,
                ],
              ),
            ),
            if (!centerTitle && title.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            Expanded(child: child),
          ],
        ),
      ),
      bottomNavigationBar: showNav ? BottomBar(index: navIndex) : null,
    );
  }
}

class BottomBar extends StatelessWidget {
  final int index;
  const BottomBar({super.key, this.index = -1});

  void _go(BuildContext context, int i) {
    final nav = Navigator.of(context);
    if (i == 0) {
      nav.popUntil((r) => r.isFirst);
      return;
    }
    final Widget page = i == 1
        ? const CartScreen()
        : i == 2
            ? const ProfileScreen()
            : const FavouritesScreen();
    nav.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => page),
      (r) => r.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, -2)),
            ],
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(26, 10, 26, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SoftIconButton(
                    icon: Icons.home_outlined,
                    color: index == 0 ? gold : ink,
                    onTap: () => _go(context, 0),
                  ),
                  Badge(
                    isLabelVisible: app.cartCount > 0,
                    label: Text('${app.cartCount}'),
                    child: SoftIconButton(
                      icon: Icons.shopping_cart_outlined,
                      color: index == 1 ? gold : ink,
                      onTap: () => _go(context, 1),
                    ),
                  ),
                  SoftIconButton(
                    icon: Icons.account_circle_outlined,
                    color: index == 2 ? gold : ink,
                    onTap: () => _go(context, 2),
                  ),
                  SoftIconButton(
                    icon: Icons.favorite_border,
                    color: index == 3 ? gold : ink,
                    onTap: () => _go(context, 3),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DrawerItem {
  final IconData icon;
  final String label;
  final Widget Function() page;
  const _DrawerItem(this.icon, this.label, this.page);
}

class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final items = <_DrawerItem>[
      _DrawerItem(Icons.category_outlined, 'Categories', () => const CategoriesScreen()),
      _DrawerItem(Icons.local_offer_outlined, 'Exclusive Offers', () => const OffersScreen()),
      _DrawerItem(Icons.card_giftcard, 'Free Sample', () => const FreeSampleScreen()),
      _DrawerItem(Icons.favorite_border, 'Favourites', () => const FavouritesScreen()),
      _DrawerItem(Icons.shopping_cart_outlined, 'My Cart', () => const CartScreen()),
      _DrawerItem(Icons.person_outline, 'Profile', () => const ProfileScreen()),
      _DrawerItem(Icons.payment, 'Payment Methods', () => const PaymentMethodsScreen()),
      _DrawerItem(Icons.replay, 'Return Policy', () => const ReturnPolicyScreen()),
      _DrawerItem(Icons.swap_horiz, 'Exchange Policy', () => const ExchangePolicyScreen()),
      _DrawerItem(Icons.local_shipping_outlined, 'Shipping Policy', () => const ShippingPolicyScreen()),
      _DrawerItem(Icons.support_agent, 'Contact Us', () => const ContactScreen()),
      _DrawerItem(Icons.notifications_none, 'Notifications', () => const NotificationsScreen()),
    ];

    return Drawer(
      backgroundColor: darkBg,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'DOUBLE A',
                      style: TextStyle(
                        color: gold,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      user?.displayName?.isNotEmpty == true
                          ? user!.displayName!
                          : (user?.email ?? ''),
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ),
            const Divider(color: Colors.white24, height: 1),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  ListTile(
                    leading: const Icon(Icons.home_outlined, color: gold),
                    title: const Text('Home', style: TextStyle(color: Colors.white)),
                    onTap: () {
                      final nav = Navigator.of(context);
                      nav.pop();
                      nav.popUntil((r) => r.isFirst);
                    },
                  ),
                  for (final item in items)
                    ListTile(
                      leading: Icon(item.icon, color: gold),
                      title: Text(item.label, style: const TextStyle(color: Colors.white)),
                      onTap: () {
                        final nav = Navigator.of(context);
                        nav.pop();
                        nav.push(MaterialPageRoute(builder: (_) => item.page()));
                      },
                    ),
                ],
              ),
            ),
            const Divider(color: Colors.white24, height: 1),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.white),
              title: const Text('Log out', style: TextStyle(color: Colors.white)),
              onTap: () => logout(context),
            ),
          ],
        ),
      ),
    );
  }
}

class PriceText extends StatelessWidget {
  final Product product;
  final double size;
  final Color? color;

  const PriceText(this.product, {super.key, this.size = 15, this.color});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          '${product.price} EGP',
          style: TextStyle(
            fontSize: size,
            fontWeight: FontWeight.w600,
            color: color ?? ink,
          ),
        ),
        if (product.oldPrice != null)
          Text(
            '${product.oldPrice} EGP',
            style: TextStyle(
              fontSize: size - 3,
              color: Colors.red,
              decoration: TextDecoration.lineThrough,
            ),
          ),
      ],
    );
  }
}

class HeartButton extends StatelessWidget {
  final String productId;
  const HeartButton(this.productId, {super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final fav = app.isFav(productId);
        return GestureDetector(
          onTap: () => app.toggleFav(productId),
          child: Container(
            width: 34,
            height: 34,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(color: Colors.black26, blurRadius: 5, offset: Offset(0, 2)),
              ],
            ),
            child: Icon(
              fav ? Icons.favorite : Icons.favorite_border,
              size: 20,
              color: fav ? Colors.red : ink,
            ),
          ),
        );
      },
    );
  }
}

class ProductCard extends StatelessWidget {
  final Product product;
  const ProductCard({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    final old = product.oldPrice;
    final discount =
        old == null ? 0 : ((1 - product.price / old) * 100).round();

    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => ProductDetailsScreen(product: product)),
      ),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFFE6E6E6)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x14000000),
              blurRadius: 14,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFFF8F8F8), Color(0xFFECECEC)],
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Hero(
                        tag: 'product-${product.id}',
                        child: Image.asset(product.image, fit: BoxFit.contain),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 6,
                    left: 6,
                    child: HeartButton(product.id),
                  ),
                  if (discount > 0)
                    Positioned(
                      top: 10,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: gold,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '-$discount%',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: ink,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              product.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 2),
            PriceText(product, size: 17),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 38,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: ink,
                  foregroundColor: Colors.white,
                  shape: const StadiumBorder(),
                ),
                onPressed: () {
                  HapticFeedback.lightImpact();
                  app.add(product.id);
                  showMsg(context, 'Added to cart');
                },
                child: const Text(
                  'Add to cart',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
