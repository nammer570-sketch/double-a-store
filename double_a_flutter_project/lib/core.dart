import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'admin.dart';
import 'fx.dart';
import 'i18n.dart';
import 'info_screens.dart';
import 'orders.dart';
import 'shop_screens.dart';
import 'sync.dart';

export 'i18n.dart' show Text, tr;

// ---------------------------------------------------------------------------
// Colors and constants
// ---------------------------------------------------------------------------

const gold = Color(0xFFF7BC00);
const ink = Color(0xFF0A0A0A);
const darkBg = Color(0xFF0B0B0B);

/// Dark mode and language, saved on the phone. Changing either one rebuilds
/// the whole app (see main.dart).
class AppSettings extends ChangeNotifier {
  bool dark = false;
  bool ar = false;

  void load() {
    dark = Prefs.get('pref:dark') == '1';
    ar = Prefs.get('pref:lang') == 'ar';
  }

  Future<void> setDark(bool v) async {
    await Prefs.set('pref:dark', v ? '1' : '0');
    dark = v;
    notifyListeners();
  }

  Future<void> setArabic(bool v) async {
    await Prefs.set('pref:lang', v ? 'ar' : 'en');
    ar = v;
    notifyListeners();
  }
}

final settings = AppSettings();

// Theme-aware colours used instead of fixed white / black.
Color get surfaceC => settings.dark ? const Color(0xFF1E1E20) : Colors.white;
Color get fillC =>
    settings.dark ? const Color(0xFF2C2C2E) : const Color(0xFFF3F3F3);
Color get textC => settings.dark ? const Color(0xFFE9E9EB) : ink;
Color get mutedC => settings.dark ? Colors.white60 : Colors.black54;
Color get softTextC => settings.dark ? Colors.white70 : Colors.black87;
Color get btnC => settings.dark ? const Color(0xFF3A3A3C) : ink;
Color get borderC =>
    settings.dark ? const Color(0xFF38383B) : const Color(0xFFBBBBBB);
Color get noteBgC =>
    settings.dark ? const Color(0xFF2B2616) : const Color(0xFFFFF7D6);
Color get noteTextC =>
    settings.dark ? const Color(0xFFF2C14E) : const Color(0xFF8A4B00);
Color get headerC => settings.dark ? const Color(0xFF111113) : Colors.black;
List<Color> get photoPanelC => settings.dark
    ? const [Color(0xFF47474B), Color(0xFF38383C)]
    : const [Color(0xFFF8F8F8), Color(0xFFECECEC)];
Color get dividerC => settings.dark ? Colors.white24 : Colors.black;

const freeShippingFrom = 2500;
const standardShippingFee = 80;
const expressShippingFee = 110;

/// Standard shipping fee per governorate (EGP). Edit the numbers here.
const _feeNear = 60; // Cairo, Giza
const _feeMid = 80; // Alexandria, Delta, Canal
const _feeFar = 100; // Upper Egypt, Red Sea, Sinai, Matrouh
const governorateFees = <String, int>{
  'Cairo': _feeNear,
  'Giza': _feeNear,
  'Alexandria': _feeMid,
  'Qalyubia': _feeMid,
  'Sharqia': _feeMid,
  'Dakahlia': _feeMid,
  'Gharbia': _feeMid,
  'Monufia': _feeMid,
  'Beheira': _feeMid,
  'Kafr El Sheikh': _feeMid,
  'Damietta': _feeMid,
  'Port Said': _feeMid,
  'Ismailia': _feeMid,
  'Suez': _feeMid,
  'Faiyum': _feeFar,
  'Beni Suef': _feeFar,
  'Minya': _feeFar,
  'Assiut': _feeFar,
  'Sohag': _feeFar,
  'Qena': _feeFar,
  'Luxor': _feeFar,
  'Aswan': _feeFar,
  'Red Sea': _feeFar,
  'New Valley': _feeFar,
  'Matrouh': _feeFar,
  'North Sinai': _feeFar,
  'South Sinai': _feeFar,
};

/// Express (next day) delivery is only offered in these governorates.
const expressGovernorates = ['Cairo', 'Giza', 'Alexandria'];

String get savedGovernorate => Prefs.get(pk('governorate'));

/// Up to 4 delivery addresses remembered on this phone for the customer.
List<Map<String, String>> get savedAddresses {
  try {
    final raw = Prefs.get(pk('addresses'));
    if (raw.isEmpty) return [];
    return [
      for (final e in (jsonDecode(raw) as List))
        {'gov': '${e['gov']}', 'address': '${e['address']}'},
    ];
  } catch (_) {
    return [];
  }
}

Future<void> rememberAddress(String gov, String address) async {
  final list = savedAddresses;
  list.removeWhere((a) => a['address'] == address && a['gov'] == gov);
  list.insert(0, {'gov': gov, 'address': address});
  if (list.length > 4) list.removeRange(4, list.length);
  await Prefs.set(pk('addresses'), jsonEncode(list));
}

