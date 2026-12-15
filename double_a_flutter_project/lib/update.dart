import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide Text;

import 'admin.dart';
import 'core.dart';

/// Number of this build. Raise it by 1 for every APK you give to customers,
/// then set "latest build" in Admin > App to tell old phones to update.
const appBuild = 1;

/// Wraps the home screen and shows an update message when the store asks for
/// it (Firestore document config/app).
class UpdateGate extends StatefulWidget {
  final Widget child;
  const UpdateGate({super.key, required this.child});

  @override
  State<UpdateGate> createState() => _UpdateGateState();
}

class _UpdateGateState extends State<UpdateGate> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  Future<void> _check() async {
    try {
      final d = await FirebaseFirestore.instance
          .collection('config')
          .doc('app')
          .get()
          .timeout(const Duration(seconds: 6));
      final m = d.data();
      if (m == null || !mounted) return;
      final minBuild = (m['minBuild'] as num?)?.toInt() ?? 0;
      final latest = (m['latestBuild'] as num?)?.toInt() ?? 0;
      final url = '${m['url'] ?? ''}';
      final msg = '${m['message'] ?? ''}'.trim();
      if (appBuild < minBuild) {
        await _show(msg.isEmpty ? 'Please update the app to continue.' : msg,
            url, true);
      } else if (appBuild < latest) {
        await _show(
            msg.isEmpty ? 'A new version of Double A is available.' : msg,
            url,
            false);
      }
    } catch (_) {}
  }

  Future<void> _show(String msg, String url, bool force) {
    return showDialog<void>(
      context: context,
      barrierDismissible: !force,
      builder: (ctx) => PopScope(
        canPop: !force,
        child: AlertDialog(
          title: Text(force ? 'Update required' : 'Update available'),
          content: Text(msg),
          actions: [
            if (!force)
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Later')),
            if (url.isNotEmpty)
              FilledButton(
                style: FilledButton.styleFrom(
                    backgroundColor: gold, foregroundColor: ink),
                onPressed: () => openLink(ctx, url),
                child: const Text('Update now'),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
