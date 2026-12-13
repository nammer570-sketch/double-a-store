import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

const firebaseOptions = FirebaseOptions(
  apiKey: 'AIzaSyD6Pb8ISbZLOSxajsgBOM-dg5GVjE-wKLI',
  appId: '1:751205429812:android:9a677486be7d97ab0f9061',
  messagingSenderId: '751205429812',
  projectId: 'double-a-store-3a2b6',
  storageBucket: 'double-a-store-3a2b6.firebasestorage.app',
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: firebaseOptions);
  runApp(const DoubleAApp());
}

String authMessage(Object e) {
  if (e is FirebaseAuthException) {
    switch (e.code) {
      case 'invalid-email': return 'Invalid email address.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential': return 'Wrong email or password.';
      case 'email-already-in-use': return 'This email is already registered.';
      case 'weak-password': return 'Password must be at least 6 characters.';
      case 'network-request-failed': return 'No internet connection.';
      case 'too-many-requests': return 'Too many attempts. Try again later.';
    }
    return e.message ?? 'Something went wrong.';
  }
  return 'Something went wrong.';
}

void showMsg(BuildContext context, String text) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
}

const gold = Color(0xFFFFC400);
const ink = Color(0xFF080808);

class Product {
  final String name, subtitle, category;
  final int price;
  final IconData icon;
  const Product(this.name, this.subtitle, this.price, this.category, this.icon);
}

const products = <Product>[
  Product('Optimum Gold Standard Whey', '2.27 kg / 73 servings', 5600, 'Supplements', Icons.local_drink),
  Product('Optimum Creatine', '1.2 kg / 240 servings', 2200, 'Supplements', Icons.science),
  Product('Pre Workout', 'Fruit punch • 30 servings', 1850, 'Supplements', Icons.bolt),
  Product('Black Compression T-Shirt', 'Black & white compression', 700, 'Gym Wear', Icons.checkroom),
  Product('Training Gloves', 'Grip training gloves', 450, 'Accessories', Icons.back_hand),
  Product('Shaker Bottle', '700 ml gym shaker', 250, 'Accessories', Icons.water_drop),
];

class DoubleAApp extends StatefulWidget {
  const DoubleAApp({super.key});
  @override
  State<DoubleAApp> createState() => _DoubleAAppState();
}

class _DoubleAAppState extends State<DoubleAApp> {
  String page = FirebaseAuth.instance.currentUser?.emailVerified == true ? 'home' : 'login';
  final Map<int, int> cart = {};
  final Set<int> favorites = {};
  bool signedIn = false;

  int get cartCount => cart.values.fold(0, (a, b) => a + b);
  int get total => cart.entries.fold(0, (sum, e) => sum + products[e.key].price * e.value);

