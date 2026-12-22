import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:google_sign_in/google_sign_in.dart';

import 'admin.dart';
import 'core.dart';
import 'fx.dart';
import 'orders.dart';
import 'sync.dart';

// Store contact details (shown on the Contact Us screen).
const contactWhatsapp = '01005506424';
const contactWhatsappIntl = '201005506424';
const contactEmail = 'Ahmednammer13@gmail.com';

// ---------------------------------------------------------------------------
// Profile
// ---------------------------------------------------------------------------

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final user = FirebaseAuth.instance.currentUser;
  late final usernameC = TextEditingController(text: user?.displayName ?? '');
  late final fullNameC = TextEditingController(text: Prefs.get(pk('fullName')));
  late final phoneC = TextEditingController(text: Prefs.get(pk('phone')));
  late final emailC = TextEditingController(text: user?.email ?? '');
  late final addressC = TextEditingController(text: Prefs.get(pk('address')));
  late final birthC = TextEditingController(text: Prefs.get(pk('birth')));
  bool busy = false;

  @override
  void dispose() {
    for (final c in [usernameC, fullNameC, phoneC, emailC, addressC, birthC]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year - 20),
      firstDate: DateTime(1940),
      lastDate: now,
    );
    if (picked != null) {
      birthC.text =
          '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
    }
  }

  Future<void> save() async {
    setState(() => busy = true);
    try {
      final name = usernameC.text.trim();
      if (name.isNotEmpty && name != user?.displayName) {
        await user?.updateDisplayName(name);
      }
      await Prefs.set(pk('fullName'), fullNameC.text.trim());
      await Prefs.set(pk('phone'), phoneC.text.trim());
      await Prefs.set(pk('address'), addressC.text.trim());
      await Prefs.set(pk('birth'), birthC.text.trim());
      if (mounted) showMsg(context, 'Changes saved');
    } catch (e) {
      if (mounted) showMsg(context, authMessage(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageShell(
      title: '',
      navIndex: 2,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 20),
        children: [
          Center(
            child: Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                boxShadow: const [
                  BoxShadow(
                      color: Colors.black26,
                      blurRadius: 8,
                      offset: Offset(0, 3)),
                ],
              ),
              child: const Icon(Icons.account_circle, size: 70),
            ),
          ),
          const SizedBox(height: 20),
          LightField(
              hint: 'Username',
              controller: usernameC,
              icon: Icons.account_circle_outlined),
          const SizedBox(height: 14),
          LightField(
              hint: 'Full name',
              controller: fullNameC,
              icon: Icons.account_circle_outlined),
          const SizedBox(height: 14),
          LightField(
              hint: 'Phone Number',
              controller: phoneC,
              keyboard: TextInputType.phone,
              icon: Icons.phone),
          const SizedBox(height: 14),
          LightField(
              hint: 'Email', controller: emailC, readOnly: true, icon: Icons.email),
          const SizedBox(height: 14),
          LightField(
              hint: 'Address',
              controller: addressC,
              icon: Icons.contact_mail_outlined),
          const SizedBox(height: 14),
          LightField(
            hint: 'Birth Date',
            controller: birthC,
            readOnly: true,
            icon: Icons.calendar_month,
            onTap: pickDate,
          ),
          const SizedBox(height: 24),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.dark_mode_outlined),
            title: const Text('Dark mode'),
            value: settings.dark,
            onChanged: (v) => settings.setDark(v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.volume_up_outlined),
            title: const Text('Sound effects'),
            value: Sfx.enabled,
            onChanged: (v) async {
              await Sfx.setEnabled(v);
              if (mounted) setState(() {});
            },
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.language),
            title: const Text('العربية (Arabic)'),
            value: settings.ar,
            onChanged: (v) => settings.setArabic(v),
          ),
          const SizedBox(height: 8),
          GoldButton(label: 'Confirm Changes', onPressed: save, busy: busy),
          const SizedBox(height: 12),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: textC,
              minimumSize: const Size.fromHeight(50),
              shape: const StadiumBorder(),
              side: BorderSide(color: textC),
            ),
            onPressed: () => logout(context),
            child: const Text('Log out',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => _deleteAccount(context),
            child: const Text('Delete my account',
                style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

Future<void> _deleteAccount(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: const Text('Delete your account?'),
      content: const Text(
          'Your login and profile will be removed and cannot be recovered. '
          'Past orders stay with the store only for delivery and accounting.'),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel')),
        TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red))),
      ],
    ),
  );
  if (ok != true) return;
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return;
  final nav = Navigator.of(context);
  final uid = user.uid;
  const relogin =
      'For your safety, log out, log in again, then delete your account right away.';
  final last = user.metadata.lastSignInTime;
  if (last == null || DateTime.now().difference(last).inMinutes > 4) {
    if (context.mounted) showMsg(context, relogin);
    return;
  }
  CloudSync.stop();
  try {
    // Remove the customer's own data first (profile, cart, favourites, reviews).
    final db = FirebaseFirestore.instance;
    await db.collection('users').doc(uid).delete();
    final mine =
        await db.collection('reviews').where('uid', isEqualTo: uid).get();
    for (final d in mine.docs) {
      await d.reference.delete();
    }
  } catch (_) {}
  try {
    await user.delete();
  } on FirebaseAuthException catch (e) {
    CloudSync.start(uid);
    if (!context.mounted) return;
    showMsg(
        context,
        e.code == 'requires-recent-login'
            ? relogin
            : 'Could not delete the account. Try again later.');
    return;
  } catch (_) {
    CloudSync.start(uid);
    if (context.mounted) showMsg(context, 'Could not delete the account.');
    return;
  }
  await Prefs.clearUser(uid);
  nav.popUntil((r) => r.isFirst);
  CloudSync.stop();
  app.reset();
  try {
    await GoogleSignIn().signOut();
  } catch (_) {}
  await FirebaseAuth.instance.signOut();
}