Future<void> forgetAddress(int i) async {
  final list = savedAddresses;
  if (i < 0 || i >= list.length) return;
  list.removeAt(i);
  await Prefs.set(pk('addresses'), jsonEncode(list));
}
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

  /// Removes everything stored on this phone for one customer.
  static Future<void> clearUser(String uid) async {
    final p = _prefs;
    if (p == null) return;
    for (final k in p.getKeys().where((k) => k.startsWith('$uid:')).toList()) {
      await p.remove(k);
    }
  }
}

/// Storage key that belongs to the signed-in user.
String pk(String key) {
  final uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest';
  return '$uid:$key';
}

Future<void> logout(BuildContext context) async {
  Navigator.of(context).popUntil((r) => r.isFirst);
  CloudSync.stop();
  app.reset();
  try {
    await GoogleSignIn().signOut();
  } catch (_) {}
  await FirebaseAuth.instance.signOut();
}

// ---------------------------------------------------------------------------
// Products and app state
// ---------------------------------------------------------------------------

/// Turns a Google Drive "view" link into a direct image link.
String directImageLink(String url) {
  final m = RegExp(r'drive\.google\.com/file/d/([^/?#]+)').firstMatch(url);
  if (m != null) {
    return 'https://drive.google.com/uc?export=view&id=${m.group(1)}';
  }
  return url;
}

class Product {
  final String id, name, subtitle, category, image, description;
  final int price;
  final int? oldPrice;
  final bool freeSample, bestSeller, isNew;

  /// Managed from the Admin screen (stored in Firestore "products").
  final bool inStock, active;
  final int sort;

  /// Pieces left. null = not tracked (only the In stock switch is used).
  final int? stock;

  /// Optional Arabic texts, shown when the app is in Arabic.
  final String nameAr, descriptionAr;

  /// Extra photos (links) for the gallery and the 3D spin.
  final List<String> images;

  bool get available => active && inStock && (stock == null || stock! > 0);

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
    this.bestSeller = false,
    this.isNew = false,
    this.inStock = true,
    this.active = true,
    this.sort = 0,
    this.stock,
    this.nameAr = '',
    this.descriptionAr = '',
    this.images = const [],
  });

  Map<String, dynamic> toMap() => {
        'name': name,
        'subtitle': subtitle,
        'category': category,
        'image': image,
        'description': description,
        'price': price,
        'oldPrice': oldPrice,
        'freeSample': freeSample,
        'bestSeller': bestSeller,
        'isNew': isNew,
        'inStock': inStock,
        'active': active,
        'sort': sort,
        'stock': stock,
        'nameAr': nameAr,
        'descriptionAr': descriptionAr,
        'images': images,
      };

  factory Product.fromMap(String id, Map<String, dynamic> m) {
    String str(String k) => (m[k] ?? '').toString();
    bool flag(String k, bool d) => m[k] is bool ? m[k] as bool : d;
    return Product(
      id: id,
      name: str('name'),
      subtitle: str('subtitle'),
      category: str('category'),
      image: directImageLink(str('image')),
      description: str('description'),
      price: (m['price'] as num?)?.toInt() ?? 0,
      oldPrice: (m['oldPrice'] as num?)?.toInt(),
      freeSample: flag('freeSample', false),
      bestSeller: flag('bestSeller', false),
      isNew: flag('isNew', false),
      inStock: flag('inStock', true),
      active: flag('active', true),
      sort: (m['sort'] as num?)?.toInt() ?? 0,
      stock: (m['stock'] as num?)?.toInt(),
      nameAr: str('nameAr'),
      descriptionAr: str('descriptionAr'),
      images: m['images'] is List
          ? (m['images'] as List)
              .map((e) => directImageLink('$e'.trim()))
              .where((e) => e.isNotEmpty)
              .toList()
          : const [],
    );
  }
}