  void add(int index) => setState(() => cart[index] = (cart[index] ?? 0) + 1);
  void remove(int index) => setState(() {
    final n = (cart[index] ?? 0) - 1;
    if (n <= 0) { cart.remove(index); } else { cart[index] = n; }
  });
  void go(String next) => setState(() => page = next);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Double A',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.white,
        colorScheme: ColorScheme.fromSeed(seedColor: gold, primary: gold),
        fontFamily: 'Roboto',
        appBarTheme: const AppBarTheme(backgroundColor: Colors.white, foregroundColor: ink, elevation: 0),
      ),
      home: Builder(builder: (context) {
        if (page == 'login') return AuthScreen(onGo: go, onLogin: () => go('home'));
        if (page == 'signup') return AuthScreen(signup: true, onGo: go, onLogin: () => go('home'));
        if (page == 'forgot') return ForgotScreen(onBack: () => go('login'));
        if (page == 'verify') return VerifyScreen(onNext: () => go('reset'), onBack: () => go('forgot'));
        if (page == 'reset') return SimpleAuthScreen(title: 'Reset password', subtitle: 'Create a new password for your account', field: 'Password', secondField: 'Confirm password', button: 'Reset Password', icon: Icons.lock_reset, onNext: () => go('login'), onBack: () => go('verify'));
        if (page == 'home') return HomeScreen(onGo: go, favorites: favorites, onFav: (i) => setState(() => favorites.contains(i) ? favorites.remove(i) : favorites.add(i)), onAdd: add, cartCount: cartCount);
        if (page == 'details') return ProductDetails(product: products[0], onBack: () => go('home'), onAdd: () => add(0), onBuy: () { add(0); go('cart'); });
        if (page == 'cart') return CartScreen(cart: cart, total: total, onBack: () => go('home'), onAdd: add, onRemove: remove, onCheckout: () => go('checkout'));
        if (page == 'favorites') return ProductListScreen(title: 'Favourites', items: favorites.toList(), onBack: () => go('home'), onAdd: add, favorites: favorites, onFav: (i) => setState(() => favorites.remove(i)));
        if (page == 'wear') return ProductListScreen(title: 'Gym Wear', items: [3,4], onBack: () => go('home'), onAdd: add, favorites: favorites, onFav: (i) => setState(() => favorites.contains(i) ? favorites.remove(i) : favorites.add(i)));
        if (page == 'samples') return ProductListScreen(title: 'Order free sample', items: [0,1,2], onBack: () => go('home'), onAdd: add, favorites: favorites, onFav: (i) {});
        if (page == 'profile') return ProfileScreen(onBack: () => go('home'), onSave: () => go('home'));
        if (page == 'notifications') return NotificationsScreen(onBack: () => go('home'));
        if (page == 'checkout') return CheckoutScreen(total: total, onBack: () => go('cart'), onDone: () { setState(() { cart.clear(); page = 'home'; }); });
        return HomeScreen(onGo: go, favorites: favorites, onFav: (i) {}, onAdd: add, cartCount: cartCount);
      }),
    );
  }
}

class AuthScreen extends StatefulWidget {
  final bool signup;
  final void Function(String) onGo;
  final VoidCallback onLogin;
  const AuthScreen({super.key, this.signup = false, required this.onGo, required this.onLogin});
  @override State<AuthScreen> createState() => _AuthScreenState();
}
class _AuthScreenState extends State<AuthScreen> {
  bool obscure = true, busy = false;
  final nameC = TextEditingController(), emailC = TextEditingController(), passC = TextEditingController(), pass2C = TextEditingController();

  @override void dispose() { nameC.dispose(); emailC.dispose(); passC.dispose(); pass2C.dispose(); super.dispose(); }