// ---------------------------------------------------------------------------
// Help and FAQ
// ---------------------------------------------------------------------------

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  static const faq = [
    ['How do I place an order?',
        'Add products to your cart, press Checkout, enter your address and confirm. Payment is cash on delivery.'],
    ['How much is shipping?',
        'From EGP 60 to EGP 100 depending on your governorate. Orders above EGP 2,500 ship free.'],
    ['How long does delivery take?',
        '1 to 2 business days in Cairo and Giza, 2 to 3 in Alexandria and the Delta, and 3 to 5 in Upper Egypt and the Red Sea.'],
    ['Can I cancel my order?',
        'Yes, from My Orders while it is still New. After that, please contact us on WhatsApp.'],
    ['Can I return a product?',
        'Unopened products can be returned. The details are in the Return Policy.'],
    ['How do I use a promo code?',
        'Type the code in the Promo Code box in your cart or at checkout, then press Apply.'],
    ['How do I delete my account?',
        'Open Profile and press Delete my account.'],
    ['How can I contact the store?',
        'Open Contact Us, or message us on WhatsApp or by email.'],
  ];

  @override
  Widget build(BuildContext context) {
    return PageShell(
      title: 'Help & FAQ',
      centerTitle: true,
      bell: false,
      showNav: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        children: [
          _policyBox(title: 'About Double A', children: const [
            Text('Double A Store sells gym gear and supplements and delivers across Egypt.'),
          ]),
          for (final q in faq)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderC),
              ),
              child: Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  title: Text(q[0],
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [Text(q[1])],
                ),
              ),
            ),
          const SizedBox(height: 6),
          GoldButton(
            label: 'Contact Us',
            height: 52,
            fontSize: 19,
            onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ContactScreen())),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Privacy policy and terms
