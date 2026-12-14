import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'core.dart';
import 'shop_screens.dart';

/// Saves the current cart as an order in Firestore (collection "orders").
/// Returns null on success, or an error message to show the customer.
Future<String?> saveOrder({
  required String number,
  required String payment,
  required bool express,
  required int shipping,
  required int total,
}) async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return 'Please log in again.';
  try {
    final items = [
      for (final e in app.cart.entries)
        {
          'id': e.key,
          'name': productById(e.key).name,
          'qty': e.value,
          'price': productById(e.key).price,
        },
    ];
    await FirebaseFirestore.instance.collection('orders').add({
      'number': number,
      'uid': user.uid,
      'email': user.email,
      'name': Prefs.get(pk('fullName')),
      'phone': Prefs.get(pk('phone')),
      'address': Prefs.get(pk('address')),
      'items': items,
      'subtotal': app.subtotal,
      'discount': app.discount,
      'shipping': shipping,
      'total': total,
      'payment': payment,
      'express': express,
      'status': 'New',
      'createdAt': FieldValue.serverTimestamp(),
    }).timeout(const Duration(seconds: 15));
    return null;
  } on FirebaseException catch (e) {
    if (e.code == 'permission-denied') {
      return 'The store could not save your order (permissions). Please contact us.';
    }
    return 'Could not save your order. Check your internet and try again.';
  } catch (_) {
    return 'Could not save your order. Check your internet and try again.';
  }
}

class MyOrdersScreen extends StatelessWidget {
  const MyOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return PageShell(
      title: 'My Orders',
      centerTitle: true,
      bell: false,
      showNav: false,
      child: uid == null
          ? const Center(child: Text('Please log in.'))
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('orders')
                  .where('uid', isEqualTo: uid)
                  .snapshots(),
              builder: (context, snap) {
                if (snap.hasError) {
                  return const Center(
                      child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('Could not load your orders right now.',
                        textAlign: TextAlign.center),
                  ));
                }
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = snap.data!.docs.toList()
                  ..sort((a, b) {
                    final x = a.data()['createdAt'];
                    final y = b.data()['createdAt'];
                    if (x is! Timestamp) return -1;
                    if (y is! Timestamp) return 1;
                    return y.compareTo(x);
                  });
                if (docs.isEmpty) {
                  return const Center(
                      child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('You have no orders yet.',
                        style: TextStyle(fontSize: 18)),
                  ));
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  itemCount: docs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) => _OrderCard(docs[i].data()),
                );
              },
            ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final Map<String, dynamic> o;
  const _OrderCard(this.o);

  @override
  Widget build(BuildContext context) {
    final ts = o['createdAt'];
    final date = ts is Timestamp ? shortDate(ts.toDate()) : 'Just now';
    final items = (o['items'] as List? ?? []).cast<Map>();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFBBBBBB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('#${o['number']}',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                    color: gold, borderRadius: BorderRadius.circular(12)),
                child: Text('${o['status'] ?? 'New'}',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(date, style: const TextStyle(color: Colors.black54)),
          const SizedBox(height: 8),
          for (final it in items) Text('${it['name']}  x${it['qty']}'),
          const Divider(),
          Text('Total: ${o['total']} EGP',
              style: const TextStyle(fontWeight: FontWeight.bold)),
          Text('${o['payment']}',
              style: const TextStyle(color: Colors.black54)),
        ],
      ),
    );
  }
}

/// Saves a contact message in Firestore (collection "messages").
/// Returns null on success, or an error message to show the customer.
Future<String?> sendContactMessage(String subject, String message) async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return 'Please log in again.';
  try {
    await FirebaseFirestore.instance.collection('messages').add({
      'uid': user.uid,
      'email': user.email,
      'name': Prefs.get(pk('fullName')),
      'phone': Prefs.get(pk('phone')),
      'subject': subject,
      'message': message,
      'status': 'New',
      'createdAt': FieldValue.serverTimestamp(),
    }).timeout(const Duration(seconds: 15));
    return null;
  } on FirebaseException catch (e) {
    if (e.code == 'permission-denied') {
      return 'Your message could not be saved (permissions). Please use WhatsApp or the hotline.';
    }
    return 'Could not send your message. Check your internet and try again.';
  } catch (_) {
    return 'Could not send your message. Check your internet and try again.';
  }
}
