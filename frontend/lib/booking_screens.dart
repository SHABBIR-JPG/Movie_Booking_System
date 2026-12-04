import 'package:flutter/material.dart';
import 'api.dart';
import 'auth_screen.dart';
import 'common.dart';

// ---------------- Movie detail + shows ----------------
class MovieScreen extends StatefulWidget {
  final Movie movie;
  const MovieScreen({super.key, required this.movie});
  @override
  State<MovieScreen> createState() => _MovieScreenState();
}

class _MovieScreenState extends State<MovieScreen> {
  late Future<List<ShowItem>> _future = Api.shows(widget.movie.id);

  Future<void> _openSeats(ShowItem s) async {
    if (!await requireLogin(context)) return;
    if (!mounted) return;
    await Navigator.push(context, MaterialPageRoute(builder: (_) => SeatScreen(show: s)));
    if (mounted) setState(() {
      _future = Api.shows(widget.movie.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.movie;
    return Scaffold(
      appBar: AppBar(title: Text(m.title)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Wrap(spacing: 8, children: [
          Chip(label: Text(m.genre)),
          Chip(label: Text(m.language)),
          Chip(label: Text('${m.durationMin} min')),
        ]),
        const SizedBox(height: 12),
        Text(m.description, style: Theme.of(context).textTheme.bodyLarge),
        const SizedBox(height: 24),
        Text('Show times', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        FutureBuilder<List<ShowItem>>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) return loading();
            if (snap.hasError) {
              return errorBox(context, snap.error!, () => setState(() {
                _future = Api.shows(m.id);
              }));
            }
            final shows = snap.data!;
            if (shows.isEmpty) {
              return const Padding(padding: EdgeInsets.all(16), child: Text('No upcoming shows for this movie yet.'));
            }
            return Column(
              children: shows
                  .map((s) => Card(
                child: ListTile(
                  title: Text('${s.theatreName} • ${s.city}'),
                  subtitle: Text('${s.screenName} • ${fmtTime(s.showTime)}'),
                  trailing: Text(rupee(s.price), style: const TextStyle(fontWeight: FontWeight.bold)),
                  onTap: () => _openSeats(s),
                ),
              ))
                  .toList(),
            );
          },
        ),
      ]),
    );
  }
}

// ---------------- Seat selection ----------------
class SeatScreen extends StatefulWidget {
  final ShowItem show;
  const SeatScreen({super.key, required this.show});
  @override
  State<SeatScreen> createState() => _SeatScreenState();
}

class _SeatScreenState extends State<SeatScreen> {
  late Future<List<Seat>> _future = Api.seats(widget.show.id);
  final Set<int> _selected = {};
  List<Seat> _seats = [];
  bool _busy = false;

  void _reload() => setState(() {
    _selected.clear();
    _future = Api.seats(widget.show.id);
  });

  Future<void> _book() async {
    setState(() => _busy = true);
    try {
      final b = await Api.createBooking(widget.show.id, _selected.toList());
      if (!mounted) return;
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => PaymentScreen(booking: b)));
    } catch (e) {
      if (!mounted) return;
      toast(context, '$e');
      _reload();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _seat(Seat s) {
    final cs = Theme.of(context).colorScheme;
    final sel = _selected.contains(s.seatId);
    final grey = Colors.grey.shade400;
    return GestureDetector(
      onTap: s.booked
          ? null
          : () => setState(() {
        if (sel) {
          _selected.remove(s.seatId);
        } else if (_selected.length >= 10) {
          toast(context, 'You can book at most 10 seats');
        } else {
          _selected.add(s.seatId);
        }
      }),
      child: Tooltip(
        message: '${s.rowLabel}${s.seatNumber} • ${s.seatType}',
        child: Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: s.booked ? grey : (sel ? cs.primary : Colors.transparent),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: s.booked ? grey : cs.primary),
          ),
          child: Text('${s.seatNumber}',
              style: TextStyle(
                  fontSize: 12, color: sel ? cs.onPrimary : (s.booked ? Colors.grey.shade700 : cs.primary))),
        ),
      ),
    );
  }

  Widget _legend(Color fill, Color border, String label) => Row(children: [
    Container(
        width: 16,
        height: 16,
        decoration: BoxDecoration(color: fill, border: Border.all(color: border), borderRadius: BorderRadius.circular(4))),
    const SizedBox(width: 4),
    Text(label, style: const TextStyle(fontSize: 12)),
  ]);

  @override
  Widget build(BuildContext context) {
    final show = widget.show;
    final cs = Theme.of(context).colorScheme;
    final labels = _seats.where((s) => _selected.contains(s.seatId)).map((s) => '${s.rowLabel}${s.seatNumber}').toList();
    final total = show.price * _selected.length;

    return Scaffold(
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(show.movieTitle, style: const TextStyle(fontSize: 16)),
          Text('${show.theatreName} • ${fmtTime(show.showTime)}', style: const TextStyle(fontSize: 12)),
        ]),
      ),
      body: FutureBuilder<List<Seat>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) return loading();
          if (snap.hasError) return errorBox(context, snap.error!, _reload);
          _seats = snap.data!;
          final rows = <String, List<Seat>>{};
          for (final s in _seats) {
            rows.putIfAbsent(s.rowLabel, () => []).add(s);
          }
          return Column(children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                _legend(Colors.transparent, cs.primary, 'Available'),
                _legend(cs.primary, cs.primary, 'Selected'),
                _legend(Colors.grey.shade400, Colors.grey.shade400, 'Booked'),
              ]),
            ),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 32),
              height: 6,
              decoration: BoxDecoration(color: cs.primary.withOpacity(0.4), borderRadius: BorderRadius.circular(3)),
            ),
            const Padding(padding: EdgeInsets.all(4), child: Text('SCREEN', style: TextStyle(fontSize: 10))),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: rows.entries
                    .map((e) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    SizedBox(
                        width: 28,
                        child: Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(e.key, style: const TextStyle(fontWeight: FontWeight.bold)))),
                    Expanded(child: Wrap(spacing: 6, runSpacing: 6, children: e.value.map(_seat).toList())),
                  ]),
                ))
                    .toList(),
              ),
            ),
          ]);
        },
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(labels.isEmpty ? 'Select seats' : labels.join(', '), maxLines: 2, overflow: TextOverflow.ellipsis),
                if (labels.isNotEmpty)
                  Text(rupee(total), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              ]),
            ),
            FilledButton(
              onPressed: (_selected.isEmpty || _busy) ? null : _book,
              child: Text(_busy ? 'Booking…' : 'Book'),
            ),
          ]),
        ),
      ),
    );
  }
}