// NOTE: Prices below are approximate estimates, not final store prices.
// Products using ph_*.png images are placeholders until real photos arrive.
// Products later in the list count as "newer" for the Newest sort.
const builtInProducts = <Product>[
  Product(
    id: 'whey',
    name: 'Optimum Whey Protein',
    subtitle: '2.27 kg / 73 servings',
    category: 'Whey protein',
    image: 'assets/images/whey.png',
    description:
        'Optimum Nutrition (ON) Gold Standard 100% Whey Protein Powder, Double Rich Chocolate, 2.27 kg (5 lbs).',
    price: 5600,
    bestSeller: true,
    images: [
      'assets/images/whey_on_back1.jpg',
      'assets/images/whey_on_back2.jpg',
      'assets/images/whey_on_flavor.jpg',
      'assets/images/whey_on_facts.jpg',
    ],
  ),
  Product(
    id: 'iso100',
    name: 'Dymatize ISO100 Hydrolyzed',
    subtitle: '1.37 kg / 45 servings',
    category: 'Whey protein',
    image: 'assets/images/whey_iso100.png',
    description:
        'Dymatize ISO100 hydrolyzed 100% whey protein isolate in Gourmet Vanilla flavor. 1.37 kg (3 lb), 45 servings. Each serving has 25 g protein and 5.5 g BCAAs.',
    price: 10500,
    bestSeller: true,
  ),
  Product(
    id: 'whey-revolution',
    name: 'Revolution High Whey',
    subtitle: '73 servings',
    category: 'Whey protein',
    image: 'assets/images/whey_revolution.png',
    description:
        'Revolution Nutrition High Whey protein powder in Cookie Dough Ice Cream flavor. 25 g protein per serving, 73 servings per tub.',
    price: 5200,
    isNew: true,
  ),
  Product(
    id: 'whey-prime',
    name: 'PrimeKraft Whey Protein',
    subtitle: '900 g / 30 servings',
    category: 'Whey protein',
    image: 'assets/images/whey_prime.png',
    description:
        'PrimeKraft whey protein in Chocolate Nut Bar flavor. 900 g, 30 servings, 25 g protein per serving, with hydrolyzed peptides and a vitamin-mineral complex.',
    price: 1800,
  ),
  Product(
    id: 'whey-adaptogen',
    name: 'Adaptogen Gold Whey',
    subtitle: '900 g / 30 servings',
    category: 'Whey protein',
    image: 'assets/images/whey_adapt.png',
    description:
        'Adaptogen Science Gold Whey, 100% concentrated whey protein, Original flavor. 900 g, 30 servings. Each serving has 21 g protein, 4.7 g BCAA and 2 g leucine.',
    price: 1650,
    isNew: true,
  ),
  Product(
    id: 'creatine',
    name: 'Optimum Creatine',
    subtitle: '1.2 kg / 240 servings',
    category: 'Creatine',
    image: 'assets/images/creatine.png',
    description:
        'Optimum Nutrition Micronized Creatine Powder, unflavored.',
    price: 1540,
    oldPrice: 2200,
    freeSample: true,
    bestSeller: true,
  ),
  Product(
    id: 'creatine-applied',
    name: 'Applied Nutrition Creatine',
    subtitle: '50 servings',
    category: 'Creatine',
    image: 'assets/images/cre_applied.png',
    description:
        'Applied Nutrition micronized creatine monohydrate. 100% creatine monohydrate powder, 50 servings.',
    price: 1300,
    isNew: true,
  ),
  Product(
    id: 'creatine-essential',
    name: 'Essential Labs Creatine',
    subtitle: '500 g / 120 servings',
    category: 'Creatine',
    image: 'assets/images/cre_essential.png',
    description:
        'Pure 100% creatine monohydrate powder, unflavoured. 500 g, 120 servings, 5 g per serving.',
    price: 1000,
  ),
  Product(
    id: 'creatine-jacked',
    name: 'Jacked Factory Creatine',
    subtitle: '150 g / 30 servings',
    category: 'Creatine',
    image: 'assets/images/cre_jacked.png',
    description:
        'Jacked Factory Essential Series creatine monohydrate, unflavored. 150 g, 30 servings, 5,000 mg per serving.',
    price: 750,
  ),
  Product(
    id: 'creatine-wellcore',
    name: 'Wellcore Creatine',
    subtitle: '100 g / 33 servings',
    category: 'Creatine',
    image: 'assets/images/cre_wellcore.png',
    description:
        'Wellcore micronised creatine monohydrate, unflavoured. 100 g, 33 servings, 3 g per serving.',
    price: 450,
    freeSample: true,
  ),
  Product(
    id: 'c4',
    name: 'C4 Original Pre-Workout',
    subtitle: 'Fruit Punch / 60 servings',
    category: 'Pre-workout',
    image: 'assets/images/pre_c4.png',
    description:
        'Cellucor C4 Original pre-workout powder in Fruit Punch flavor. 60 servings (360 g). Take before training.',
    price: 2900,
    bestSeller: true,
  ),
  Product(
    id: 'psychotic',
    name: 'Insane Labz Psychotic',
    subtitle: 'Watermelon / 35 servings',
    category: 'Pre-workout',
    image: 'assets/images/pre_psychotic.png',
    description:
        'Insane Labz Psychotic pre-workout powder in Watermelon flavor. 35 servings (220 g). Take before training.',
    price: 2500,
    isNew: true,
  ),
  Product(
    id: 'nitro-surge',
    name: 'Jacked Factory Nitro Surge',
    subtitle: '30 servings',
    category: 'Pre-workout',
    image: 'assets/images/pre_nitro.png',
    description:
        'Jacked Factory Nitro Surge pre-workout powder, 30 servings. Take before training.',
    price: 1900,
    isNew: true,
  ),
  Product(
    id: 'dynamite',
    name: 'Wellversed Dynamite',
    subtitle: 'Watermelon Ice / 15 servings',
    category: 'Pre-workout',
    image: 'assets/images/pre_dynamite.png',
    description:
        'Wellversed Dynamite Original pre-workout in Watermelon Ice flavor. 15 servings (210 g). Each serving has 200 mg caffeine, 200 mg Alpha GPC and 6500 mg citrulline complex.',
    price: 1100,
  ),
  Product(
    id: 'carb-x',
    name: 'Applied Nutrition Carb-X',
    subtitle: '1.2 kg / 48 servings',
    category: 'Carb',
    image: 'assets/images/carb_x.png',
    description:
        'Applied Nutrition Carb-X cyclic dextrin carbohydrate powder, unflavoured. 1.2 kg, 48 servings, 25 g carbs and 0 g sugar per serving. Tested for athletes.',
    price: 1450,
    bestSeller: true,
  ),
  Product(
    id: 'carb-plus',
    name: 'Carb Plus',
    subtitle: '2 kg / 66 servings',
    category: 'Carb',
    image: 'assets/images/carb_plus.png',
    description:
        'Carb Plus carbohydrate powder. 2 kg, 66 servings. Each serving has 29 g carbs, 116 calories, 0 g fat and 0 g sugar.',
    price: 900,
    freeSample: true,
  ),
  Product(
    id: 'carb-surge',
    name: 'Jacked Factory Carb Surge',
    subtitle: '819 g / 30 servings',
    category: 'Carb',
    image: 'assets/images/carb_surge.png',
    description:
        'Jacked Factory Carb Surge premium carbohydrate fuel, Peach Mango flavor. 30 servings (819 g) for quick energy around training.',
    price: 1250,
    isNew: true,
  ),
  Product(
    id: 'hydra-carb',
    name: 'EPN Hydra Carb',
    subtitle: '1365 g / 50 servings',
    category: 'Carb',
    image: 'assets/images/carb_hydra.png',
    description:
        'Enhanced Performance Nutrition Hydra Carb, Summer Punch flavor. 50 servings (1365 g). Each serving has 24 g carbs and 200 mg electrolytes, with fast digestion.',
    price: 1700,
    isNew: true,
  ),
  Product(
    id: 'mass-furious',
    name: 'Furious Mass 36500',
    subtitle: '3 kg / 6.6 lb',
    category: 'Mass gainer',
    image: 'assets/images/gain_furious.png',
    description:
        'Furious Nutrition Mass 36500 hypercaloric gainer. 3 kg (6.6 lb). 26 g protein per serving from whey isolate, WPC, casein and collagen, with glutamine and 22 vitamins and minerals.',
    price: 1500,
    bestSeller: true,
  ),
  Product(
    id: 'mass-usn',
    name: 'USN Hyperbolic Mass',
    subtitle: '1 kg / 13 scoops',
    category: 'Mass gainer',
    image: 'assets/images/gain_usn.png',
    description:
        'USN Hyperbolic Mass gH all-in-one extreme mass gainer, Strawberry Cheesecake flavor. 1 kg, 13 scoops. 60 g protein per serving, with BCAAs, creatine and glycine.',
    price: 1350,
    isNew: true,
  ),
  Product(
    id: 'mass-procorps',
    name: 'Procorps Force Mass',
    subtitle: '3 kg',
    category: 'Mass gainer',
    image: 'assets/images/gain_procorps.png',
    description:
        'Procorps Force Mass weight gainer. 3 kg. 19 g protein and 123 g carbs per serving, from waxy maize and a whey blend (concentrate, isolate and hydrolyzed).',
    price: 1700,
  ),
  Product(
    id: 'vitamin-c',
    name: 'Vitamin C Gummies',
    subtitle: '60 gummies',
    category: 'Vitamins',
    image: 'assets/images/vit_c.png',
    description:
        'Xemenry Vitamin C gummies with elderberry, cherry, citrus and rosehips. 60 gummies. Dietary supplement.',
    price: 450,
    freeSample: true,
  ),
  Product(
    id: 'omega3-now',
    name: 'NOW Omega-3',
    subtitle: '100 softgels',
    category: 'Vitamins',
    image: 'assets/images/omega_now.png',
    description:
        'NOW Foods molecularly distilled Omega-3 fish oil. 100 softgels, each with 1,000 mg fish oil (180 EPA / 120 DHA). Supports heart health.',
    price: 700,
    bestSeller: true,
  ),
  Product(
    id: 'omega3-mayfair',
    name: 'Mayfair Omega 3 Fish Oil',
    subtitle: '365 softgels',
    category: 'Vitamins',
    image: 'assets/images/omega_mayfair.png',
    description:
        'Mayfair Nutrition Omega 3 fish oil 1000 mg. 365 softgels, one a day for a year. Food supplement.',
    price: 1000,
    isNew: true,
  ),
  Product(
    id: 'wellman-max',
    name: 'Wellman Max',
    subtitle: 'Triple pack',
    category: 'Vitamins',
    image: 'assets/images/vit_wellman.png',
    description:
        'Vitabiotics Wellman Max triple pack for men. Over 30 nutrients: micronutrient tablets, Omega 3-6-9 capsules, and calcium with vitamin D tablets.',
    price: 950,
  ),
  Product(
    id: 'shirt',
    name: 'Compression T-Shirt',
    subtitle: 'Black compression fit',
    category: 'Gym Wear',
    image: 'assets/images/shirt.png',
    description:
        'Black short-sleeve compression T-shirt for training.',
    price: 700,
    bestSeller: true,
  ),
  Product(
    id: 'shirt-spider',
    name: 'Spider Compression Shirt',
    subtitle: 'Black with red print',
    category: 'Gym Wear',
    image: 'assets/images/wear_spider.png',
    description:
        'Black short-sleeve compression shirt with a red spider print on the chest. Tight fit and raglan sleeves for training.',
    price: 650,
    isNew: true,
  ),
  Product(
    id: 'shirt-ua',
    name: 'Under Armour HeatGear Shirt',
    subtitle: 'Black compression fit',
    category: 'Gym Wear',
    image: 'assets/images/wear_ua.png',
    description:
        'Under Armour HeatGear short-sleeve compression shirt in black. Tight fit with a small chest logo, for training.',
    price: 1200,
    bestSeller: true,
  ),
  Product(
    id: 'shirt-bat',
    name: 'Bat Print Compression Shirt',
    subtitle: 'Black with white print',
    category: 'Gym Wear',
    image: 'assets/images/wear_batman.png',
    description:
        'Black short-sleeve compression shirt with a white bat print on the chest. Suits fitness, running and cycling.',
    price: 650,
    isNew: true,
  ),
  Product(
    id: 'shirt-mesh',
    name: 'Red and Black Mesh Shirt',
    subtitle: 'Compression fit',
    category: 'Gym Wear',
    image: 'assets/images/wear_gym.png',
    description:
        'Short-sleeve compression shirt in black with red mesh panels on the shoulders and chest and a small red logo.',
    price: 800,
    oldPrice: 950,
  ),
  Product(
    id: 'dumbbell-hex',
    name: 'Hex Dumbbell Pair',
    subtitle: '2 x 10 kg',
    category: 'Equipments',
    image: 'assets/images/ph_equipment.png',
    description:
        'Pair of rubber-coated hex dumbbells, 10 kg each. Hexagonal shape stops them from rolling.',
    price: 1200,
    bestSeller: true,
  ),
  Product(
    id: 'dumbbell-adj',
    name: 'Adjustable Dumbbell Set',
    subtitle: '20 kg set',
    category: 'Equipments',
    image: 'assets/images/ph_equipment.png',
    description:
        'Adjustable dumbbell with removable plates, up to 20 kg in total.',
    price: 1900,
    isNew: true,
  ),
  Product(
    id: 'barbell',
    name: 'Barbell with Plates',
    subtitle: '50 kg set',
    category: 'Equipments',
    image: 'assets/images/ph_equipment.png',
    description:
        'Barbell with weight plates and collars, 50 kg in total.',
    price: 4500,
  ),
  Product(
    id: 'wrist-wraps',
    name: 'Boldfit Wrist Wraps',
    subtitle: 'Pair, black and red',
    category: 'Bands and wraps',
    image: 'assets/images/wrap_wrist.png',
    description:
        'Boldfit wrist wraps with a thumb loop and a hook-and-loop strap for extra wrist support when lifting. Sold as a pair.',
    price: 250,
    bestSeller: true,
  ),
  Product(
    id: 'lifting-straps',
    name: 'Fitgriff Lifting Straps',
    subtitle: 'Pair, black cotton',
    category: 'Bands and wraps',
    image: 'assets/images/wrap_straps.png',
    description:
        'Fitgriff cotton lifting straps with padded loops to help your grip on heavy pulls. Sold as a pair.',
    price: 220,
  ),
  Product(
    id: 'palm-grips',
    name: 'Bear Grip Palm Grips',
    subtitle: 'Pair, with wrist wrap',
    category: 'Bands and wraps',
    image: 'assets/images/wrap_grips.png',
    description:
        'Bear Grip palm grips with a built-in wrist wrap and finger loops, for pull-ups and lifting. Sold as a pair.',
    price: 350,
  ),
  Product(
    id: 'knee-wraps',
    name: 'AOF Sports Knee Wraps',
    subtitle: 'Pair, black',
    category: 'Bands and wraps',
    image: 'assets/images/wrap_knee.png',
    description:
        'AOF Sports elastic knee wraps with a hook-and-loop closure, for squats and heavy leg days. Sold as a pair.',
    price: 450,
    isNew: true,
  ),
];

