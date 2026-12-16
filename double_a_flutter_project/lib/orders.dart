import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' hide Text;

import 'admin.dart';
import 'catalog.dart';
import 'core.dart';
import 'info_screens.dart';
import 'shop_screens.dart';

class _StockError implements Exception {
  final String message;
  _StockError(this.message);
}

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
    final db = FirebaseFirestore.instance;
    final orderRef = db.collection('orders').doc();
    final items = [
      for (final e in app.cart.entries)
        {
          'id': e.key,
          'name': productById(e.key).name,
          'qty': e.value,
          'price': productById(e.key).price,
        },
    ];
    final data = {
      'number': number,
      'uid': user.uid,
      'email': user.email,
      'name': Prefs.get(pk('fullName')),
      'phone': Prefs.get(pk('phone')),
      'governorate': savedGovernorate,
      'address':
          '${savedGovernorate.isEmpty ? '' : '$savedGovernorate - '}${Prefs.get(pk('address'))}',
      'items': items,
      'subtotal': app.subtotal,
      'discount': app.discount,
      'promo': app.promo,
      'notes': CheckoutData.notes,
      'shipping': shipping,
      'total': total,
      'payment': payment,
      'express': express,
      'status': 'New',
      'createdAt': FieldValue.serverTimestamp(),
    };
    final cart = Map<String, int>.of(app.cart);
    // One transaction: check the stock, lower it, and save the order together.
    await db.runTransaction((tx) async {
      final seen = <String, Map<String, dynamic>?>{};
      for (final id in cart.keys) {
        final snap = await tx.get(db.collection('products').doc(id));
        seen[id] = snap.data();
      }
      for (final e in cart.entries) {
        final m = seen[e.key];
        if (m == null) continue; // built-in product not in the database yet
        final name = '${m['name'] ?? 'An item'}';
        if (m['active'] == false || m['inStock'] == false) {
          throw _StockError(
              '$name is no longer available. It was removed from your cart.');
        }
        final st = (m['stock'] as num?)?.toInt();
        if (st != null && st < e.value) {
          throw _StockError(
              st <= 0 ? '$name is sold out.' : 'Only $st of $name left.');
        }
      }
      for (final e in cart.entries) {
        final st = (seen[e.key]?['stock'] as num?)?.toInt();
        if (st != null) {
          tx.update(db.collection('products').doc(e.key), {'stock': st - e.value});
        }
      }
      tx.set(orderRef, data);
    }).timeout(const Duration(seconds: 20));
    CheckoutData.notes = '';
    return null;
  } on _StockError catch (e) {
    await Catalog.init();
    app.refresh();
    return e.message;
  } on FirebaseException catch (e) {
    if (e.code == 'permission-denied') {
      return 'The store could not save your order (permissions). Please contact us.';
    }
    return 'Could not save your order. Check your internet and try again.';
  } catch (_) {
    return 'Could not save your order. Check your internet and try again.';
  }
}

/// Small card on the home screen showing the customer's current order.
class ActiveOrderCard extends StatelessWidget {
  const ActiveOrderCard({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return const SizedBox.shrink();
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('orders')
          .where('uid', isEqualTo: uid)
          .snapshots(),
      builder: (context, snap) {
        if (snap.hasError || !snap.hasData) return const SizedBox.shrink();
        Map<String, dynamic>? latest;
        Timestamp? latestTs;
        for (final d in snap.data!.docs) {
          final o = d.data();
          final st = '${o['status'] ?? 'New'}';
          if (st != 'New' && st != 'Confirmed' && st != 'Shipped') continue;
          final ts = o['createdAt'];
          if (latest == null ||
              (ts is Timestamp &&
                  (latestTs == null || ts.compareTo(latestTs) > 0))) {
            latest = o;
            latestTs = ts is Timestamp ? ts : latestTs;
          }
        }
        if (latest == null) return const SizedBox.shrink();
        final st = '${latest['status'] ?? 'New'}';
        final label = st == 'New' ? 'Received' : st;
        return GestureDetector(
          onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const MyOrdersScreen())),
          child: Container(
            margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: surfaceC,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: gold, width: 1.5),
            ),
            child: Row(
              children: [
                const Icon(Icons.local_shipping_outlined, color: gold),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Your active order',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      Text('#${latest['number']}  -  ${tr(label)}',
                          style: TextStyle(color: mutedC, fontSize: 13)),
                    ],
                  ),
                ),
                const Text('Track',
                    style: TextStyle(
                        color: Color(0xFFE08A00), fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        );
      },
    );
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
                  itemBuilder: (_, i) => _OrderCard(docs[i].data(), docs[i].reference),
                );
              },
            ),
    );
  }
}