// ---------------------------------------------------------------------------

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PageShell(
      title: 'Privacy Policy',
      centerTitle: true,
      bell: false,
      showNav: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        children: [
          _policyBox(title: 'What we collect', children: const [
            Text('Your email, name, phone number and delivery address, the '
                'orders you place, and the messages you send us.'),
          ]),
          _policyBox(title: 'Why we use it', children: const [
            Text('Only to create your account, prepare and deliver your orders, '
                'show your order status and answer your messages.'),
          ]),
          _policyBox(title: 'Where it is kept', children: const [
            Text('In Google Firebase (secure cloud storage). We do not sell '
                'your data and we do not share it with advertisers. Your phone '
                'number and address are seen only by the store and the '
                'delivery company.'),
          ]),
          _policyBox(title: 'Your choices', children: [
            const Text('You can edit your details in Profile at any time. You '
                'can delete your account from Profile, Delete my account. '
                'Questions? Write to us:'),
            const SizedBox(height: 6),
            const Text(contactEmail,
                style: TextStyle(fontWeight: FontWeight.bold)),
          ]),
        ],
      ),
    );
  }
}

class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PageShell(
      title: 'Terms of Use',
      centerTitle: true,
      bell: false,
      showNav: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        children: [
          _policyBox(title: 'Orders', children: const [
            Text('An order is confirmed when the store accepts it. You can '
                'cancel it from My Orders while it is still New.'),
          ]),
          _policyBox(title: 'Prices and stock', children: const [
            Text('Prices are in Egyptian pounds. A product may sell out; in '
                'that case we will contact you or cancel that item.'),
          ]),
          _policyBox(title: 'Payment and delivery', children: const [
            Text('Payment is cash on delivery. Delivery fees and times follow '
                'the Shipping Policy. Returns and exchanges follow the Return '
                'and Exchange Policies.'),
          ]),
          _policyBox(title: 'Your account', children: const [
            Text('Keep your login private. Give correct phone and address '
                'details so we can deliver.'),
          ]),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Notifications
// ---------------------------------------------------------------------------

class _Notice {
  final IconData icon;
  final String title, body, time, category;
  const _Notice(this.icon, this.title, this.body, this.time, this.category);
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  static const filters = ['All', 'Orders', 'Offers', 'Updates'];
  static const notices = [
    _Notice(Icons.percent, 'Promo code GYM25',
        'Use code GYM25 in your cart to get 25% off.', 'Offer', 'Offers'),
    _Notice(Icons.arrow_forward, 'Free shipping',
        'Free shipping on orders above EGP 2,500.', 'Info', 'Offers'),
    _Notice(Icons.star, 'Welcome to Double A',
        'Browse supplements and gym gear, and add your favourites.', 'New', 'Updates'),
  ];

  String filter = 'All';
  bool allRead = false;

  /// Notifications the customer deleted (saved on this phone).
  late final Set<String> dismissed = () {
    try {
      final raw = Prefs.get(pk('dismissedNotices'));
      if (raw.isEmpty) return <String>{};
      return {for (final e in (jsonDecode(raw) as List)) '$e'};
    } catch (_) {
      return <String>{};
    }
  }();

  static String _key(_Notice n) => '${n.category}|${n.title}';

  void _dismiss(List<_Notice> list) {
    setState(() {
      for (final n in list) {
        dismissed.add(_key(n));
      }
    });
    Prefs.set(pk('dismissedNotices'), jsonEncode(dismissed.toList()));
  }

  static _Notice _orderNotice(Map<String, dynamic> o) {
    final status = '${o['status'] ?? 'New'}';
    final ts = o['createdAt'];
    final when = ts is Timestamp ? shortDate(ts.toDate()) : 'Now';
    final n = '#${o['number']}';
    switch (status) {
      case 'Confirmed':
        return _Notice(Icons.thumb_up_alt_outlined, 'Order $n confirmed',
            'We confirmed your order and are preparing it.', when, 'Orders');
      case 'Shipped':
        return _Notice(Icons.local_shipping_outlined, 'Order $n is on its way',
            'Your order has been shipped. Total ${o['total']} EGP.', when, 'Orders');
      case 'Delivered':
        return _Notice(Icons.check_circle_outline, 'Order $n delivered',
            'Enjoy your products! Thank you for shopping with Double A.', when, 'Orders');
      case 'Cancelled':
        return _Notice(Icons.cancel_outlined, 'Order $n cancelled',
            'This order was cancelled. Contact us if you have questions.', when, 'Orders');
      default:
        return _Notice(Icons.receipt_long, 'Order $n received',
            'We received your order. Total ${o['total']} EGP.', when, 'Orders');
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return _page(context, const []);
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('orders')
          .where('uid', isEqualTo: uid)
          .snapshots(),
      builder: (context, snap) {
        final docs = snap.data?.docs.toList() ?? [];
        docs.sort((a, b) {
          final x = a.data()['createdAt'];
          final y = b.data()['createdAt'];
          if (x is! Timestamp) return -1;
          if (y is! Timestamp) return 1;
          return y.compareTo(x);
        });
        return _page(context, [for (final d in docs) _orderNotice(d.data())]);
      },
    );
  }

  Widget _page(BuildContext context, List<_Notice> orderNotices) {
    final all = [...orderNotices, ...notices]
        .where((n) => !dismissed.contains(_key(n)))
        .toList();
    final shown =
        all.where((n) => filter == 'All' || n.category == filter).toList();
    return PageShell(
      title: 'Notification',
      centerTitle: true,
      bell: false,
      showNav: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(
                  onPressed: shown.isEmpty ? null : () => _dismiss(shown),
                  child: const Text('Clear all',
                      style: TextStyle(
                          color: Colors.red, fontWeight: FontWeight.bold)),
                ),
                TextButton(
                  onPressed: () => setState(() => allRead = true),
                  child: const Text('Mark all read',
                      style: TextStyle(
                          color: Color(0xFFE08A00),
                          fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                for (final f in filters)
                  Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: ChoiceChip(
                      label: Text(f),
                      selected: filter == f,
                      showCheckmark: false,
                      selectedColor: btnC,
                      labelStyle: TextStyle(
                          color: filter == f ? Colors.white : textC,
                          fontWeight: FontWeight.bold),
                      onSelected: (_) => setState(() => filter = f),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: shown.isEmpty
                ? const EmptyState('No notifications.')
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: shown.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final n = shown[i];
                      return Dismissible(
                        key: ValueKey(_key(n)),
                        onDismissed: (_) => _dismiss([n]),
                        background: Container(
                          alignment: Alignment.centerLeft,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          decoration: BoxDecoration(
                            color: Colors.red,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: const Icon(Icons.delete_outline,
                              color: Colors.white),
                        ),
                        secondaryBackground: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          decoration: BoxDecoration(
                            color: Colors.red,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: const Icon(Icons.delete_outline,
                              color: Colors.white),
                        ),
                        child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                              color: allRead
                                  ? const Color(0xFFD9D9D9)
                                  : mutedC),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: gold,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(n.icon, color: ink),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(n.title,
                                            style: const TextStyle(
                                                fontSize: 17,
                                                fontWeight: FontWeight.bold)),
                                      ),
                                      Text(n.time,
                                          style:
                                              const TextStyle(fontSize: 12)),
                                      const SizedBox(width: 6),
                                      InkWell(
                                        onTap: () => _dismiss([n]),
                                        child: Icon(Icons.close,
                                            size: 18, color: mutedC),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(n.body,
                                      style: const TextStyle(fontSize: 13)),
                                ],
                              ),
                            ),
                          ],
                        ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Payment methods
// ---------------------------------------------------------------------------

class PaymentMethodsScreen extends StatelessWidget {
  const PaymentMethodsScreen({super.key});

  Widget _row(String tag, String title, String sub, {bool selected = false}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: selected ? gold : borderC,
            width: selected ? 2 : 1),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: fillC,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(tag,
                style: const TextStyle(
                    fontWeight: FontWeight.w900, fontSize: 12)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.bold)),
                Text(sub, style: const TextStyle(fontSize: 12)),
              ],
            ),
          ),
          if (selected) const Icon(Icons.check_circle, color: gold),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PageShell(
      title: 'Payment Methods',
      centerTitle: true,
      bell: false,
      showNav: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        children: [
          const Text('Available now :',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          _row('COD', 'Cash on Delivery', 'Pay when your order arrives',
              selected: true),
          const SizedBox(height: 8),
          const Text('Coming soon :',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          _row('VISA', 'Credit / Debit Card', 'Online card payment'),
          _row('IPN', 'InstaPay', 'Instant bank transfer'),
          _row('WAL', 'Mobile Wallets', 'Vodafone Cash, Orange, Etisalat, WE'),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Policies
// ---------------------------------------------------------------------------

Widget _policyBox({
  String? title,
  Widget? header,
  List<Widget> children = const [],
  Color? color,
}) {
  return Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: borderC),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (header != null) header,
        if (title != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(title,
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          ),
        ...children,
      ],
    ),
  );
}

Widget _bullet(String text, {String mark = '•'}) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 22, child: Text(mark)),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );

Widget _dotted(String left, String right) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(child: Text(left, style: const TextStyle(fontSize: 13))),
          Text(right,
              style:
                  const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
        ],
      ),
    );

