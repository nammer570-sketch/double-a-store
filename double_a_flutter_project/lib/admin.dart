import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:url_launcher/url_launcher.dart';

import 'catalog.dart';
import 'core.dart';
import 'search.dart' show allCategories;
import 'update.dart' show appBuild;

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
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
              children: [
                ChoiceChip(
                  label: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: FirebaseFirestore.instance
                        .collection('orders')
                        .where('status', isEqualTo: 'New')
                        .snapshots(),
                    builder: (_, snap) {
                      final n = snap.data?.docs.length ?? 0;
                      return Text(n > 0 ? 'Orders ($n new)' : 'Orders');
                    },
                  ),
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
                const SizedBox(width: 10),
                ChoiceChip(
                  label: const Text('Products'),
                  selected: tab == 2,
                  selectedColor: gold,
                  onSelected: (_) => setState(() => tab = 2),
                ),
                const SizedBox(width: 10),
                ChoiceChip(
                  label: const Text('Promos'),
                  selected: tab == 3,
                  selectedColor: gold,
                  onSelected: (_) => setState(() => tab = 3),
                ),
                const SizedBox(width: 10),
                ChoiceChip(
                  label: const Text('Errors'),
                  selected: tab == 4,
                  selectedColor: gold,
                  onSelected: (_) => setState(() => tab = 4),
                ),
                const SizedBox(width: 10),
                ChoiceChip(
                  label: const Text('App'),
                  selected: tab == 5,
                  selectedColor: gold,
                  onSelected: (_) => setState(() => tab = 5),
                ),
                const SizedBox(width: 10),
                ChoiceChip(
                  label: const Text('Reports'),
                  selected: tab == 6,
                  selectedColor: gold,
                  onSelected: (_) => setState(() => tab = 6),
                ),
              ],
            ),
            ),
          ),
          Expanded(
              child: tab == 0
                  ? const _OrdersTab()
                  : tab == 1
                      ? const _AdminList('messages')
                      : tab == 2
                          ? const _ProductsTab()
                          : tab == 3
                              ? const _PromosTab()
                              : tab == 4
                                  ? const _ErrorsTab()
                                  : tab == 5
                                      ? const _AppTab()
                                      : const _ReportsTab()),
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
      border: Border.all(color: borderC),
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

String _customerMessage(Map<String, dynamic> o, String kind) {
  final name = '${o['name'] ?? ''}'.trim();
  final hello = name.isEmpty ? 'مرحباً' : 'مرحباً $name';
  final n = '${o['number']}';
  switch (kind) {
    case 'confirmed':
      return '$hello، تم تأكيد طلبك رقم $n من Double A بإجمالي ${o['total']} ج.م وجاري تجهيزه. شكراً لثقتك 🙏';
    case 'shipped':
      final t = '${o['tracking'] ?? ''}'.trim();
      return '$hello، تم شحن طلبك رقم $n وهو في الطريق إليك.${t.isEmpty ? '' : ' رقم التتبع: $t.'} سيتواصل معك المندوب قريباً.';
    default:
      return '$hello، تم تسليم طلبك رقم $n. نتمنى أن ينال إعجابك، ولا تنسَ تقييم المنتجات من داخل التطبيق ⭐';
  }
}