/// Every product, including hidden ones (the Admin screen needs them).
/// Starts as the built-in catalog; replaced by Firestore data when loaded.
List<Product> allProducts = List<Product>.of(builtInProducts);

/// Products shown to customers (visible ones only).
List<Product> get products => allProducts.where((p) => p.active).toList();

Product? findProduct(String id) {
  for (final p in allProducts) {
    if (p.id == id) return p;
  }
  return null;
}

/// Never throws: a deleted product comes back as an "unavailable" stub.
Product productById(String id) =>
    findProduct(id) ??
    Product(
      id: id,
      name: 'Unavailable item',
      subtitle: '',
      category: '',
      image: '',
      description: '',
      price: 0,
      inStock: false,
      active: false,
    );

/// Shows a product photo from the app (asset) or the internet (http link).
class ProductImage extends StatelessWidget {
  final String src;
  final BoxFit fit;
  final double? width, height;
  const ProductImage(this.src,
      {super.key, this.fit = BoxFit.contain, this.width, this.height});

  @override
  Widget build(BuildContext context) {
    Widget broken(BuildContext _, Object __, StackTrace? ___) => SizedBox(
          width: width,
          height: height,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.image_not_supported_outlined,
                    color: Colors.black26),
                const SizedBox(height: 4),
                Text(
                  src.length > 34 ? src.substring(src.length - 34) : src,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 9, color: Colors.black38),
                ),
              ],
            ),
          ),
        );
    Widget fade(BuildContext c, Widget child, int? frame, bool sync) {
      if (sync) return child;
      if (frame != null) return child;
      return LayoutBuilder(builder: (_, cons) {
        final bounded = cons.hasBoundedWidth && cons.hasBoundedHeight;
        if (!bounded) return Opacity(opacity: 0, child: child);
        return const SizedBox.expand(child: Skeleton());
      });
    }

    if (src.startsWith('http')) {
      return Image.network(src,
          fit: fit,
          width: width,
          height: height,
          frameBuilder: fade,
          errorBuilder: broken);
    }
    return Image.asset(src,
        fit: fit,
        width: width,
        height: height,
        frameBuilder: fade,
        errorBuilder: broken);
  }
}