class ReturnPolicyScreen extends StatelessWidget {
  const ReturnPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PageShell(
      title: 'Return Policy',
      centerTitle: true,
      bell: false,
      showNav: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        children: [
          _policyBox(
            header: Center(
              child: Column(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                        color: gold, borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.replay, color: Colors.white),
                  ),
                  const SizedBox(height: 8),
                  const Text('Easy 14-Day Returns',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const Text('Refund on eligible items across Egypt',
                      style: TextStyle(fontSize: 12)),
                ],
              ),
            ),
          ),
          _policyBox(title: 'Eligibility', children: [
            _bullet('Items must be unused, unwashed, and in original packaging.'),
            _bullet('Original tags, seals, and labels must remain intact.'),
            _bullet('Supplements must be factory-sealed and unopened.'),
          ]),
          _policyBox(title: 'Non-Returnable Items', children: [
            _bullet('Opened supplements or nutritional products.'),
            _bullet('Hygiene items (shakers, straps, chalk, mouthguards).'),
          ]),
          _policyBox(title: 'How to Return', children: [
            _bullet('Go to My Orders in your profile.', mark: '1.'),
            _bullet('Select Request Return and choose the items.', mark: '2.'),
            _bullet('Courier picks up the item within 2-3 business days.',
                mark: '3.'),
          ]),
          const SizedBox(height: 6),
          GoldButton(
            label: 'Request a Return',
            height: 52,
            fontSize: 19,
            onPressed: () => showMsg(context,
                'Return requests are not available in the app yet. Please contact us.'),
          ),
        ],
      ),
    );
  }
}