  Future<void> submit() async {
    final email = emailC.text.trim(), pass = passC.text;
    if (email.isEmpty || pass.isEmpty) { showMsg(context, 'Please fill all fields.'); return; }
    final auth = FirebaseAuth.instance;
    setState(() => busy = true);
    try {
      if (widget.signup) {
        if (nameC.text.trim().isEmpty) { showMsg(context, 'Please enter a username.'); return; }
        if (pass != pass2C.text) { showMsg(context, 'Passwords do not match.'); return; }
        final cred = await auth.createUserWithEmailAndPassword(email: email, password: pass);
        await cred.user?.updateDisplayName(nameC.text.trim());
        await cred.user?.sendEmailVerification();
        await auth.signOut();
        if (!mounted) return;
        showMsg(context, 'Account created. Check your email and verify it, then log in.');
        widget.onGo('login');
      } else {
        final cred = await auth.signInWithEmailAndPassword(email: email, password: pass);
        if (cred.user?.emailVerified != true) {
          await cred.user?.sendEmailVerification();
          await auth.signOut();
          if (!mounted) return;
          showMsg(context, 'Please verify your email first. We sent you a new verification link.');
          return;
        }
        widget.onLogin();
      }
    } catch (e) {
      if (mounted) showMsg(context, authMessage(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override Widget build(BuildContext context) {
    final sign = widget.signup;
    return Scaffold(
      backgroundColor: ink,
      body: SafeArea(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(22, 22, 22, 24), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SizedBox(height: 22),
        Container(height: 220, decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), gradient: const LinearGradient(colors: [Color(0xFF28200B), Colors.black])), child: const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.fitness_center, color: gold, size: 72), Text('DOUBLE A', style: TextStyle(color: gold, fontWeight: FontWeight.w900, fontSize: 34, letterSpacing: 2)), Text('GYM GEAR & SUPPLIES', style: TextStyle(color: Colors.white, letterSpacing: 1.4))]))),
        const SizedBox(height: 24),
        Text(sign ? 'Create new account' : 'Welcome Back!', style: const TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text(sign ? 'Start your fitness journey' : 'Log in to continue your fitness journey', style: const TextStyle(color: Colors.white70)),
        const SizedBox(height: 30),
        if (sign) _AuthField(hint: 'Username', icon: Icons.account_circle_outlined, controller: nameC),
        if (sign) const SizedBox(height: 16),
        _AuthField(hint: 'Email', icon: Icons.email_outlined, controller: emailC, keyboard: TextInputType.emailAddress),
        const SizedBox(height: 16),
        _AuthField(hint: 'Password', icon: Icons.visibility_off, obscure: obscure, controller: passC, onToggle: () => setState(() => obscure = !obscure)),
        if (sign) const SizedBox(height: 16),
        if (sign) _AuthField(hint: 'Confirm password', icon: Icons.visibility_off, obscure: true, controller: pass2C),
        if (!sign) Align(alignment: Alignment.centerRight, child: TextButton(onPressed: () => widget.onGo('forgot'), child: const Text('Forgot password?', style: TextStyle(color: gold)))),
        const SizedBox(height: 16),
        SizedBox(height: 56, child: FilledButton(style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))), onPressed: busy ? null : submit, child: Text(sign ? 'Sign Up' : 'Log In', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)))),
        if (!sign) ...[
          const SizedBox(height: 18),
          Row(children: [Expanded(child: OutlinedButton.icon(onPressed: () => showMsg(context, 'Google sign-in coming soon.'), icon: const Icon(Icons.g_mobiledata), label: const Text('Sign in with Google'))), const Padding(padding: EdgeInsets.symmetric(horizontal: 10), child: Text('OR', style: TextStyle(color: Colors.white))), Expanded(child: OutlinedButton.icon(onPressed: () => showMsg(context, 'Apple sign-in coming soon.'), icon: const Icon(Icons.apple), label: const Text('Sign in with Apple')))]),
        ],
        const SizedBox(height: 24),
        TextButton(onPressed: () => widget.onGo(sign ? 'login' : 'signup'), child: Text(sign ? 'Already have an account? Log In' : "Don't have an account yet?  Create Account", style: const TextStyle(color: Colors.white))),
        const Center(child: Text('By continuing, you agree to our Terms and Privacy Policy', style: TextStyle(color: Colors.white54, fontSize: 10))),
      ]))),
    );
  }
}

class _AuthField extends StatelessWidget {
  final String hint; final IconData icon; final bool obscure; final VoidCallback? onToggle; final TextEditingController? controller; final TextInputType? keyboard;
  const _AuthField({required this.hint, required this.icon, this.obscure = false, this.onToggle, this.controller, this.keyboard});
  @override Widget build(BuildContext context) => TextField(controller: controller, keyboardType: keyboard, obscureText: obscure, style: const TextStyle(color: Colors.white), decoration: InputDecoration(hintText: hint, hintStyle: const TextStyle(color: Colors.white70), suffixIcon: IconButton(onPressed: onToggle, icon: Icon(icon, color: Colors.white)), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.white38)), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: gold))));
}