List<Product> productsIn(List<String> categories) =>
    products.where((p) => categories.contains(p.category)).toList();

List<Product> get bestSellers => products.where((p) => p.bestSeller).toList();

List<Product> get newArrivals =>
    products.where((p) => p.isNew).toList().reversed.toList();

enum SortOption { featured, newest, priceLow, priceHigh, nameAz }

String sortLabel(SortOption o) {
  switch (o) {
    case SortOption.featured:
      return 'Featured';
    case SortOption.newest:
      return 'Newest first';
    case SortOption.priceLow:
      return 'Price: low to high';
    case SortOption.priceHigh:
      return 'Price: high to low';
    case SortOption.nameAz:
      return 'Name: A to Z';
  }
}

List<Product> sortProducts(List<Product> items, SortOption o) {
  final list = List<Product>.of(items);
  int index(Product p) => products.indexWhere((x) => x.id == p.id);
  switch (o) {
    case SortOption.featured:
      break;
    case SortOption.newest:
      list.sort((a, b) => index(b).compareTo(index(a)));
      break;
    case SortOption.priceLow:
      list.sort((a, b) => a.price.compareTo(b.price));
      break;
    case SortOption.priceHigh:
      list.sort((a, b) => b.price.compareTo(a.price));
      break;
    case SortOption.nameAz:
      list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      break;
  }
  return list;
}