class _AdminOrderCard extends StatelessWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  const _AdminOrderCard(this.doc);

  Future<void> _editTracking(BuildContext context) async {
    final c = TextEditingController(text: '${doc.data()['tracking'] ?? ''}');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tracking number'),
        content: TextField(
          controller: c,
          decoration: const InputDecoration(
              hintText: 'From the shipping company (leave empty to remove)'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: gold, foregroundColor: ink),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await doc.reference.update({'tracking': c.text.trim()});
    } catch (_) {
      if (context.mounted) showMsg(context, 'Could not save.');
    }
  }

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
          if ('${o['notes'] ?? ''}'.isNotEmpty)
            Text('Note: ${o['notes']}',
                style: const TextStyle(fontStyle: FontStyle.italic)),
          _contactRow(context, '${o['phone'] ?? ''}'),
          Row(
            children: [
              PopupMenuButton<String>(
                tooltip: 'Message the customer on WhatsApp',
                onSelected: (k) => openLink(
                    context,
                    'https://wa.me/${_waNumber('${o['phone'] ?? ''}')}?text=${Uri.encodeComponent(_customerMessage(o, k))}'),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'confirmed', child: Text('Order confirmed')),
                  PopupMenuItem(value: 'shipped', child: Text('Order shipped')),
                  PopupMenuItem(value: 'delivered', child: Text('Order delivered')),
                ],
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  child: Row(
                    children: [
                      Icon(Icons.send, size: 18),
                      SizedBox(width: 6),
                      Text('Message customer'),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TextButton.icon(
                onPressed: () => _editTracking(context),
                icon: const Icon(Icons.local_shipping_outlined, size: 18),
                label: Text(
                    '${o['tracking'] ?? ''}'.isEmpty ? 'Tracking no.' : 'Tracking: ${o['tracking']}'),
              ),
            ],
          ),
          const Divider(),
          for (final it in items) Text('${it['name']}  x${it['qty']}  (${it['price']} EGP)'),
          const Divider(),
          Text('Subtotal: ${o['subtotal']}  |  Discount: ${o['discount']}${o['promo'] == null ? '' : ' (${o['promo']})'}  |  Shipping: ${o['shipping']}'),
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
              IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(
                      title: const Text('Delete this message?'),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(c, false),
                            child: const Text('Cancel')),
                        TextButton(
                            onPressed: () => Navigator.pop(c, true),
                            child: const Text('Delete',
                                style: TextStyle(color: Colors.red))),
                      ],
                    ),
                  );
                  if (ok != true) return;
                  try {
                    await doc.reference.delete();
                  } catch (_) {
                    if (context.mounted) {
                      showMsg(context,
                          'Could not delete. Update the Firestore rules.');
                    }
                  }
                },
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


class _ProductsTab extends StatefulWidget {
  const _ProductsTab();

  @override
  State<_ProductsTab> createState() => _ProductsTabState();
}

class _ProductsTabState extends State<_ProductsTab> {
  String query = '';
  String stockFilter = 'All';
  bool busy = false;