// ---------------- Payment ----------------
class PaymentScreen extends StatefulWidget {
  final Booking booking;
  const PaymentScreen({super.key, required this.booking});
  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  String _method = 'UPI';
  bool _busy = false;

  Future<void> _pay() async {
    setState(() => _busy = true);
    try {
      final p = await Api.pay(widget.booking.id, _method);
      if (!mounted) return;
      final failed = p.paymentStatus.toUpperCase().contains('FAIL');
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          icon: Icon(failed ? Icons.cancel : Icons.check_circle,
              color: failed ? Colors.red : Colors.green, size: 48),
          title: Text('Payment ${p.paymentStatus}'),
          content: Text('${rupee(p.amount)} via ${p.method}\nBooking status: ${p.bookingStatus}'),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).popUntil((r) => r.isFirst), child: const Text('Done'))
          ],
        ),
      );
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.booking;
    const methods = {'UPI': 'UPI', 'CARD': 'Card', 'NETBANKING': 'Net banking'};
    return Scaffold(
      appBar: AppBar(title: const Text('Payment')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(b.movieTitle, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 4),
              Text('${b.theatreName} • ${fmtTime(b.showTime)}'),
              Text('Seats: ${b.seats.join(', ')}'),
              const Divider(height: 24),
              Text('Total: ${rupee(b.totalAmount)}',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            ]),
          ),
        ),
        const SizedBox(height: 16),
        const Text('Pay with'),
        Wrap(
          spacing: 8,
          children: methods.entries
              .map((e) => ChoiceChip(
            label: Text(e.value),
            selected: _method == e.key,
            onSelected: (_) => setState(() => _method = e.key),
          ))
              .toList(),
        ),
        const SizedBox(height: 24),
        FilledButton(onPressed: _busy ? null : _pay, child: Text(_busy ? 'Processing…' : 'Pay ${rupee(b.totalAmount)}')),
        TextButton(
            onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst), child: const Text('Pay later')),
      ]),
    );
  }
}

// ---------------- My bookings ----------------
class BookingsScreen extends StatefulWidget {
  const BookingsScreen({super.key});
  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> {
  late Future<List<Booking>> _future = Api.myBookings();

  void _reload() => setState(() {
    _future = Api.myBookings();
  });

  Future<void> _cancel(Booking b) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel booking?'),
        content: Text('${b.movieTitle} • ${b.seats.join(', ')}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('No')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Yes, cancel')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Api.cancelBooking(b.id);
      if (mounted) toast(context, 'Booking cancelled');
    } catch (e) {
      if (mounted) toast(context, '$e');
    }
    if (mounted) _reload();
  }

  Future<void> _payNow(Booking b) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => PaymentScreen(booking: b)));
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('My bookings')),
    body: RefreshIndicator(
      onRefresh: () async {
        _reload();
        await _future.catchError((_) => <Booking>[]);
      },
      child: FutureBuilder<List<Booking>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) return loading();
          if (snap.hasError) return errorBox(context, snap.error!, _reload);
          final list = [...snap.data!]..sort((a, b) => b.id.compareTo(a.id));
          if (list.isEmpty) {
            return ListView(children: const [
              SizedBox(height: 120),
              Center(child: Text('No bookings yet')),
            ]);
          }
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: list.length,
            itemBuilder: (_, i) {
              final b = list[i];
              final st = bookingState(b.status);
              final cancelled = st == BState.cancelled;
              final pending = st == BState.pending;
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(
                          child: Text(b.movieTitle,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
                      Chip(
                        label: Text(b.status),
                        backgroundColor: cancelled
                            ? Colors.red.shade100
                            : (pending ? Colors.orange.shade100 : Colors.green.shade100),
                      ),
                    ]),
                    Text('${b.theatreName} • ${fmtTime(b.showTime)}'),
                    Text('Seats: ${b.seats.join(', ')}'),
                    Text('Amount: ${rupee(b.totalAmount)}'),
                    if (!cancelled)
                      Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                        if (pending) FilledButton(onPressed: () => _payNow(b), child: const Text('Pay now')),
                        const SizedBox(width: 8),
                        OutlinedButton(onPressed: () => _cancel(b), child: const Text('Cancel')),
                      ]),
                  ]),
                ),
              );
            },
          );
        },
      ),
    ),
  );
}