/// "Sort by" pill. Opens a bottom sheet with the sort choices.
class SortButton extends StatelessWidget {
  final SortOption value;
  final ValueChanged<SortOption> onChanged;

  const SortButton({super.key, required this.value, required this.onChanged});

  Future<void> _open(BuildContext context) async {
    final picked = await showModalBottomSheet<SortOption>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 14),
            const Text('Sort by',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            for (final o in SortOption.values)
              ListTile(
                title: Text(
                  sortLabel(o),
                  style: TextStyle(
                    fontWeight: o == value ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
                trailing: o == value
                    ? const Icon(Icons.check_circle, color: gold)
                    : null,
                onTap: () => Navigator.of(ctx).pop(o),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
      child: Align(
        alignment: Alignment.centerRight,
        child: GestureDetector(
          onTap: () => _open(context),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: surfaceC,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFFCCCCCC)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.sort, size: 20),
                const SizedBox(width: 6),
                Text(
                  'Sort by: ${sortLabel(value)}',
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AppState extends ChangeNotifier {
  final Map<String, int> cart = {};
  final Set<String> favorites = {};
  String? promo;
  int promoPercent = 0;

  int get cartCount => cart.values.fold(0, (a, b) => a + b);

  int get subtotal => cart.entries
      .fold(0, (sum, e) => sum + productById(e.key).price * e.value);

  int get discount =>
      promo != null ? (subtotal * promoPercent / 100).round() : 0;

  int get standardShipping {
    if (subtotal == 0 || subtotal >= freeShippingFrom) return 0;
    return governorateFees[savedGovernorate] ?? standardShippingFee;
  }

  /// False until the customer has chosen a governorate (fee is an estimate).
  bool get shippingKnown =>
      subtotal >= freeShippingFrom ||
      governorateFees.containsKey(savedGovernorate);

  int get total => subtotal - discount + standardShipping;

  bool isFav(String id) => favorites.contains(id);

  void toggleFav(String id) {
    if (!favorites.remove(id)) favorites.add(id);
    notifyListeners();
  }

  /// Called when the catalog changes: drops items that can no longer be bought.
  void refresh() {
    cart.removeWhere((id, _) {
      final p = findProduct(id);
      return p == null || !p.available;
    });
    notifyListeners();
  }

  void add(String id, [int n = 1]) {
    final p = findProduct(id);
    if (p != null && !p.available) return;
    cart[id] = (cart[id] ?? 0) + n;
    Sfx.play('add');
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

  /// Checks the code in Firestore ("promos"). Returns null when applied,
  /// otherwise a message for the customer.
  Future<String?> applyPromo(String code) async {
    final c = code.trim().toUpperCase();
    if (c.isEmpty || c.contains('/')) return 'Invalid promo code';
    try {
      final d = await FirebaseFirestore.instance
          .collection('promos')
          .doc(c)
          .get()
          .timeout(const Duration(seconds: 6));
      final m = d.data();
      if (m == null || m['active'] == false) return 'Invalid promo code';
      final exp = m['expiresAt'];
      if (exp is Timestamp && exp.toDate().isBefore(DateTime.now())) {
        return 'This promo code has expired';
      }
      final pct = (m['percent'] as num?)?.toInt() ?? 0;
      if (pct <= 0 || pct > 90) return 'Invalid promo code';
      promo = c;
      promoPercent = pct;
      notifyListeners();
      return null;
    } catch (_) {
      return 'Could not check the code. Try again.';
    }
  }

  void clearCart() {
    cart.clear();
    promo = null;
    promoPercent = 0;
    notifyListeners();
  }

  void reset() {
    cart.clear();
    favorites.clear();
    promo = null;
    promoPercent = 0;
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
      color: surfaceC,
      elevation: 3,
      shadowColor: Colors.black38,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon, size: size * 0.55, color: color ?? textC),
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
    final active = onPressed != null && !busy;
    final btn = SizedBox(
      width: double.infinity,
      height: height,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: gold,
          foregroundColor: ink,
          disabledBackgroundColor: const Color(0x66F7BC00),
          disabledForegroundColor: Colors.black45,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(height / 2),
          ),
        ),
        onPressed: busy || onPressed == null
            ? null
            : () {
                Sfx.play('tap');
                onPressed!();
              },
        child: busy
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: ink,
                ),
              )
            : Text(
                label,
                style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.bold),
              ),
      ),
    );
    return active ? Shimmer(radius: height / 2, child: btn) : btn;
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
        color: surfaceC,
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
        hintText: tr(hint),
        suffixIcon: icon == null ? null : Icon(icon, color: textC),
        filled: true,
        fillColor: surfaceC,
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
            Floating(
              child: Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: fillC,
                  shape: BoxShape.circle,
                  border: Border.all(color: gold, width: 2),
                  boxShadow: [
                    BoxShadow(
                        color: gold.withOpacity(0.25),
                        blurRadius: 24,
                        spreadRadius: 2),
                  ],
                ),
                child: Icon(icon, size: 44, color: mutedC),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: mutedC, fontSize: 16, height: 1.4),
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