  Future<void> _seed() async {
    setState(() => busy = true);
    try {
      await Catalog.seedBuiltIn();
      if (mounted) showMsg(context, 'Catalog loaded into the database.');
    } catch (_) {
      if (mounted) {
        showMsg(context,
            'Could not save. Check that the Firestore rules include "products".');
      }
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> _set(Product p, Map<String, dynamic> change) async {
    try {
      await Catalog.collection.doc(p.id).update(change);
    } catch (_) {
      if (mounted) showMsg(context, 'Could not save the change.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: Catalog.collection.snapshots(),
      builder: (context, snap) {
        if (snap.hasError) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'No permission to read products. Add the "products" rule in Firestore Rules, then reopen this screen.',
              textAlign: TextAlign.center,
            ),
          );
        }
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final items = <Product>[
          for (final d in snap.data!.docs) Product.fromMap(d.id, d.data()),
        ]..sort((a, b) => a.sort.compareTo(b.sort));
        final q = query.trim().toLowerCase();
        bool isLow(Product p) => p.stock != null && p.stock! > 0 && p.stock! <= 5;
        final lowCount = items.where(isLow).length;
        final soldCount = items.where((p) => !p.available).length;
        var shown = q.isEmpty
            ? items
            : items
                .where((p) =>
                    p.name.toLowerCase().contains(q) ||
                    p.category.toLowerCase().contains(q))
                .toList();
        if (stockFilter == 'Low stock') shown = shown.where(isLow).toList();
        if (stockFilter == 'Sold out') {
          shown = shown.where((p) => !p.available).toList();
        }
        final nextSort =
            items.isEmpty ? 0 : items.map((p) => p.sort).reduce((a, b) => a > b ? a : b) + 1;
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      decoration: const InputDecoration(
                        hintText: 'Search products',
                        prefixIcon: Icon(Icons.search),
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (v) => setState(() => query = v),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                        backgroundColor: gold, foregroundColor: ink),
                    onPressed: () => _edit(context, null, nextSort),
                    icon: const Icon(Icons.add),
                    label: const Text('Add'),
                  ),
                  IconButton(
                    tooltip: 'Change prices together',
                    onPressed: items.isEmpty ? null : () => _bulk(context, items),
                    icon: const Icon(Icons.price_change_outlined),
                  ),
                ],
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
              child: Row(
                children: [
                  for (final f in [
                    ['All', 'All'],
                    ['Low stock', 'Low stock ($lowCount)'],
                    ['Sold out', 'Sold out ($soldCount)'],
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(f[1]),
                        selected: stockFilter == f[0],
                        selectedColor: gold,
                        onSelected: (_) => setState(() => stockFilter = f[0]),
                      ),
                    ),
                ],
              ),
            ),
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Text(
                      'The database has no products yet. The app is showing its built-in catalog (${builtInProducts.length} products). Load it once to manage it from here.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      style: FilledButton.styleFrom(
                          backgroundColor: ink, foregroundColor: Colors.white),
                      onPressed: busy ? null : _seed,
                      child: Text(busy ? 'Loading...' : 'Load built-in catalog'),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                itemCount: shown.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final p = shown[i];
                  return Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE0E0E0)),
                      color: p.active ? Colors.white : const Color(0xFFF2F2F2),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        InkWell(
                          onTap: () => _edit(context, p, p.sort),
                          child: Row(
                            children: [
                              SizedBox(
                                  width: 48,
                                  height: 48,
                                  child: ProductImage(p.image)),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(p.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold)),
                                    Text('${p.price} EGP  -  ${p.category}${p.stock == null ? '' : '  -  Stock: ${p.stock}'}',
                                        style: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.black54)),
                                  ],
                                ),
                              ),
                              const Icon(Icons.edit_outlined, size: 20),
                            ],
                          ),
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: SwitchListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: const Text('In stock',
                                    style: TextStyle(fontSize: 13)),
                                value: p.inStock,
                                onChanged: (v) => _set(p, {'inStock': v}),
                              ),
                            ),
                            Expanded(
                              child: SwitchListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: const Text('Visible',
                                    style: TextStyle(fontSize: 13)),
                                value: p.active,
                                onChanged: (v) => _set(p, {'active': v}),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _bulk(BuildContext context, List<Product> items) async {
    final cats = ['All categories', ...allCategories];
    var cat = cats.first;
    final pctC = TextEditingController();
    var sale = false;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) {
          final pct = double.tryParse(pctC.text.trim());
          final targets = items
              .where((p) => cat == cats.first || p.category == cat)
              .toList();
          return AlertDialog(
            title: const Text('Change prices together'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    value: cat,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: [
                      for (final c in cats)
                        DropdownMenuItem(value: c, child: Text(c)),
                    ],
                    onChanged: (v) => setD(() => cat = v ?? cat),
                  ),
                  TextField(
                    controller: pctC,
                    keyboardType: const TextInputType.numberWithOptions(
                        signed: true, decimal: true),
                    onChanged: (_) => setD(() {}),
                    decoration: const InputDecoration(
                        labelText: 'Percent (10 = raise 10%, -15 = lower 15%)'),
                  ),
                  if (pct != null && pct < 0)
                    CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Show the old price as a sale'),
                      value: sale,
                      onChanged: (v) => setD(() => sale = v ?? false),
                    ),
                  const SizedBox(height: 8),
                  Text(pct == null
                      ? 'Enter a percent.'
                      : '${targets.length} products will change. Prices are rounded to the nearest 5.'),
                ],
              ),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel')),
              FilledButton(
                style: FilledButton.styleFrom(
                    backgroundColor: gold, foregroundColor: ink),
                onPressed: (pct == null || pct == 0 || pct < -90 || pct > 300 || targets.isEmpty)
                    ? null
                    : () async {
                        try {
                          final batch = FirebaseFirestore.instance.batch();
                          for (final p in targets) {
                            var np = (p.price * (1 + pct / 100) / 5).round() * 5;
                            if (np < 5) np = 5;
                            batch.update(Catalog.collection.doc(p.id), {
                              'price': np,
                              if (sale && pct < 0) 'oldPrice': p.price,
                            });
                          }
                          await batch.commit();
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (mounted) showMsg(this.context, 'Prices updated.');
                        } catch (_) {
                          if (ctx.mounted) showMsg(ctx, 'Could not update prices.');
                        }
                      },
                child: const Text('Apply'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _edit(BuildContext context, Product? p, int sort) async {
    final name = TextEditingController(text: p?.name ?? '');
    final sub = TextEditingController(text: p?.subtitle ?? '');
    final price = TextEditingController(text: p == null ? '' : '${p.price}');
    final old = TextEditingController(text: p?.oldPrice?.toString() ?? '');
    final image = TextEditingController(text: p?.image ?? '');
    final extra = TextEditingController(text: (p?.images ?? const <String>[]).join('\n'));
    final desc = TextEditingController(text: p?.description ?? '');
    final stockC = TextEditingController(text: p?.stock?.toString() ?? '');
    final nameAr = TextEditingController(text: p?.nameAr ?? '');
    final descAr = TextEditingController(text: p?.descriptionAr ?? '');
    final cats = allCategories.toList();
    var cat = p?.category ?? (cats.isNotEmpty ? cats.first : '');
    if (cat.isNotEmpty && !cats.contains(cat)) cats.add(cat);
    final newCat = TextEditingController();
    var best = p?.bestSeller ?? false;
    var isNew = p?.isNew ?? false;
    var sample = p?.freeSample ?? false;
    String? error;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(p == null ? 'Add product' : 'Edit product'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                    controller: name,
                    decoration: const InputDecoration(labelText: 'Name')),
                TextField(
                    controller: sub,
                    decoration: const InputDecoration(
                        labelText: 'Size / short line (e.g. 2 kg)')),
                TextField(
                    controller: price,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'Price (EGP)')),
                TextField(
                    controller: old,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'Old price (optional, shows a discount)')),
                if (cats.isNotEmpty)
                  DropdownButtonFormField<String>(
                    value: cat.isEmpty ? null : cat,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: [
                      for (final c in cats)
                        DropdownMenuItem(value: c, child: Text(c)),
                    ],
                    onChanged: (v) => setD(() => cat = v ?? cat),
                  ),
                TextField(
                    controller: newCat,
                    decoration: const InputDecoration(
                        labelText: 'Or type a new category (optional)')),
                TextField(
                    controller: image,
                    decoration: const InputDecoration(
                        labelText: 'Image link (https://...)')),
                TextField(
                    controller: extra,
                    maxLines: 4,
                    decoration: const InputDecoration(
                        labelText: 'More photos (one link per line)')),
                TextField(
                    controller: desc,
                    maxLines: 4,
                    decoration:
                        const InputDecoration(labelText: 'Description')),
                TextField(
                    controller: stockC,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'Stock (pieces left, empty = not counted)')),
                TextField(
                    controller: nameAr,
                    textDirection: TextDirection.rtl,
                    decoration:
                        const InputDecoration(labelText: 'Arabic name (optional)')),
                TextField(
                    controller: descAr,
                    maxLines: 3,
                    textDirection: TextDirection.rtl,
                    decoration: const InputDecoration(
                        labelText: 'Arabic description (optional)')),
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Best seller'),
                  value: best,
                  onChanged: (v) => setD(() => best = v ?? false),
                ),
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('New arrival'),
                  value: isNew,
                  onChanged: (v) => setD(() => isNew = v ?? false),
                ),
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Free sample'),
                  value: sample,
                  onChanged: (v) => setD(() => sample = v ?? false),
                ),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(error!,
                        style: const TextStyle(color: Colors.red)),
                  ),
              ],
            ),
          ),
          actions: [
            if (p != null)
              TextButton(
                onPressed: () async {
                  try {
                    final id = 'p${DateTime.now().millisecondsSinceEpoch}';
                    await Catalog.collection.doc(id).set({
                      ...p.toMap(),
                      'name': '${p.name} (copy)',
                      'active': false,
                    });
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (mounted) {
                      showMsg(this.context,
                          'Copy created. It is hidden until you turn on Visible.');
                    }
                  } catch (_) {}
                },
                child: const Text('Duplicate'),
              ),
            if (p != null)
              TextButton(
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: ctx,
                    builder: (c) => AlertDialog(
                      title: const Text('Delete this product?'),
                      content: const Text(
                          'It disappears for customers. To hide it for a while, use the Visible switch instead.'),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(c, false),
                            child: const Text('Cancel')),
                        TextButton(
                            onPressed: () => Navigator.pop(c, true),
                            child: const Text('Delete')),
                      ],
                    ),
                  );
                  if (ok == true) {
                    try {
                      await Catalog.collection.doc(p.id).delete();
                    } catch (_) {}
                    if (ctx.mounted) Navigator.pop(ctx);
                  }
                },
                child:
                    const Text('Delete', style: TextStyle(color: Colors.red)),
              ),
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: gold, foregroundColor: ink),
              onPressed: () async {
                final pr = int.tryParse(price.text.trim());
                final op = int.tryParse(old.text.trim());
                final category =
                    newCat.text.trim().isNotEmpty ? newCat.text.trim() : cat;
                if (name.text.trim().isEmpty || pr == null || pr <= 0) {
                  setD(() => error = 'Enter a name and a valid price.');
                  return;
                }
                if (category.isEmpty) {
                  setD(() => error = 'Choose a category.');
                  return;
                }
                final id = p?.id ?? 'p${DateTime.now().millisecondsSinceEpoch}';
                final data = Product(
                  id: id,
                  name: name.text.trim(),
                  subtitle: sub.text.trim(),
                  category: category,
                  image: image.text.trim(),
                  description: desc.text.trim(),
                  price: pr,
                  oldPrice: (op != null && op > pr) ? op : null,
                  freeSample: sample,
                  bestSeller: best,
                  isNew: isNew,
                  inStock: p?.inStock ?? true,
                  active: p?.active ?? true,
                  sort: sort,
                  stock: int.tryParse(stockC.text.trim()),
                  nameAr: nameAr.text.trim(),
                  descriptionAr: descAr.text.trim(),
                  images: extra.text
                      .split('\n')
                      .map((e) => e.trim())
                      .where((e) => e.startsWith('http'))
                      .toList(),
                ).toMap();
                try {
                  await Catalog.collection.doc(id).set(data);
                  if (ctx.mounted) Navigator.pop(ctx);
                } catch (_) {
                  setD(() => error = 'Could not save. Check the rules.');
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}


class _ErrorsTab extends StatelessWidget {
  const _ErrorsTab();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('errors')
          .orderBy('createdAt', descending: true)
          .limit(30)
          .snapshots(),
      builder: (context, snap) {
        if (snap.hasError) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Text('Could not load. Check the Firestore rules for "errors".',
                textAlign: TextAlign.center),
          );
        }
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snap.data!.docs;
        if (docs.isEmpty) {
          return const Center(child: Text('No app errors reported. Good!'));
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
          itemCount: docs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (_, i) {
            final e = docs[i].data();
            return InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => showDialog<void>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Error details'),
                  content: SingleChildScrollView(
                    child: SelectableText(
                      '${e['message']}\n\n${e['stack'] ?? ''}',
                      style: const TextStyle(fontSize: 11),
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Close'),
                    ),
                  ],
                ),
              ),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: _box(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_when(e['createdAt']),
                        style: const TextStyle(color: Colors.black54)),
                    Text('${e['message']}',
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    const Text('Tap for details',
                        style: TextStyle(color: Colors.black45, fontSize: 11)),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}


bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

class _OrdersTab extends StatefulWidget {
  const _OrdersTab();

  @override
  State<_OrdersTab> createState() => _OrdersTabState();
}

class _OrdersTabState extends State<_OrdersTab> {
  String status = 'All';
  String q = '';

  Widget _stat(String label, String value) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: _box(),
          child: Column(
            children: [
              Text(value,
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.bold)),
              const SizedBox(height: 2),
              Text(label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 11, color: Colors.black54)),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('orders').snapshots(),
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
        final now = DateTime.now();
        var todayCount = 0, todaySales = 0, allSales = 0;
        for (final d in docs) {
          final o = d.data();
          if (o['status'] == 'Cancelled') continue;
          final total = (o['total'] as num?)?.toInt() ?? 0;
          allSales += total;
          final ts = o['createdAt'];
          if (ts is Timestamp && _sameDay(ts.toDate(), now)) {
            todayCount++;
            todaySales += total;
          }
        }
        final query = q.trim().toLowerCase();
        final shown = docs.where((d) {
          final o = d.data();
          if (status != 'All' && (o['status'] ?? 'New') != status) return false;
          if (query.isEmpty) return true;
          return '${o['number']} ${o['name']} ${o['phone']}'
              .toLowerCase()
              .contains(query);
        }).toList();
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                children: [
                  _stat('Orders today', '$todayCount'),
                  const SizedBox(width: 8),
                  _stat('Sales today (EGP)', '$todaySales'),
                  const SizedBox(width: 8),
                  _stat('All sales (EGP)', '$allSales'),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
              child: TextField(
                decoration: const InputDecoration(
                  hintText: 'Search by order number, name or phone',
                  prefixIcon: Icon(Icons.search),
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
                onChanged: (v) => setState(() => q = v),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  for (final s in ['All', ...orderStatuses])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(s),
                        selected: status == s,
                        selectedColor: gold,
                        onSelected: (_) => setState(() => status = s),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: shown.isEmpty
                  ? const Center(child: Text('No orders match.'))
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                      itemCount: shown.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (_, i) => _AdminOrderCard(shown[i]),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _PromosTab extends StatelessWidget {
  const _PromosTab();

  CollectionReference<Map<String, dynamic>> get _col =>
      FirebaseFirestore.instance.collection('promos');

  Future<void> _add(BuildContext context) async {
    final code = TextEditingController();
    final pct = TextEditingController();
    DateTime? expires;
    String? error;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('New promo code'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: code,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(labelText: 'Code (e.g. RAMADAN20)')),
              TextField(
                  controller: pct,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Discount percent (1-90)')),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                      child: Text(expires == null
                          ? 'No expiry date'
                          : 'Expires: ${shortDate(expires!)}')),
                  TextButton(
                    onPressed: () async {
                      final d = await showDatePicker(
                        context: ctx,
                        initialDate: DateTime.now().add(const Duration(days: 30)),
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 730)),
                      );
                      if (d != null) setD(() => expires = d);
                    },
                    child: const Text('Pick date'),
                  ),
                ],
              ),
              if (error != null)
                Text(error!, style: const TextStyle(color: Colors.red)),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: gold, foregroundColor: ink),
              onPressed: () async {
                final c = code.text.trim().toUpperCase();
                final p = int.tryParse(pct.text.trim());
                if (c.isEmpty || c.contains('/') || p == null || p < 1 || p > 90) {
                  setD(() => error = 'Enter a code and a percent from 1 to 90.');
                  return;
                }
                try {
                  await _col.doc(c).set({
                    'percent': p,
                    'active': true,
                    if (expires != null)
                      'expiresAt': Timestamp.fromDate(DateTime(
                          expires!.year, expires!.month, expires!.day, 23, 59)),
                  });
                  if (ctx.mounted) Navigator.pop(ctx);
                } catch (_) {
                  setD(() => error = 'Could not save. Check the rules.');
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _col.snapshots(),
      builder: (context, snap) {
        if (snap.hasError) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Text('No permission. Add the "promos" rule in Firestore Rules.',
                textAlign: TextAlign.center),
          );
        }
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snap.data!.docs.toList()
          ..sort((a, b) => a.id.compareTo(b.id));
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                children: [
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                        backgroundColor: gold, foregroundColor: ink),
                    onPressed: () => _add(context),
                    icon: const Icon(Icons.add),
                    label: const Text('New code'),
                  ),
                  const SizedBox(width: 10),
                  if (docs.isEmpty)
                    OutlinedButton(
                      onPressed: () =>
                          _col.doc('GYM25').set({'percent': 25, 'active': true}),
                      child: const Text('Create GYM25 (25%)'),
                    ),
                  if (!docs.any((d) => d.id == 'BIRTHDAY')) ...[
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: () => _col
                          .doc('BIRTHDAY')
                          .set({'percent': 10, 'active': true}),
                      child: const Text('Create BIRTHDAY (10%)'),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: docs.isEmpty
                  ? const Center(
                      child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                          'No promo codes yet. Customers can not use any code until you create one.',
                          textAlign: TextAlign.center),
                    ))
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                      itemCount: docs.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, i) {
                        final d = docs[i];
                        final m = d.data();
                        final exp = m['expiresAt'];
                        final expired =
                            exp is Timestamp && exp.toDate().isBefore(DateTime.now());
                        return Container(
                          padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
                          decoration: _box(),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(d.id,
                                        style: const TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.bold)),
                                    Text(
                                        '${m['percent']}% off${exp is Timestamp ? '  -  ${expired ? 'expired' : 'until'} ${shortDate(exp.toDate())}' : ''}',
                                        style: const TextStyle(
                                            color: Colors.black54, fontSize: 12)),
                                  ],
                                ),
                              ),
                              Switch(
                                value: m['active'] != false,
                                onChanged: (v) => d.reference.update({'active': v}),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () => d.reference.delete(),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}