class ExchangePolicyScreen extends StatelessWidget {
  const ExchangePolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PageShell(
      title: 'Exchange Policy',
      centerTitle: true,
      bell: false,
      showNav: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        children: [
          _policyBox(
            header: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                      color: gold, borderRadius: BorderRadius.circular(10)),
                  child: const Text('14-DAY WINDOW',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold)),
                ),
                const SizedBox(height: 8),
                const Text('Hassle-Free Size & Item Exchange',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const Text('Swap sizes or gear smoothly from your doorstep.',
                    style: TextStyle(fontSize: 12)),
              ],
            ),
          ),
          _policyBox(title: 'Exchange Conditions', children: [
            _bullet('Request within 14 days of delivery.'),
            _bullet('Apparel and gear must be unworn with original tags.'),
            _bullet('Sealed items must remain intact.'),
          ]),
          _policyBox(title: 'How It Works', children: [
            _bullet('Select your order and pick the new size or product.',
                mark: '1.'),
            _bullet('Courier delivers the replacement item.', mark: '2.'),
            _bullet('Hand over the previous item at delivery.', mark: '3.'),
          ]),
          _policyBox(title: 'Exchange Fees', children: [
            const Text(
                'First exchange is FREE. Subsequent exchanges incur a flat EGP 40 handling fee.',
                style: TextStyle(fontSize: 13)),
          ]),
          const SizedBox(height: 6),
          GoldButton(
            label: 'Start an Exchange',
            height: 52,
            fontSize: 19,
            onPressed: () => showMsg(context,
                'Exchange requests are not available in the app yet. Please contact us.'),
          ),
        ],
      ),
    );
  }
}

