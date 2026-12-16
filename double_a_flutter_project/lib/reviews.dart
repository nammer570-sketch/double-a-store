import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' hide Text;

import 'admin.dart' show isAdmin;
import 'core.dart';
import 'i18n.dart';

/// Customer reviews for one product (Firestore "reviews").
/// Only customers who bought the product can write a review.
class ReviewsSection extends StatefulWidget {
  final String productId;
  const ReviewsSection({super.key, required this.productId});

  @override
  State<ReviewsSection> createState() => _ReviewsSectionState();
}

class _ReviewsSectionState extends State<ReviewsSection> {
  Future<bool> _bought() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return false;
    try {
      final q = await FirebaseFirestore.instance
          .collection('orders')
          .where('uid', isEqualTo: uid)
          .get()
          .timeout(const Duration(seconds: 8));
      for (final d in q.docs) {
        final o = d.data();
        if (o['status'] == 'Cancelled') continue;
        for (final it in (o['items'] as List? ?? [])) {
          if (it is Map && it['id'] == widget.productId) return true;
        }
      }
    } catch (_) {}
    return false;
  }

  Future<void> _delete(DocumentReference<Map<String, dynamic>> ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete this review?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child:
                  const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.delete();
    } catch (_) {
      if (mounted) showMsg(context, 'Could not delete.');
    }
  }

  Future<void> _write() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final ok = await _bought();
    if (!mounted) return;
    if (!ok) {
      showMsg(context, 'Only customers who bought this product can review it.');
      return;
    }
    var rating = 5;
    final textC = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Write a review'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 1; i <= 5; i++)
                    IconButton(
                      onPressed: () => setD(() => rating = i),
                      icon: Icon(i <= rating ? Icons.star : Icons.star_border,
                          color: gold, size: 32),
                    ),
                ],
              ),
              TextField(
                controller: textC,
                maxLines: 3,
                maxLength: 500,
                decoration: InputDecoration(hintText: tr('Your review (optional)')),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: gold, foregroundColor: ink),
              onPressed: () async {
                final full = Prefs.get(pk('fullName')).trim();
                final name = full.isEmpty ? 'Customer' : full.split(' ').first;
                try {
                  await FirebaseFirestore.instance
                      .collection('reviews')
                      .doc('${widget.productId}_${user.uid}')
                      .set({
                    'productId': widget.productId,
                    'uid': user.uid,
                    'name': name,
                    'rating': rating,
                    'text': textC.text.trim(),
                    'createdAt': FieldValue.serverTimestamp(),
                  });
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (mounted) showMsg(context, 'Thanks for your review!');
                } catch (_) {
                  if (ctx.mounted) {
                    showMsg(ctx, 'Could not save your review. Try again.');
                  }
                }
              },
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('reviews')
          .where('productId', isEqualTo: widget.productId)
          .snapshots(),
      builder: (context, snap) {
        if (snap.hasError || !snap.hasData) return const SizedBox.shrink();
        final docs = snap.data!.docs.toList()
          ..sort((a, b) {
            final x = a.data()['createdAt'];
            final y = b.data()['createdAt'];
            if (x is! Timestamp) return -1;
            if (y is! Timestamp) return 1;
            return y.compareTo(x);
          });
        var sum = 0;
        for (final d in docs) {
          sum += (d.data()['rating'] as num?)?.toInt() ?? 0;
        }
        final avg = docs.isEmpty ? 0.0 : sum / docs.length;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text('Reviews',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(width: 10),
                if (docs.isNotEmpty) ...[
                  const Icon(Icons.star, color: gold, size: 20),
                  Text(' ${avg.toStringAsFixed(1)}  (${docs.length})',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ],
                const Spacer(),
                TextButton(
                    onPressed: _write, child: const Text('Write a review')),
              ],
            ),
            if (docs.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text('No reviews yet. Be the first!',
                    style: TextStyle(color: mutedC)),
              ),
            for (final d in docs.take(10))
              Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: borderC),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text('${d.data()['name'] ?? ''}',
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(width: 8),
                        for (var i = 1; i <= 5; i++)
                          Icon(
                              i <= ((d.data()['rating'] as num?)?.toInt() ?? 0)
                                  ? Icons.star
                                  : Icons.star_border,
                              color: gold,
                              size: 16),
                        const Spacer(),
                        if (isAdmin ||
                            d.data()['uid'] ==
                                FirebaseAuth.instance.currentUser?.uid)
                          InkWell(
                            onTap: () => _delete(d.reference),
                            child: const Padding(
                              padding: EdgeInsets.all(4),
                              child: Icon(Icons.delete_outline, size: 20),
                            ),
                          ),
                      ],
                    ),
                    if ('${d.data()['text'] ?? ''}'.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text('${d.data()['text']}'),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