class _AppTab extends StatefulWidget {
  const _AppTab();

  @override
  State<_AppTab> createState() => _AppTabState();
}

class _AppTabState extends State<_AppTab> {
  final latest = TextEditingController();
  final minimum = TextEditingController();
  final message = TextEditingController();
  final url = TextEditingController();
  bool loaded = false;
  bool busy = false;

  DocumentReference<Map<String, dynamic>> get _doc =>
      FirebaseFirestore.instance.collection('config').doc('app');

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final m = (await _doc.get()).data();
      if (m != null) {
        latest.text = '${m['latestBuild'] ?? ''}';
        minimum.text = '${m['minBuild'] ?? ''}';
        message.text = '${m['message'] ?? ''}';
        url.text = '${m['url'] ?? ''}';
      }
    } catch (_) {}
    if (mounted) setState(() => loaded = true);
  }

  Future<void> _save() async {
    setState(() => busy = true);
    try {
      await _doc.set({
        'latestBuild': int.tryParse(latest.text.trim()) ?? 0,
        'minBuild': int.tryParse(minimum.text.trim()) ?? 0,
        'message': message.text.trim(),
        'url': url.text.trim(),
      });
      if (mounted) showMsg(context, 'Saved.');
    } catch (_) {
      if (mounted) showMsg(context, 'Could not save. Check the rules for "config".');
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    if (!loaded) return const Center(child: CircularProgressIndicator());
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        Text('This phone has build number $appBuild.',
            style: const TextStyle(color: Colors.black54)),
        const SizedBox(height: 8),
        const Text(
            'Phones with a lower build number than "Latest build" get an Update message. Lower than "Minimum build" must update before using the app.',
            style: TextStyle(fontSize: 13)),
        TextField(
            controller: latest,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Latest build')),
        TextField(
            controller: minimum,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Minimum build')),
        TextField(
            controller: message,
            decoration:
                const InputDecoration(labelText: 'Message (optional)')),
        TextField(
            controller: url,
            decoration: const InputDecoration(
                labelText: 'Download link of the new APK')),
        const SizedBox(height: 16),
        FilledButton(
          style: FilledButton.styleFrom(
              backgroundColor: gold, foregroundColor: ink),
          onPressed: busy ? null : _save,
          child: Text(busy ? 'Saving...' : 'Save'),
        ),
      ],
    );
  }
}


