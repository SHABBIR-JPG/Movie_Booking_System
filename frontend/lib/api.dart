import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiException implements Exception {
  final String message;
  final bool needsLogin;
  ApiException(this.message, {this.needsLogin = false});
  @override
  String toString() => message;
}

class Movie {
  final int id, durationMin;
  final String title, description, language, genre;
  final String? posterUrl;
  Movie.fromJson(Map<String, dynamic> j)
      : id = j['id'] as int,
        title = j['title'] ?? '',
        description = j['description'] ?? '',
        language = j['language'] ?? '',
        genre = j['genre'] ?? '',
        durationMin = (j['durationMin'] ?? 0) as int,
        posterUrl = j['posterUrl'];
}

class ShowItem {
  final int id, movieId;
  final String movieTitle, theatreName, city, screenName;
  final DateTime showTime;
  final double price;
  ShowItem.fromJson(Map<String, dynamic> j)
      : id = j['id'] as int,
        movieId = j['movieId'] as int,
        movieTitle = j['movieTitle'] ?? '',
        theatreName = j['theatreName'] ?? '',
        city = j['city'] ?? '',
        screenName = j['screenName'] ?? '',
        showTime = DateTime.parse(j['showTime']),
        price = (j['price'] as num).toDouble();
}

class Seat {
  final int seatId, seatNumber;
  final String rowLabel, seatType;
  final bool booked;
  Seat.fromJson(Map<String, dynamic> j)
      : seatId = j['seatId'] as int,
        seatNumber = j['seatNumber'] as int,
        rowLabel = j['rowLabel'] ?? '',
        seatType = j['seatType'] ?? '',
        booked = j['booked'] == true;
}

class Booking {
  final int id, showId;
  final String movieTitle, theatreName, status;
  final DateTime showTime;
  final List<String> seats;
  final double totalAmount;
  Booking.fromJson(Map<String, dynamic> j)
      : id = j['id'] as int,
        showId = j['showId'] as int,
        movieTitle = j['movieTitle'] ?? '',
        theatreName = j['theatreName'] ?? '',
        status = j['status'] ?? '',
        showTime = DateTime.parse(j['showTime']),
        seats = (j['seats'] as List).map((e) => e.toString()).toList(),
        totalAmount = (j['totalAmount'] as num).toDouble();
}

class PaymentResult {
  final int paymentId, bookingId;
  final double amount;
  final String method, paymentStatus, bookingStatus;
  PaymentResult.fromJson(Map<String, dynamic> j)
      : paymentId = j['paymentId'] as int,
        bookingId = j['bookingId'] as int,
        amount = (j['amount'] as num).toDouble(),
        method = j['method'] ?? '',
        paymentStatus = j['paymentStatus'] ?? '',
        bookingStatus = j['bookingStatus'] ?? '';
}

class Api {
  /// Set this to e.g. 'http://192.168.1.5:8080' when running on a real phone.
  static String? hostOverride;

  static String get baseUrl {
    if (hostOverride != null) return hostOverride!;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8080'; // Android emulator -> your laptop
    }
    return 'http://localhost:8080'; // Windows / web / iOS simulator
  }

  static String? token;
  static String? userName;

  static Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    if (token != null) 'Authorization': 'Bearer $token',
  };

  static Future<void> init() async {
    final p = await SharedPreferences.getInstance();
    token = p.getString('token');
    userName = p.getString('name');
  }

  static Future<void> _saveAuth(Map<String, dynamic> j) async {
    token = j['token'];
    userName = j['name'];
    final p = await SharedPreferences.getInstance();
    await p.setString('token', token ?? '');
    await p.setString('name', userName ?? '');
  }

  static Future<void> logout() async {
    token = null;
    userName = null;
    final p = await SharedPreferences.getInstance();
    await p.remove('token');
    await p.remove('name');
  }

  static Future<dynamic> _send(String method, String path, {Object? body}) async {
    final uri = Uri.parse('$baseUrl$path');
    http.Response r;
    try {
      if (method == 'POST') {
        r = await http.post(uri, headers: _headers, body: jsonEncode(body)).timeout(const Duration(seconds: 30));
      } else if (method == 'DELETE') {
        r = await http.delete(uri, headers: _headers).timeout(const Duration(seconds: 30));
      } else {
        r = await http.get(uri, headers: _headers).timeout(const Duration(seconds: 30));
      }
    } catch (_) {
      throw ApiException('Cannot reach the server. Is Spring Boot running?');
    }

    if (r.statusCode >= 200 && r.statusCode < 300) {
      return r.body.isEmpty ? null : jsonDecode(r.body);
    }

    String msg = '';
    try {
      final b = jsonDecode(r.body);
      if (b is Map && b['message'] != null) msg = b['message'].toString();
    } catch (_) {}

    final isLogin = path.startsWith('/api/auth/login');
    if ((r.statusCode == 401 || r.statusCode == 403) && !isLogin) {
      final hadToken = token != null;
      await logout();
      throw ApiException(
          hadToken ? 'Session expired. Please login again.' : 'Please login to continue',
          needsLogin: true);
    }
    if (msg.isEmpty) {
      msg = switch (r.statusCode) {
        401 => 'Invalid email or password',
        429 => 'Too many requests. Please wait a minute.',
        502 => 'The AI assistant is unavailable right now',
        _ => 'Something went wrong (${r.statusCode})',
      };
    }
    throw ApiException(msg);
  }

  // ---- Auth ----
  static Future<void> login(String email, String password) async {
    final j = await _send('POST', '/api/auth/login', body: {'email': email, 'password': password});
    await _saveAuth(j);
  }

  static Future<void> register(String name, String email, String password, String phone) async {
    final j = await _send('POST', '/api/auth/register',
        body: {'name': name, 'email': email, 'password': password, 'phone': phone});
    await _saveAuth(j);
  }

  // ---- Movies & shows ----
  static Future<List<Movie>> movies({String search = ''}) async {
    final q = search.isEmpty ? '' : '?search=${Uri.encodeQueryComponent(search)}';
    final j = await _send('GET', '/api/movies$q') as List;
    return j.map((e) => Movie.fromJson(e)).toList();
  }

  static Future<List<ShowItem>> shows(int movieId) async {
    final j = await _send('GET', '/api/movies/$movieId/shows') as List;
    return j.map((e) => ShowItem.fromJson(e)).toList();
  }

  static Future<List<Seat>> seats(int showId) async {
    final j = await _send('GET', '/api/shows/$showId/seats') as List;
    return j.map((e) => Seat.fromJson(e)).toList();
  }

  // ---- Bookings & payments ----
  static Future<Booking> createBooking(int showId, List<int> seatIds) async {
    final j = await _send('POST', '/api/bookings', body: {'showId': showId, 'seatIds': seatIds});
    return Booking.fromJson(j);
  }

  static Future<List<Booking>> myBookings() async {
    final j = await _send('GET', '/api/bookings/my') as List;
    return j.map((e) => Booking.fromJson(e)).toList();
  }

  static Future<Booking> cancelBooking(int id) async =>
      Booking.fromJson(await _send('DELETE', '/api/bookings/$id'));

  static Future<PaymentResult> pay(int bookingId, String method) async {
    final j = await _send('POST', '/api/payments', body: {'bookingId': bookingId, 'method': method});
    return PaymentResult.fromJson(j);
  }

  // ---- AI ----
  static Future<String> chat(String message) async {
    final j = await _send('POST', '/api/ai/chat', body: {'message': message});
    return j['reply'] ?? '';
  }
}