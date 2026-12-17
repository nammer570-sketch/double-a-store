import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import 'core.dart';
import 'i18n.dart';

/// Loads the product catalog from Firestore ("products"). If the collection is
/// empty or unreachable, the built-in catalog in core.dart keeps working.
class Catalog {
  /// True when the last load from the database failed (phone is offline).
  static final ValueNotifier<bool> offline = ValueNotifier<bool>(false);

  static StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;

  static CollectionReference<Map<String, dynamic>> get collection =>
      FirebaseFirestore.instance.collection('products');

  static void _apply(QuerySnapshot<Map<String, dynamic>> snap) {
    if (snap.docs.isEmpty) return;
    final list = <Product>[];
    for (final d in snap.docs) {
      var p = Product.fromMap(d.id, d.data());
      if (p.images.isEmpty) {
        // Photos shipped with the app fill in for products that have none.
        for (final b in builtInProducts) {
          if (b.id == p.id && b.images.isNotEmpty) {
            p = Product.fromMap(d.id, {...d.data(), 'images': b.images});
            break;
          }
        }
      }
      if (p.name.isNotEmpty) list.add(p);
    }
    if (list.isEmpty) return;
    list.sort((a, b) => a.sort.compareTo(b.sort));
    allProducts = list;
    dynamicAr.clear();
    for (final p in list) {
      if (p.nameAr.isNotEmpty) dynamicAr[p.name] = p.nameAr;
      if (p.descriptionAr.isNotEmpty) dynamicAr[p.description] = p.descriptionAr;
    }
    app.refresh();
  }

  static Future<void> init() async {
    try {
      _apply(await collection.get().timeout(const Duration(seconds: 4)));
      offline.value = false;
    } catch (_) {
      offline.value = true;
    }
    _sub ??= collection.snapshots().listen(_apply, onError: (_) {});
  }

  /// Copies the built-in catalog into Firestore (used once by the admin).
  static Future<void> seedBuiltIn() async {
    final batch = FirebaseFirestore.instance.batch();
    for (var i = 0; i < builtInProducts.length; i++) {
      final p = builtInProducts[i];
      final data = p.toMap()..['sort'] = i;
      batch.set(collection.doc(p.id), data);
    }
    await batch.commit();
  }
}
