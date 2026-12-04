import 'package:flutter/material.dart';
import 'api.dart';
import 'auth_screen.dart';

void toast(BuildContext c, String m) =>
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

String fmtTime(DateTime d) {
  const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final ap = d.hour >= 12 ? 'PM' : 'AM';
  return '${d.day} ${m[d.month - 1]}, $h:${d.minute.toString().padLeft(2, '0')} $ap';
}

String rupee(double v) => '₹${v.toStringAsFixed(v == v.roundToDouble() ? 0 : 2)}';

Widget loading() => const Center(
    child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()));

Widget errorBox(BuildContext context, Object e, VoidCallback retry) {
  final needsLogin = e is ApiException && e.needsLogin;
  return Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(needsLogin ? Icons.lock_outline : Icons.error_outline, size: 40),
        const SizedBox(height: 8),
        Text('$e', textAlign: TextAlign.center),
        const SizedBox(height: 12),
        if (needsLogin)
          FilledButton(
            onPressed: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => const AuthScreen()));
              retry();
            },
            child: const Text('Login'),
          )
        else
          OutlinedButton(onPressed: retry, child: const Text('Retry')),
      ]),
    ),
  );
}

/// Works with any backend wording: CANCELLED / CANCELED / EXPIRED -> cancelled,
/// CONFIRMED / PAID / SUCCESS / COMPLETED -> confirmed, anything else -> pending.
enum BState { confirmed, pending, cancelled }

BState bookingState(String status) {
  final s = status.toUpperCase();
  if (s.contains('CANCEL') || s.contains('EXPIRE')) return BState.cancelled;
  if (s.contains('CONFIRM') || s.contains('PAID') || s.contains('SUCCESS') || s.contains('COMPLETE')) {
    return BState.confirmed;
  }
  return BState.pending;
}