class ForgotScreen extends StatefulWidget {
  final VoidCallback onBack;
  const ForgotScreen({super.key, required this.onBack});
  @override State<ForgotScreen> createState() => _ForgotScreenState();
}
class _ForgotScreenState extends State<ForgotScreen> {
  final emailC = TextEditingController();
  bool busy = false;
  @override void dispose() { emailC.dispose(); super.dispose(); }
  Future<void> send() async {
    final email = emailC.text.trim();
    if (email.isEmpty) { showMsg(context, 'Please enter your email.'); return; }
    setState(() => busy = true);
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (!mounted) return;
      showMsg(context, 'If this email is registered, a reset link was sent to it.');
      widget.onBack();
    } catch (e) {
      if (mounted) showMsg(context, authMessage(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
  @override Widget build(BuildContext context) => Scaffold(backgroundColor: ink, body: SafeArea(child: Padding(padding: const EdgeInsets.all(24), child: Column(children: [
    Align(alignment: Alignment.centerLeft, child: IconButton(onPressed: widget.onBack, icon: const Icon(Icons.arrow_back, color: Colors.white))),
    const SizedBox(height: 55), const Icon(Icons.mark_email_read, color: gold, size: 100), const SizedBox(height: 24),
    const Text('Forgot Password', style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold)),
    const SizedBox(height: 18), const Text('Enter your email to receive a password reset link', textAlign: TextAlign.center, style: TextStyle(color: Colors.white70)),
    const SizedBox(height: 48), _AuthField(hint: 'Email', icon: Icons.email_outlined, controller: emailC, keyboard: TextInputType.emailAddress),
    const Spacer(), SizedBox(width: double.infinity, height: 56, child: FilledButton(style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.white), onPressed: busy ? null : send, child: const Text('Send Link', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)))),
    const SizedBox(height: 45),
  ]))));
}

class SimpleAuthScreen extends StatelessWidget {
  final String title, subtitle, field, button; final IconData icon; final VoidCallback onNext, onBack; final String? secondField;
  const SimpleAuthScreen({super.key, required this.title, required this.subtitle, required this.field, required this.button, required this.icon, required this.onNext, required this.onBack, this.secondField});
  @override Widget build(BuildContext context) => Scaffold(backgroundColor: ink, body: SafeArea(child: Padding(padding: const EdgeInsets.all(24), child: Column(children: [
    Align(alignment: Alignment.centerLeft, child: IconButton(onPressed: onBack, icon: const Icon(Icons.arrow_back, color: Colors.white))),
    const SizedBox(height: 55), Icon(icon, color: gold, size: 100), const SizedBox(height: 24),
    Text(title, style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold)),
    const SizedBox(height: 18), Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
    const SizedBox(height: 48), _AuthField(hint: field, icon: Icons.email_outlined),
    if (secondField != null) ...[const SizedBox(height: 18), _AuthField(hint: secondField!, icon: Icons.visibility_off, obscure: true)],
    const Spacer(), SizedBox(width: double.infinity, height: 56, child: FilledButton(style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.white), onPressed: onNext, child: Text(button, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)))),
    const SizedBox(height: 45),
  ]))));
}

class VerifyScreen extends StatelessWidget {
  final VoidCallback onNext, onBack;
  const VerifyScreen({super.key, required this.onNext, required this.onBack});
  @override Widget build(BuildContext context) => Scaffold(backgroundColor: ink, body: SafeArea(child: Padding(padding: const EdgeInsets.all(24), child: Column(children: [
    Align(alignment: Alignment.centerLeft, child: IconButton(onPressed: onBack, icon: const Icon(Icons.arrow_back, color: Colors.white))),
    const SizedBox(height: 60), const Icon(Icons.verified_user_outlined, color: gold, size: 110),
    const SizedBox(height: 24), const Text('Verify Code', style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold)),
    const SizedBox(height: 35), const Text('Enter 4-digit code sent to your email', style: TextStyle(color: Colors.white70)),
    const SizedBox(height: 35), Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: List.generate(4, (_) => SizedBox(width: 58, child: TextField(textAlign: TextAlign.center, keyboardType: TextInputType.number, maxLength: 1, decoration: const InputDecoration(counterText: '', filled: true, fillColor: Colors.white, border: OutlineInputBorder()))))),
    const SizedBox(height: 22), const Text('Resend code in 2:12', style: TextStyle(color: Colors.white70)),
    const Spacer(), SizedBox(width: double.infinity, height: 56, child: FilledButton(style: FilledButton.styleFrom(backgroundColor: gold), onPressed: onNext, child: const Text('Verify code', style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.bold)))),
    const SizedBox(height: 45),
  ]))));
}