  Widget _item(BuildContext context, int i, IconData icon, IconData activeIcon,
      String label, {int badge = 0}) {
    final on = index == i;
    Widget ic = Icon(on ? activeIcon : icon,
        size: 24, color: on ? ink : mutedC);
    if (badge > 0) {
      ic = Badge(label: Text('$badge'), child: ic);
    }
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Sfx.play('tap');
          _go(context, i);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOut,
                width: on ? 58 : 40,
                height: 30,
                decoration: BoxDecoration(
                  color: on ? gold : Colors.transparent,
                  borderRadius: BorderRadius.circular(15),
                ),
                alignment: Alignment.center,
                child: ic,
              ),
              const SizedBox(height: 3),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: on ? FontWeight.w700 : FontWeight.w500,
                  color: on ? textC : mutedC,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        return Container(
          decoration: BoxDecoration(
            color: surfaceC,
            border: Border(top: BorderSide(color: borderC)),
            boxShadow: const [
              BoxShadow(
                  color: Colors.black12, blurRadius: 12, offset: Offset(0, -3)),
            ],
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
              child: Row(
                children: [
                  _item(context, 0, Icons.home_outlined, Icons.home_rounded,
                      'Home'),
                  _item(context, 1, Icons.shopping_cart_outlined,
                      Icons.shopping_cart_rounded, 'Cart',
                      badge: app.cartCount),
                  _item(context, 2, Icons.account_circle_outlined,
                      Icons.account_circle_rounded, 'Profile'),
                  _item(context, 3, Icons.favorite_border,
                      Icons.favorite_rounded, 'Favourites'),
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
      _DrawerItem(Icons.receipt_long, 'My Orders', () => const MyOrdersScreen()),
      _DrawerItem(Icons.person_outline, 'Profile', () => const ProfileScreen()),
      _DrawerItem(Icons.payment, 'Payment Methods', () => const PaymentMethodsScreen()),
      _DrawerItem(Icons.replay, 'Return Policy', () => const ReturnPolicyScreen()),
      _DrawerItem(Icons.swap_horiz, 'Exchange Policy', () => const ExchangePolicyScreen()),
      _DrawerItem(Icons.local_shipping_outlined, 'Shipping Policy', () => const ShippingPolicyScreen()),
      _DrawerItem(Icons.privacy_tip_outlined, 'Privacy Policy', () => const PrivacyPolicyScreen()),
      _DrawerItem(Icons.description_outlined, 'Terms of Use', () => const TermsScreen()),
      _DrawerItem(Icons.help_outline, 'Help & FAQ', () => const HelpScreen()),
      _DrawerItem(Icons.support_agent, 'Contact Us', () => const ContactScreen()),
      _DrawerItem(Icons.notifications_none, 'Notifications', () => const NotificationsScreen()),
      if (isAdmin)
        _DrawerItem(Icons.admin_panel_settings, 'Admin', () => const AdminScreen()),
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
            color: color ?? textC,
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
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 380),
              switchInCurve: Curves.elasticOut,
              transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
              child: Icon(
                fav ? Icons.favorite : Icons.favorite_border,
                key: ValueKey(fav),
                size: 20,
                color: fav ? Colors.red : ink,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Tap target that gently shrinks while pressed.
class Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  const Pressable({super.key, required this.child, required this.onTap});

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => down = true),
      onTapUp: (_) => setState(() => down = false),
      onTapCancel: () => setState(() => down = false),
      onTap: () {
        Sfx.play('tap');
        widget.onTap();
      },
      child: AnimatedScale(
        scale: down ? 0.97 : 1,
        duration: const Duration(milliseconds: 110),
        child: widget.child,
      ),
    );
  }
}

class ProductCard extends StatelessWidget {
  final Product product;