const _trackSteps = ['Placed', 'Confirmed', 'Shipped', 'Delivered'];

int _stepOf(String status) {
  switch (status) {
    case 'Confirmed':
      return 1;
    case 'Shipped':
      return 2;
    case 'Delivered':
      return 3;
    default:
      return 0;
  }
}

class OrderTimeline extends StatelessWidget {
  final String status;
  const OrderTimeline(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    if (status == 'Cancelled') {
      return Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFFFFE5E5),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Row(
          children: [
            Icon(Icons.cancel_outlined, color: Colors.red),
            SizedBox(width: 8),
            Text('This order was cancelled',
                style: TextStyle(
                    color: Colors.red, fontWeight: FontWeight.w600)),
          ],
        ),
      );
    }
    final current = _stepOf(status);
    return Row(
      children: [
        for (var i = 0; i < _trackSteps.length; i++) ...[
          Expanded(
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Container(
                          height: 3,
                          color: i == 0
                              ? Colors.transparent
                              : (i <= current ? gold : const Color(0xFFDDDDDD))),
                    ),
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i <= current ? gold : const Color(0xFFDDDDDD),
                      ),
                      child: i <= current
                          ? const Icon(Icons.check, size: 15, color: Colors.black)
                          : null,
                    ),
                    Expanded(
                      child: Container(
                          height: 3,
                          color: i == _trackSteps.length - 1
                              ? Colors.transparent
                              : (i < current ? gold : const Color(0xFFDDDDDD))),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(_trackSteps[i],
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight:
                            i == current ? FontWeight.bold : FontWeight.normal)),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _OrderCard extends StatelessWidget {
  final Map<String, dynamic> o;
  final DocumentReference<Map<String, dynamic>> ref;
  const _OrderCard(this.o, this.ref);

  Future<void> _cancel(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Cancel this order?'),
        content: const Text('The store will not prepare or ship it.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Keep order')),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Cancel order',
                  style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.update({'status': 'Cancelled'});
      if (context.mounted) showMsg(context, 'Your order was cancelled.');
    } catch (_) {
      if (context.mounted) {
        showMsg(context,
            'Could not cancel. The order may already be confirmed. Contact us.');
      }
    }
  }

  Product? _find(String id) {
    return findProduct(id);
  }

  @override
  Widget build(BuildContext context) {
    final ts = o['createdAt'];
    final date = ts is Timestamp ? shortDate(ts.toDate()) : 'Just now';
    final items = (o['items'] as List? ?? []).cast<Map>();
    final status = '${o['status'] ?? 'New'}';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderC),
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
              Text(date, style: TextStyle(color: mutedC)),
            ],
          ),
          const SizedBox(height: 12),
          OrderTimeline(status),
          const SizedBox(height: 12),
          SizedBox(
            height: 54,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final it in items)
                  if (_find('${it['id']}') != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ProductImage(_find('${it['id']}')!.image,
                          width: 44, height: 54, fit: BoxFit.contain),
                    ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          for (final it in items) Text('${it['name']}  x${it['qty']}'),
          const Divider(),
          Text('Deliver to: ${o['address'] ?? ''}',
              style: TextStyle(color: mutedC, fontSize: 13)),
          if ('${o['tracking'] ?? ''}'.isNotEmpty)
            Text('Tracking number: ${o['tracking']}',
                style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Row(
            children: [
              Text('Total: ${o['total']} EGP',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              const Spacer(),
              Text('${o['payment']}',
                  style: TextStyle(color: mutedC, fontSize: 13)),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => openLink(
                  context,
                  'https://wa.me/$contactWhatsappIntl?text=${Uri.encodeComponent('Hello Double A, I have a question about my order ${o['number']}')}'),
              icon: const Icon(Icons.chat, size: 18),
              label: const Text('Ask about this order'),
            ),
          ),
          if (status == 'New')
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _cancel(context),
                icon: const Icon(Icons.cancel_outlined,
                    size: 18, color: Colors.red),
                label: const Text('Cancel order',
                    style: TextStyle(color: Colors.red)),
              ),
            ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () {
                var added = 0;
                for (final it in items) {
                  final p = _find('${it['id']}');
                  if (p != null) {
                    app.add(p.id, (it['qty'] as num?)?.toInt() ?? 1);
                    added++;
                  }
                }
                showMsg(
                    context,
                    added > 0
                        ? 'Items added to your cart.'
                        : 'These products are no longer available.');
              },
              icon: const Icon(Icons.replay, size: 18),
              label: const Text('Order again'),
            ),
          ),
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