class ShippingPolicyScreen extends StatelessWidget {
  const ShippingPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PageShell(
      title: 'Shipping Policy',
      centerTitle: true,
      bell: false,
      showNav: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        children: [
          _policyBox(
            color: noteBgC,
            children: [
              Text('FREE shipping on orders above EGP 2,500 nationwide!',
                  style: TextStyle(
                      color: noteTextC, fontWeight: FontWeight.w600)),
            ],
          ),
          _policyBox(title: 'Estimated Delivery Times', children: [
            _dotted('Cairo & Giza', '1 - 2 Business Days'),
            _dotted('Alexandria & Delta', '2 - 3 Business Days'),
            _dotted('Upper Egypt & Red Sea', '3 - 5 Business Days'),
          ]),
          _policyBox(title: 'Shipping Rates', children: [
            _dotted('Cairo & Giza', 'EGP 60'),
            _dotted('Alexandria, Delta & Canal', 'EGP 80'),
            _dotted('Upper Egypt, Red Sea, Sinai & Matrouh', 'EGP 100'),
            _dotted('Orders >= EGP $freeShippingFrom', 'FREE'),
            _dotted('Express (Cairo, Giza, Alexandria)', 'EGP $expressShippingFee'),
          ]),
          _policyBox(title: 'Order Tracking & Guidelines', children: [
            _dotted('Delivery Days', 'Sun - Thu'),
          ]),
          const SizedBox(height: 6),
          GoldButton(
            label: 'Continue Shopping',
            height: 52,
            fontSize: 19,
            onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Contact
// ---------------------------------------------------------------------------

class ContactScreen extends StatefulWidget {
  const ContactScreen({super.key});

  @override
  State<ContactScreen> createState() => _ContactScreenState();
}

class _ContactScreenState extends State<ContactScreen> {
  final subjectC = TextEditingController();
  final messageC = TextEditingController();
  bool sending = false;

  @override
  void dispose() {
    subjectC.dispose();
    messageC.dispose();
    super.dispose();
  }

  Widget _tile(String title, String sub, VoidCallback onTap) => Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderC),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 2),
              Text(sub, style: const TextStyle(fontSize: 11)),
            ],
          ),
        ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return PageShell(
      title: 'Contact Us',
      centerTitle: true,
      bell: false,
      showNav: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        children: [
          Row(children: [
            _tile('WhatsApp', contactWhatsapp,
                () => openLink(context, 'https://wa.me/$contactWhatsappIntl')),
            const SizedBox(width: 10),
            _tile('Email Support', contactEmail,
                () => openLink(context, 'mailto:$contactEmail')),
          ]),
          const SizedBox(height: 14),
          _policyBox(title: 'Send a Message', children: [
            LightField(hint: 'Subject (e.g. Order Inquiry)', controller: subjectC),
            const SizedBox(height: 10),
            LightField(
                hint: 'Write your message here...',
                controller: messageC,
                maxLines: 6),
          ]),
          const SizedBox(height: 10),
          GoldButton(
            label: 'Send Message',
            height: 52,
            fontSize: 19,
            busy: sending,
            onPressed: () async {
              final subject = subjectC.text.trim();
              final message = messageC.text.trim();
              if (subject.isEmpty || message.isEmpty) {
                showMsg(context, 'Please write a subject and a message.');
                return;
              }
              setState(() => sending = true);
              final error = await sendContactMessage(subject, message);
              if (!mounted) return;
              setState(() => sending = false);
              if (error != null) {
                showMsg(context, error);
                return;
              }
              subjectC.clear();
              messageC.clear();
              showMsg(context, 'Message sent. We will contact you soon.');
            },
          ),
        ],
      ),
    );
  }
}