  /// Makes the Hero tag unique when the same product appears twice on a page.
  final String heroScope;

  const ProductCard({super.key, required this.product, this.heroScope = ''});

  String get heroTag => 'product-${product.id}$heroScope';

  @override
  Widget build(BuildContext context) {
    final old = product.oldPrice;
    final discount =
        old == null ? 0 : ((1 - product.price / old) * 100).round();

    return Pressable(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) =>
              ProductDetailsScreen(product: product, heroTag: heroTag),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: surfaceC,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: settings.dark ? borderC : const Color(0xFFE6E6E6)),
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
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: photoPanelC,
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: StudioPhoto(product.image),
                    ),
                  ),
                  Positioned(
                    top: 6,
                    left: 6,
                    child: HeartButton(product.id),
                  ),
                  if (product.stock != null &&
                      product.stock! > 0 &&
                      product.stock! <= 5)
                    Positioned(
                      bottom: 6,
                      left: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'Only ${product.stock} left',
                          style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Colors.white),
                        ),
                      ),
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
                          '\u200E-$discount%',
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
            ListenableBuilder(
              listenable: app,
              builder: (context, _) {
                final n = app.cart[product.id] ?? 0;
                if (n == 0 || !product.available) {
                  return SizedBox(
                    width: double.infinity,
                    height: 38,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: btnC,
                        foregroundColor: Colors.white,
                        shape: const StadiumBorder(),
                      ),
                      onPressed: !product.available
                          ? null
                          : () {
                              HapticFeedback.lightImpact();
                              app.add(product.id);
                            },
                      child: Text(
                        product.available ? 'Add to cart' : 'Sold out',
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                    ),
                  );
                }
                return Container(
                  width: double.infinity,
                  height: 38,
                  decoration: BoxDecoration(
                    color: btnC,
                    borderRadius: BorderRadius.circular(19),
                  ),
                  child: Row(
                    children: [
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          app.removeOne(product.id);
                        },
                        child: const SizedBox(
                          width: 48,
                          height: 38,
                          child: Icon(Icons.remove,
                              color: Colors.white, size: 20),
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: Text('$n',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16)),
                        ),
                      ),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          final cap = product.stock;
                          if (cap != null && n >= cap) {
                            showMsg(context, 'Only $cap left');
                            return;
                          }
                          HapticFeedback.selectionClick();
                          app.add(product.id);
                        },
                        child: const SizedBox(
                          width: 48,
                          height: 38,
                          child: Icon(Icons.add, color: Colors.white, size: 20),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
