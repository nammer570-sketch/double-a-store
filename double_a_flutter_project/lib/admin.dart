import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'core.dart';

/// Only these accounts see the Admin screen. The Firestore rules must list
/// the same emails (see the rules in the project notes).
const adminEmails = ['nammer570@gmail.com'];

bool get isAdmin {
  final u = FirebaseAuth.instance.currentUser;
  final email = u?.email?.toLowerCase();
  return email != null && adminEmails.contains(email);
}

Future<void> openLink(BuildContext context, String url) async {
  final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication)
      .catchError((_) => false);
  if (!ok && context.mounted) showMsg(context, 'Could not open this link.');
}

const orderStatuses = ['New', 'Confirmed', 'Shipped', 'Delivered', 'Cancelled'];

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    if (!isAdmin) {
      return const PageShell(
        title: 'Admin',
        centerTitle: true,
        bell: false,
        showNav: false,
        child: Center(child: Text('Not allowed.')),
      );
    }
    return PageShell(
      title: 'Admin',
      centerTitle: true,
      bell: false,
      showNav: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('Orders'),
                  selected: tab == 0,
                  selectedColor: gold,
                  onSelected: (_) => setState(() => tab = 0),
                ),
                const SizedBox(width: 10),
                ChoiceChip(
                  label: const Text('Messages'),
                  selected: tab == 1,
                  selectedColor: gold,
                  onSelected: (_) => setState(() => tab = 1),
                ),
              ],
            ),
          ),
          Expanded(child: tab == 0 ? const _AdminList('orders') : const _AdminList('messages')),
        ],
      ),
    );
  }
}

class _AdminList extends StatelessWidget {
  final String collection;
  const _AdminList(this.collection);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection(collection).snapshots(),
      builder: (context, snap) {
        if (snap.hasError) {
          return const Center(
              child: Padding(
            padding: EdgeInsets.all(24),
            child: Text('Could not load. Check the Firestore rules.',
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
          return const Center(child: Text('Nothing here yet.'));
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          itemCount: docs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (_, i) => collection == 'orders'
              ? _AdminOrderCard(docs[i])
              : _AdminMessageCard(docs[i]),
        );
      },
    );
  }
}

String _digits(String s) => s.replaceAll(RegExp(r'[^0-9]'), '');

String _waNumber(String phone) {
  var d = _digits(phone);
  if (d.startsWith('0')) d = '20${d.substring(1)}';
  return d;
}

BoxDecoration _box() => BoxDecoration(
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFBBBBBB)),
    );

Widget _contactRow(BuildContext context, String phone) {
  if (phone.trim().isEmpty) return const SizedBox.shrink();
  return Row(
    children: [
      TextButton.icon(
        onPressed: () => openLink(context, 'tel:${_digits(phone)}'),
        icon: const Icon(Icons.call, size: 18),
        label: const Text('Call'),
      ),
      TextButton.icon(
        onPressed: () => openLink(context, 'https://wa.me/${_waNumber(phone)}'),
        icon: const Icon(Icons.chat, size: 18),
        label: const Text('WhatsApp'),
      ),
    ],
  );
}

String _when(dynamic ts) => ts is Timestamp ? shortDate(ts.toDate()) : 'Just now';

class _AdminOrderCard extends StatelessWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  const _AdminOrderCard(this.doc);

  @override
  Widget build(BuildContext context) {
    final o = doc.data();
    final items = (o['items'] as List? ?? []).cast<Map>();
    final status = orderStatuses.contains(o['status']) ? o['status'] as String : 'New';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _box(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('#${o['number']}',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              DropdownButton<String>(
                value: status,
                underline: const SizedBox.shrink(),
                items: [
                  for (final s in orderStatuses)
                    DropdownMenuItem(value: s, child: Text(s)),
                ],
                onChanged: (v) async {
                  if (v == null) return;
                  try {
                    await doc.reference.update({'status': v});
                  } catch (_) {
                    if (context.mounted) showMsg(context, 'Could not update the status.');
                  }
                },
              ),
            ],
          ),
          Text(_when(o['createdAt']), style: const TextStyle(color: Colors.black54)),
          const SizedBox(height: 8),
          Text('${o['name'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w600)),
          Text('${o['phone'] ?? ''}'),
          Text('${o['address'] ?? ''}'),
          _contactRow(context, '${o['phone'] ?? ''}'),
          const Divider(),
          for (final it in items) Text('${it['name']}  x${it['qty']}  (${it['price']} EGP)'),
          const Divider(),
          Text('Subtotal: ${o['subtotal']}  |  Discount: ${o['discount']}  |  Shipping: ${o['shipping']}'),
          Text('Total: ${o['total']} EGP',
              style: const TextStyle(fontWeight: FontWeight.bold)),
          Text('${o['payment']}${o['express'] == true ? '  (Express)' : ''}',
              style: const TextStyle(color: Colors.black54)),
          Text('${o['email'] ?? ''}', style: const TextStyle(color: Colors.black54)),
        ],
      ),
    );
  }
}

class _AdminMessageCard extends StatelessWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  const _AdminMessageCard(this.doc);

  @override
  Widget build(BuildContext context) {
    final m = doc.data();
    final done = m['status'] == 'Done';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _box(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('${m['subject']}',
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              ),
              Checkbox(
                value: done,
                activeColor: gold,
                onChanged: (v) async {
                  try {
                    await doc.reference.update({'status': v == true ? 'Done' : 'New'});
                  } catch (_) {
                    if (context.mounted) showMsg(context, 'Could not update.');
                  }
                },
              ),
              const Text('Done'),
            ],
          ),
          Text(_when(m['createdAt']), style: const TextStyle(color: Colors.black54)),
          const SizedBox(height: 6),
          Text('${m['message']}'),
          const SizedBox(height: 6),
          Text('${m['name'] ?? ''}  ${m['phone'] ?? ''}',
              style: const TextStyle(fontWeight: FontWeight.w600)),
          Text('${m['email'] ?? ''}', style: const TextStyle(color: Colors.black54)),
          _contactRow(context, '${m['phone'] ?? ''}'),
        ],
      ),
    );
  }
}