class HomeScreen extends StatelessWidget {
  final void Function(String) onGo; final Set<int> favorites; final void Function(int) onFav, onAdd; final int cartCount;
  const HomeScreen({super.key, required this.onGo, required this.favorites, required this.onFav, required this.onAdd, required this.cartCount});
  @override Widget build(BuildContext context) => Scaffold(body: SafeArea(child: Column(children: [
    Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 10), child: Row(children: [IconButton(onPressed: () => _showMenu(context, onGo), icon: const Icon(Icons.menu)), const Spacer(), const Text('Double ', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)), const Text('A', style: TextStyle(fontSize: 22, color: gold, fontWeight: FontWeight.bold)), const Spacer(), IconButton(onPressed: () => onGo('notifications'), icon: const Icon(Icons.notifications_none))])),
    Padding(padding: const EdgeInsets.symmetric(horizontal: 18), child: TextField(decoration: InputDecoration(hintText: 'Search', prefixIcon: const Icon(Icons.search), border: OutlineInputBorder(borderRadius: BorderRadius.circular(28))))),
    const SizedBox(height: 18),
    Container(height: 150, margin: const EdgeInsets.symmetric(horizontal: 18), decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), gradient: const LinearGradient(colors: [Color(0xFF261700), Color(0xFF050505)])), child: const Padding(padding: EdgeInsets.all(20), child: Align(alignment: Alignment.centerLeft, child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [Text('Train Harder', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)), Text('Gear Up', style: TextStyle(color: gold, fontSize: 25, fontWeight: FontWeight.w900)), Text('مستلزمات الجيم', style: TextStyle(color: Colors.white))])))),
    const SizedBox(height: 14),
    Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [ _QuickIcon(Icons.fitness_center, 'Supplements', () {}), _QuickIcon(Icons.checkroom, 'Gym Wear', () => onGo('wear')), _QuickIcon(Icons.sports_gymnastics, 'Gear', () {}), _QuickIcon(Icons.card_giftcard, 'Samples', () => onGo('samples'))]),
    Padding(padding: const EdgeInsets.fromLTRB(18, 10, 18, 8), child: Row(children: [const Text('Best Seller:', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)), const Spacer(), TextButton(onPressed: () => onGo('home'), child: const Text('see all', style: TextStyle(color: gold, fontSize: 18)))])),
    Expanded(child: GridView.builder(padding: const EdgeInsets.symmetric(horizontal: 16), itemCount: 4, gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: .72, crossAxisSpacing: 12, mainAxisSpacing: 12), itemBuilder: (_, i) => ProductCard(index: i, favorite: favorites.contains(i), onFav: onFav, onAdd: onAdd, onTap: () => onGo('details')))),
  ])), bottomNavigationBar: _BottomNav(onGo: onGo, cartCount: cartCount, selected: 0));
}

class _QuickIcon extends StatelessWidget {
  final IconData icon; final String label; final VoidCallback onTap;
  const _QuickIcon(this.icon, this.label, this.onTap);
  @override Widget build(BuildContext context) => InkWell(onTap: onTap, child: Column(children: [CircleAvatar(backgroundColor: Colors.white, child: Icon(icon, color: ink)), const SizedBox(height: 4), Text(label, style: const TextStyle(fontSize: 10))]));
}