class _ReportsTab extends StatelessWidget {
  const _ReportsTab();

  Widget _stat(String label, String value) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: _box(),
          child: Column(
            children: [
              Text(value,
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.bold)),
              const SizedBox(height: 2),
              Text(label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 11, color: Colors.black54)),
            ],
          ),
        ),
      );

  Widget _title(String t) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 6),
        child: Text(t,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
      );

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('orders').snapshots(),
      builder: (context, snap) {
        if (snap.hasError) {
          return const Center(child: Text('Could not load.'));
        }
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        var orders = 0, sales = 0;
        final customers = <String>{};
        final qtyBy = <String, int>{};
        final moneyBy = <String, int>{};
        final govBy = <String, int>{};
        final now = DateTime.now();
        final days = List<int>.filled(7, 0);
        for (final d in snap.data!.docs) {
          final o = d.data();
          if (o['status'] == 'Cancelled') continue;
          orders++;
          final total = (o['total'] as num?)?.toInt() ?? 0;
          sales += total;
          customers.add('${o['uid']}');
          final gov = '${o['governorate'] ?? ''}'.trim();
          final g = gov.isEmpty ? 'Unknown' : gov;
          govBy[g] = (govBy[g] ?? 0) + 1;
          for (final it in (o['items'] as List? ?? [])) {
            if (it is! Map) continue;
            final name = '${it['name']}';
            final q = (it['qty'] as num?)?.toInt() ?? 0;
            final pr = (it['price'] as num?)?.toInt() ?? 0;
            qtyBy[name] = (qtyBy[name] ?? 0) + q;
            moneyBy[name] = (moneyBy[name] ?? 0) + q * pr;
          }
          final ts = o['createdAt'];
          if (ts is Timestamp) {
            final diff = DateTime(now.year, now.month, now.day)
                .difference(DateTime(ts.toDate().year, ts.toDate().month,
                    ts.toDate().day))
                .inDays;
            if (diff >= 0 && diff < 7) days[diff] += total;
          }
        }
        final top = qtyBy.keys.toList()
          ..sort((a, b) => qtyBy[b]!.compareTo(qtyBy[a]!));
        final govs = govBy.keys.toList()
          ..sort((a, b) => govBy[b]!.compareTo(govBy[a]!));
        final avg = orders == 0 ? 0 : (sales / orders).round();
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            Row(
              children: [
                _stat('Orders (not cancelled)', '$orders'),
                const SizedBox(width: 8),
                _stat('Customers', '${customers.length}'),
                const SizedBox(width: 8),
                _stat('Average order (EGP)', '$avg'),
              ],
            ),
            _title('Best sellers'),
            if (top.isEmpty) const Text('No sales yet.'),
            for (final name in top.take(10))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Expanded(
                        child: Text(name,
                            maxLines: 1, overflow: TextOverflow.ellipsis)),
                    Text('${qtyBy[name]} pcs  -  ${moneyBy[name]} EGP',
                        style: const TextStyle(color: Colors.black54)),
                  ],
                ),
              ),
            _title('Sales, last 7 days (EGP)'),
            for (var i = 0; i < 7; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Expanded(
                        child: Text(i == 0
                            ? 'Today'
                            : shortDate(DateTime(now.year, now.month, now.day)
                                .subtract(Duration(days: i))))),
                    Text('${days[i]}'),
                  ],
                ),
              ),
            _title('Orders by governorate'),
            for (final g in govs.take(8))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Expanded(child: Text(g)),
                    Text('${govBy[g]}'),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
