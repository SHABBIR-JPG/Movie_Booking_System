import 'package:flutter/material.dart';
import 'api.dart';
import 'auth_screen.dart';
import 'booking_screens.dart';
import 'chat_screen.dart';
import 'common.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Api.init();
  runApp(const MovieApp());
}

class MovieApp extends StatelessWidget {
  const MovieApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Movie Booking',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: Colors.deepOrange, useMaterial3: true),
    home: const HomeScreen(),
  );
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _search = TextEditingController();
  late Future<List<Movie>> _future = Api.movies();

  void _load() => setState(() {
    _future = Api.movies(search: _search.text.trim());
  });

  Future<void> _openLogin() async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const AuthScreen()));
    if (mounted) _load();
  }

  Future<void> _myBookings() async {
    if (!await requireLogin(context)) return;
    if (!mounted) return;
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const BookingsScreen()));
    if (mounted) setState(() {});
  }

  Future<void> _askAi() async {
    if (!await requireLogin(context)) return;
    if (!mounted) return;
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const ChatScreen()));
    if (mounted) setState(() {});
  }

  Future<void> _logout() async {
    await Api.logout();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Now Showing'),
      actions: [
        if (Api.token == null)
          TextButton.icon(onPressed: _openLogin, icon: const Icon(Icons.login), label: const Text('Login'))
        else
          PopupMenuButton<String>(
            icon: const Icon(Icons.account_circle),
            onSelected: (v) => v == 'bookings' ? _myBookings() : _logout(),
            itemBuilder: (_) => [
              PopupMenuItem(enabled: false, child: Text(Api.userName ?? 'Account')),
              const PopupMenuItem(value: 'bookings', child: Text('My bookings')),
              const PopupMenuItem(value: 'logout', child: Text('Logout')),
            ],
          ),
      ],
    ),
    floatingActionButton: FloatingActionButton.extended(
      icon: const Icon(Icons.smart_toy),
      label: const Text('Ask AI'),
      onPressed: _askAi,
    ),
    body: Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
        child: TextField(
          controller: _search,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _load(),
          decoration: InputDecoration(
            hintText: 'Search movies',
            prefixIcon: const Icon(Icons.search),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(28)),
            suffixIcon: IconButton(
                icon: const Icon(Icons.clear),
                onPressed: () {
                  _search.clear();
                  _load();
                }),
          ),
        ),
      ),
      Expanded(
        child: RefreshIndicator(
          onRefresh: () async {
            _load();
            await _future.catchError((_) => <Movie>[]);
          },
          child: FutureBuilder<List<Movie>>(
            future: _future,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) return loading();
              if (snap.hasError) return ListView(children: [errorBox(context, snap.error!, _load)]);
              final movies = snap.data!;
              if (movies.isEmpty) {
                return ListView(children: const [SizedBox(height: 120), Center(child: Text('No movies found'))]);
              }
              return ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: movies.length,
                itemBuilder: (_, i) => _MovieCard(movie: movies[i]),
              );
            },
          ),
        ),
      ),
    ]),
  );
}

class _MovieCard extends StatelessWidget {
  final Movie movie;

  const _MovieCard({required this.movie});

  @override
  Widget build(BuildContext context) =>
      Card(
        child: ListTile(
          contentPadding: const EdgeInsets.all(12),
          leading: movie.posterUrl != null
              ? Image.network(movie.posterUrl!, width: 50, fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const Icon(Icons.movie))
              : const CircleAvatar(child: Icon(Icons.movie)),
          title: Text(
              movie.title, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text(
              '${movie.genre} • ${movie.language} • ${movie.durationMin} min'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () =>
              Navigator.push(context,
                  MaterialPageRoute(builder: (_) => MovieScreen(movie: movie))),
        ),
      );
}