class ProductCard extends StatelessWidget {
  final int index; final bool favorite; final void Function(int) onFav, onAdd; final VoidCallback? onTap;
  const ProductCard({super.key, required this.index, required this.favorite, required this.onFav, required this.onAdd, this.onTap});
  @override Widget build(BuildContext context) {
    final p = products[index];
    return InkWell(onTap: onTap, child: Container(padding: const EdgeInsets.all(9), decoration: BoxDecoration(border: Border.all(color: Colors.black12), borderRadius: BorderRadius.circular(20)), child: Column(children: [
      Align(alignment: Alignment.centerLeft, child: IconButton(onPressed: () => onFav(index), icon: Icon(favorite ? Icons.favorite : Icons.favorite_border, color: favorite ? Colors.red : ink))),
      Expanded(child: Container(width: double.infinity, decoration: BoxDecoration(color: const Color(0xFFF5F5F5), borderRadius: BorderRadius.circular(14)), child: Icon(p.icon, size: 76, color: Colors.black87))),
      const SizedBox(height: 5), Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
      const Text('★★★★★', style: TextStyle(color: gold, fontSize: 18)), Text('${p.price} EGP'),
      const SizedBox(height: 5), SizedBox(width: double.infinity, height: 36, child: FilledButton(style: FilledButton.styleFrom(backgroundColor: ink, foregroundColor: Colors.white), onPressed: () => onAdd(index), child: const Text('Add to cart', style: TextStyle(fontSize: 12)))),
    ])));
  }
}

class ProductDetails extends StatefulWidget {
  final Product product; final VoidCallback onBack, onAdd, onBuy;
  const ProductDetails({super.key, required this.product, required this.onBack, required this.onAdd, required this.onBuy});
  @override State<ProductDetails> createState() => _ProductDetailsState();
}
class _ProductDetailsState extends State<ProductDetails> {
  int qty = 1;
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(leading: BackButton(onPressed: widget.onBack), actions: const [Icon(Icons.share), SizedBox(width: 18), Icon(Icons.favorite_border), SizedBox(width: 18)]), body: Column(children: [
    Expanded(child: Center(child: Icon(widget.product.icon, size: 190, color: ink))),
    Padding(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [const Text('Description:', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)), const Spacer(), const Text('★★★★★', style: TextStyle(color: gold, fontSize: 22))]),
      const SizedBox(height: 8), Text('${widget.product.name} — ${widget.product.subtitle}'),
      const SizedBox(height: 28), Row(children: [const Text('Price: ', style: TextStyle(fontSize: 18)), Text('${widget.product.price} EGP', style: const TextStyle(color: gold, fontSize: 20, fontWeight: FontWeight.bold)), const Spacer(), _Qty(qty, () => setState(() => qty = (qty - 1).clamp(1, 99).toInt()), () => setState(() => qty++))]),
      const SizedBox(height: 20), Row(children: [Expanded(child: FilledButton(onPressed: widget.onBuy, style: FilledButton.styleFrom(backgroundColor: gold), child: const Text('Buy now'))), const SizedBox(width: 12), Expanded(child: FilledButton(onPressed: widget.onAdd, style: FilledButton.styleFrom(backgroundColor: gold), child: const Text('Add to cart')))]),
    ]))
  ]), bottomNavigationBar: const SizedBox(height: 10));
}

class _Qty extends StatelessWidget {
  final int qty; final VoidCallback minus, plus;
  const _Qty(this.qty, this.minus, this.plus);
  @override Widget build(BuildContext context) => Row(children: [IconButton(onPressed: minus, icon: const Icon(Icons.remove)), Text('$qty'), IconButton(onPressed: plus, icon: const Icon(Icons.add))]);
}

class CartScreen extends StatelessWidget {
  final Map<int, int> cart;
  final int total;
  final VoidCallback onBack;
  final VoidCallback onCheckout;
  final void Function(int) onAdd;
  final void Function(int) onRemove;

  const CartScreen({
    super.key,
    required this.cart,
    required this.total,
    required this.onBack,
    required this.onAdd,
    required this.onRemove,
    required this.onCheckout,
  });

