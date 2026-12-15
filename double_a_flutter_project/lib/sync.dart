import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show PlatformDispatcher;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'core.dart';

/// Keeps the cart and favourites in the customer's account (Firestore
/// "users/<uid>") so they follow the customer to another phone.
class CloudSync {
  static String? _uid;
  static Timer? _timer;
  static bool _listening = false;

  static DocumentReference<Map<String, dynamic>> _doc(String uid) =>
      FirebaseFirestore.instance.collection('users').doc(uid);

  static Future<void> start(String uid) async {
    if (_uid == uid) return;
    _uid = uid;
    try {
      final d = await _doc(uid).get().timeout(const Duration(seconds: 6));
      final m = d.data();
      if (m != null && _uid == uid) {
        final cart = m['cart'];
        if (cart is Map && app.cart.isEmpty) {
          cart.forEach((k, v) {
            final n = v is num ? v.toInt() : 0;
            if (n > 0 && findProduct('$k') != null) app.cart['$k'] = n;
          });
        }
        final favs = m['favorites'];
        if (favs is List) {
          for (final f in favs) {
            if (findProduct('$f') != null) app.favorites.add('$f');
          }
        }
        app.refresh();
      }
    } catch (_) {}
    if (!_listening) {
      _listening = true;
      app.addListener(_changed);
    }
  }

  static void stop() {
    _timer?.cancel();
    _uid = null;
  }

  static void _changed() {
    if (_uid == null) return;
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 2), _push);
  }

  static Future<void> _push() async {
    final uid = _uid;
    if (uid == null) return;
    try {
      await _doc(uid).set({
        'cart': Map<String, int>.of(app.cart),
        'favorites': app.favorites.toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }
}

/// Sends unexpected app errors to Firestore ("errors") so the owner can see
/// them in Admin. At most 5 per app start.
class ErrorLog {
  static int _sent = 0;

  static void init() {
    final old = FlutterError.onError;
    FlutterError.onError = (details) {
      old?.call(details);
      _send(details.exceptionAsString(), details.stack);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      _send(error.toString(), stack);
      return false;
    };
  }

  static String _cut(String s, int n) => s.substring(0, math.min(s.length, n));

  static Future<void> _send(String msg, StackTrace? st) async {
    if (_sent >= 5) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    _sent++;
    try {
      await FirebaseFirestore.instance.collection('errors').add({
        'message': _cut(msg, 300),
        'stack': _cut(st?.toString() ?? '', 800),
        'uid': uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }
}