  @override
  Widget build(BuildContext context) {
    final entries = cart.entries.toList();

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: onBack),
        title: const Text(
          'My Cart',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: entries.isEmpty
                ? const Center(child: Text('Your cart is empty'))
                : ListView.builder(
                    itemCount: entries.length,
                    itemBuilder: (context, index) {
                      final entry = entries[index];
                      final product = products[entry.key];

                      return Container(
                        margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.black12),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          children: [
                            Icon(product.icon, size: 64),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    product.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(product.subtitle),
                                  Text('${product.price} EGP'),
                                  Row(
                                    children: [
                                      TextButton(
                                        onPressed: () => onAdd(entry.key),
                                        child: const Text('+1'),
                                      ),
                                      Text('${entry.value}'),
                                      TextButton(
                                        onPressed: () => onRemove(entry.key),
                                        child: const Text('-1'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: () {
                                for (var i = 0; i < entry.value; i++) {
                                  onRemove(entry.key);
                                }
                              },
                              icon: const Icon(Icons.delete_outline),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const TextField(
                  decoration: InputDecoration(
                    hintText: 'Enter promo code',
                    suffixIcon: Icon(Icons.local_offer),
                  ),
                ),
                const SizedBox(height: 18),
                _Summary('Subtotal:', '$total EGP'),
                const _Summary('Shipping:', 'FREE'),
                const Divider(),
                _Summary('Total:', '$total EGP', bold: true),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: gold),
                    onPressed: cart.isEmpty ? null : onCheckout,
                    child: const Text(
                      'Proceed to checkout',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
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

class _Summary extends StatelessWidget {
  final String label, value; final bool bold;
  const _Summary(this.label, this.value, {this.bold = false});
  @override Widget build(BuildContext context) => Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Row(children: [Text(label, style: TextStyle(fontWeight: bold ? FontWeight.bold : FontWeight.normal)), const Spacer(), Text(value, style: TextStyle(fontWeight: bold ? FontWeight.bold : FontWeight.normal))]));
}

class ProductListScreen extends StatelessWidget {
  final String title; final List<int> items; final VoidCallback onBack; final void Function(int) onAdd, onFav; final Set<int> favorites;
  const ProductListScreen({super.key, required this.title, required this.items, required this.onBack, required this.onAdd, required this.favorites, required this.onFav});
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(leading: BackButton(onPressed: onBack), title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold))), body: GridView.builder(padding: const EdgeInsets.all(16), itemCount: items.length, gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: .72, crossAxisSpacing: 12, mainAxisSpacing: 12), itemBuilder: (_, i) { final id = items[i]; return ProductCard(index: id, favorite: favorites.contains(id), onFav: onFav, onAdd: onAdd); }));
}


class ProfileScreen extends StatelessWidget {
  final VoidCallback onBack, onSave;
  const ProfileScreen({super.key, required this.onBack, required this.onSave});
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(leading: BackButton(onPressed: onBack), actions: const [Icon(Icons.notifications_none), SizedBox(width: 16)]), body: ListView(padding: const EdgeInsets.all(22), children: [
    const Center(child: CircleAvatar(radius: 48, child: Icon(Icons.person, size: 55))), const SizedBox(height: 24),
    for (final f in ['Username', 'Full name', 'Phone Number', 'Email', 'Address', 'Birth Date']) Padding(padding: const EdgeInsets.only(bottom: 18), child: TextField(decoration: InputDecoration(hintText: f, suffixIcon: Icon(_fieldIcon(f)), filled: true, fillColor: const Color(0xFFF8F8F8), border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none)))),
    const SizedBox(height: 18), SizedBox(height: 54, child: FilledButton(style: FilledButton.styleFrom(backgroundColor: gold), onPressed: onSave, child: const Text('Confirm Changes', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18))))
  ]));
}
IconData _fieldIcon(String s) => s == 'Email' ? Icons.email : s == 'Phone Number' ? Icons.phone : s == 'Birth Date' ? Icons.calendar_month : Icons.account_circle;

class NotificationsScreen extends StatefulWidget {
  final VoidCallback onBack;
  const NotificationsScreen({super.key, required this.onBack});
  @override State<NotificationsScreen> createState() => _NotificationsScreenState();
}
class _NotificationsScreenState extends State<NotificationsScreen> {
  String filter = 'All';
  final categories = ['All', 'Orders', 'Offers', 'Updates'];
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(leading: BackButton(onPressed: widget.onBack), title: const Text('Notifications'), actions: [TextButton(onPressed: () {}, child: const Text('Mark all read'))]), body: Column(children: [
    SingleChildScrollView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.all(12), child: Row(children: categories.map((c) => Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(label: Text(c), selected: filter == c, onSelected: (_) => setState(() => filter = c), selectedColor: gold))).toList())),
    Expanded(child: ListView(children: [
      _Notice(Icons.local_shipping, 'Order update', 'Your order has been confirmed and is being prepared.', 'Orders'),
      _Notice(Icons.local_offer, 'Special offer', 'Enjoy exclusive deals on selected supplements.', 'Offers'),
      _Notice(Icons.system_update, 'New arrivals', 'Check out the latest gym gear and accessories.', 'Updates'),
    ].where((w) => filter == 'All' || (w as _Notice).category == filter).toList()))
  ]));
}
class _Notice extends StatelessWidget {
  final IconData icon; final String title, body, category;
  const _Notice(this.icon, this.title, this.body, this.category);
  @override Widget build(BuildContext context) => ListTile(contentPadding: const EdgeInsets.all(16), leading: CircleAvatar(backgroundColor: const Color(0xFFFFF3C4), child: Icon(icon, color: ink)), title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)), subtitle: Text(body), trailing: const Text('Now', style: TextStyle(color: Colors.black45)));
}

class CheckoutScreen extends StatelessWidget {
  final int total; final VoidCallback onBack, onDone;
  const CheckoutScreen({super.key, required this.total, required this.onBack, required this.onDone});
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(leading: BackButton(onPressed: onBack), title: const Text('Checkout')), body: Padding(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Text('Delivery address', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)), const SizedBox(height: 12), const TextField(decoration: InputDecoration(hintText: 'Enter your address', border: OutlineInputBorder())), const SizedBox(height: 25),
    const Text('Payment method', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)), const SizedBox(height: 12), const Card(child: ListTile(leading: Icon(Icons.payments), title: Text('Cash on delivery'), trailing: Icon(Icons.check_circle, color: gold))),
    const Spacer(), _Summary('Total:', '$total EGP', bold: true), const SizedBox(height: 16), SizedBox(width: double.infinity, height: 54, child: FilledButton(style: FilledButton.styleFrom(backgroundColor: gold), onPressed: onDone, child: const Text('Place order', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold))))
  ])));
}

class _BottomNav extends StatelessWidget {
  final void Function(String) onGo; final int cartCount, selected;
  const _BottomNav({required this.onGo, required this.cartCount, required this.selected});
  @override Widget build(BuildContext context) => BottomNavigationBar(currentIndex: selected, type: BottomNavigationBarType.fixed, selectedItemColor: ink, unselectedItemColor: ink, onTap: (i) => onGo(['home','cart','profile','favorites'][i]), items: [
    const BottomNavigationBarItem(icon: Icon(Icons.home_outlined), label: ''),
    BottomNavigationBarItem(icon: Badge(label: cartCount > 0 ? Text('$cartCount') : null, child: const Icon(Icons.shopping_cart_outlined)), label: ''),
    const BottomNavigationBarItem(icon: Icon(Icons.account_circle_outlined), label: ''),
    const BottomNavigationBarItem(icon: Icon(Icons.favorite_border), label: ''),
  ]);
}
void _showMenu(BuildContext context, void Function(String) go) {
  showModalBottomSheet(context: context, builder: (_) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
    for (final item in {'Home':'home', 'Gym Wear':'wear', 'Free Sample':'samples', 'Favourites':'favorites', 'My Cart':'cart', 'Profile':'profile', 'Notifications':'notifications'}.entries)
      ListTile(title: Text(item.key), onTap: () { Navigator.pop(context); go(item.value); }),
    ListTile(leading: const Icon(Icons.logout), title: const Text('Log out'), onTap: () async { Navigator.pop(context); await FirebaseAuth.instance.signOut(); go('login'); }),
  ])));
}
