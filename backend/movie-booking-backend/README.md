# Movie Booking Backend (Spring Boot + PostgreSQL + JWT + Spring AI)

REST API for the Flutter movie ticket booking app.

- Java 17+ (21 works), Spring Boot 3.5, Spring Security, JPA, PostgreSQL
- JWT login, BCrypt passwords, brute-force protection, ownership checks
- Seat locking (no double booking), mock payment, auto-release of unpaid seats
- Optional AI assistant using Spring AI + Claude (off by default)

> Note: this project was written without being compiled in the authoring environment
> (no access to Maven Central there). Only a syntax check was done. If Maven or the app
> reports an error, send the exact message and it will be fixed.

---

## Part 1. Set up (do these in order)

### Step 1. Install the tools
| Tool | Check with |
|---|---|
| JDK 17 or 21 | `java -version` |
| Maven (or use the one built into IntelliJ) | `mvn -version` |
| PostgreSQL 15+ | already installed |
| IntelliJ IDEA Community (or VS Code with Java extensions) | |
| Postman | for testing |

### Step 2. Make sure the database is ready
You already created it. Check in DBeaver:
```sql
SELECT
  (SELECT COUNT(*) FROM movies) AS movies,
  (SELECT COUNT(*) FROM seats)  AS seats,
  (SELECT COUNT(*) FROM shows)  AS shows;
```
Expected: 4, 40, 5. If not, run `db/schema_postgres.sql` again (see below).

### Step 3. (Recommended) Create a limited database user
The app should not connect as the `postgres` superuser. In DBeaver, connected to
`movie_booking`, run:
```sql
CREATE USER movie_app WITH PASSWORD 'choose-a-strong-password';
GRANT CONNECT ON DATABASE movie_booking TO movie_app;
GRANT USAGE ON SCHEMA public TO movie_app;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO movie_app;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO movie_app;
```
This user can read and write rows but cannot drop tables or touch other databases.

### Step 4. Open the project
IntelliJ: File > Open > select this folder (the one with `pom.xml`).
Wait for Maven to finish downloading dependencies (progress bar at the bottom).
If Lombok errors appear: Settings > Build > Compiler > Annotation Processors > tick
"Enable annotation processing", and install the Lombok plugin if asked.

### Step 5. Set the configuration as environment variables
Never put real secrets in the code or in Git. In IntelliJ:
Run > Edit Configurations > select `BackendApplication` > Modify options > Environment variables.

| Variable | Value | Required |
|---|---|---|
| `DB_USERNAME` | `movie_app` (or `postgres`) | yes |
| `DB_PASSWORD` | your database password | yes |
| `JWT_SECRET` | a random string of 32+ characters | yes for real use |
| `CORS_ORIGINS` | your web app origin(s), comma separated | only if you deploy a web app |
| `AI_PROVIDER` | `anthropic` | only to turn on the AI assistant |
| `ANTHROPIC_API_KEY` | your key from console.anthropic.com | only for AI |

Make a strong JWT secret (PowerShell):
```
-join ((48..57)+(65..90)+(97..122) | Get-Random -Count 48 | % {[char]$_})
```
If you skip a variable, the local development defaults in `application.properties` are used.
Those defaults are fine on your own laptop and unsafe on a server.

### Step 6. Run it
Run `BackendApplication`. When the console shows `Started BackendApplication`, open:
http://localhost:8080/api/movies
You should see the 4 movies as JSON. The log also says `AI assistant is DISABLED`
until you enable it in Part 3.

### Step 7. Test the API in Postman
1. Register: `POST http://localhost:8080/api/auth/register`
```json
{ "name": "Test User", "email": "test@example.com", "password": "Test1234", "phone": "9999999999" }
```
   Password rule: 8+ characters with at least one letter and one number. Expect 201 and a `token`.
2. Login: `POST /api/auth/login` with `{ "email": "test@example.com", "password": "Test1234" }`.
3. In Postman, open the Authorization tab, choose Bearer Token, and paste the token.
4. `GET /api/auth/me` returns your name and email. Without the token you get 403.
5. `GET /api/movies/1/shows` then `GET /api/shows/1/seats`.
6. `POST /api/bookings` with `{ "showId": 1, "seatIds": [1, 2] }`. Expect 201 and status PENDING.
7. `POST /api/payments` with `{ "bookingId": 1, "method": "UPI" }`. Status becomes CONFIRMED.
8. Book the same seats again. Expect 409 "Seat already booked".
9. `GET /api/bookings/my`, then `DELETE /api/bookings/1` to cancel and refund.

---

## Part 2. Security built into this project

| Protection | Where | What it does |
|---|---|---|
| Passwords hashed with BCrypt (cost 12) | `SecurityConfig`, `AuthController` | Database leaks never expose real passwords |
| Password policy | `RegisterRequest` | 8-72 characters, letter + number |
| JWT, signed, expiring | `JwtUtil`, `JwtFilter` | Stateless login; tampered or expired tokens are rejected |
| Secrets from environment | `application.properties` | No keys in source code or Git |
| Brute-force protection | `LoginAttemptService` | 5 failed logins per IP+email blocks that pair for 15 minutes (HTTP 429) |
| No user enumeration on login | `AuthController` | Same error and similar timing for wrong email or wrong password |
| Everything private by default | `SecurityConfig` | Only login, register and read-only movie/show endpoints are public |
| Ownership checks | `BookingService`, `PaymentService` | You can only cancel or pay for your own bookings |
| Server-side price | `PaymentService`, `BookingService` | Amounts are calculated on the server, never trusted from the app |
| Input validation | DTOs, `@Valid` | Length limits, formats, max 10 seats per booking |
| SQL injection safe | Spring Data JPA | All queries are parameterized |
| Safe error output | `GlobalExceptionHandler` | Clients get `{status, message}` only; stack traces stay in the server log |
| Restricted CORS | `SecurityConfig` | Only listed origins may call the API from a browser |
| Security headers | `SecurityConfig` | No framing, no content-type sniffing, no referrer |
| Limited database user | Step 3 | A bug or injection cannot drop tables |
| No double booking | `BookingService` + `UNIQUE (show_id, seat_id)` | The database decides races between users |

### Before you put this on the internet
1. Use HTTPS only (Render, Railway and similar give you this). Never send tokens over plain http.
2. Set a long random `JWT_SECRET` and a strong `DB_PASSWORD` as platform environment variables.
3. Set `CORS_ORIGINS` to your real web address only.
4. Keep `spring.jpa.show-sql=false` (already the default here).
5. Login attempts and AI rate limits are stored in memory. With more than one server instance,
   move them to Redis.
6. Tokens last 24 hours and cannot be revoked early. For stricter security, shorten
   `JWT_EXPIRATION_MS` and add refresh tokens.
7. Registration says "Email already registered", which lets someone test if an email has an
   account. This is a normal trade-off; remove it if you want stricter privacy.
8. The payment is a mock. Use Razorpay or Stripe for real money, and let their server-to-server
   webhook confirm payments.
9. Rotate any API key that was ever pasted in a chat, screenshot, or Git commit.

---

## Part 3. Turn on the Spring AI assistant (optional)

What it does: `POST /api/ai/chat` answers questions like "Any comedy tonight?" or
"What does Dark Orbit cost?". Claude can only call two read-only functions
(`findMovies`, `upcomingShows`), so it uses your real database and cannot book, pay,
cancel, or see user data.

1. Create an API key at https://console.anthropic.com (API keys page).
2. Add environment variables in IntelliJ (Step 5): `AI_PROVIDER=anthropic` and
   `ANTHROPIC_API_KEY=your-key`. Restart the app. The log should say `AI assistant is ENABLED`.
3. Test in Postman (with your Bearer token):
   `POST /api/ai/chat`
```json
{ "message": "Suggest a Hindi movie and tell me the show time and price" }
```
   Response: `{ "reply": "..." }`
4. Without the variables the endpoint returns 503 "The AI assistant is not enabled".

AI-specific safety already included:
- Login required, 10 questions per user per minute, 500-character limit (controls cost and abuse)
- Reply length capped at 600 tokens, cheap model by default (`AI_MODEL` to change)
- System prompt limits the assistant to movie topics and tells it to ignore instruction changes
- Tools are read-only and expose only public catalogue data
- The key lives only on the server. Never put it in the Flutter app.
- In Flutter, show the reply as plain text (do not render it as HTML)

Flutter side (optional), add to `ApiService`:
```dart
Future<String> askAssistant(String message) async {
  final data = await _send(() => http.post(
        _uri('/ai/chat'),
        headers: _headers,
        body: jsonEncode({'message': message}),
      ));
  return (data as Map<String, dynamic>)['reply'] as String;
}
```
Then add a simple chat screen with a text box that calls `askAssistant`.

---

## Part 4. Changes needed in the Flutter app

1. Password rule is now 8+ characters with a letter and a number. In `login_screen.dart`
   change the password validator to match, for example:
```dart
validator: (v) {
  if (v == null || v.length < 8) return 'At least 8 characters';
  if (!RegExp(r'[A-Za-z]').hasMatch(v) || !RegExp(r'\d').hasMatch(v)) {
    return 'Use letters and numbers';
  }
  return null;
},
```
2. Error messages now come as `{"status": 409, "message": "..."}`. The `ApiService` from
   the earlier step already reads `message`, so nothing else changes.
3. HTTP 429 means "too many attempts". The `message` field already explains it.

---

## Project layout
```
src/main/java/com/moviebooking/backend
  BackendApplication.java
  config/SecurityConfig.java
  security/JwtUtil.java, JwtFilter.java
  controller/  Auth, Movie, Show, Booking, Payment, Ai
  service/     BookingService, PaymentService, BookingCleanupJob, LoginAttemptService
  ai/          AiAssistantService, MovieTools
  entity/      User, Movie, Theatre, Screen, Seat, Show, Booking, BookingSeat, Payment
  repository/  one per entity
  dto/         request and response records
  exception/   GlobalExceptionHandler
db/schema_postgres.sql
```

## Endpoints
| Method | Path | Login needed |
|---|---|---|
| POST | /api/auth/register | no |
| POST | /api/auth/login | no |
| GET | /api/auth/me | yes |
| GET | /api/movies, /api/movies/{id} | no |
| GET | /api/movies/{id}/shows | no |
| GET | /api/shows/{id}/seats | no |
| POST | /api/bookings | yes |
| GET | /api/bookings/my | yes |
| DELETE | /api/bookings/{id} | yes |
| POST | /api/payments | yes |
| POST | /api/ai/chat | yes |

## Troubleshooting
| Problem | Fix |
|---|---|
| `password authentication failed` | Wrong `DB_USERNAME` or `DB_PASSWORD` |
| `Connection refused` on 5432 | PostgreSQL service is not running |
| `relation "movies" does not exist` | Run `db/schema_postgres.sql` in the `movie_booking` database |
| `WeakKeyException` | `JWT_SECRET` is shorter than 32 characters |
| 403 on a protected call | Missing or expired token; login again |
| `ApiKey must not be empty` or similar AI error at startup | `AI_PROVIDER=anthropic` is set but `ANTHROPIC_API_KEY` is missing; remove `AI_PROVIDER` or add the key |
| Maven cannot find Spring Boot 3.5.15 | Change the parent version in `pom.xml` to the latest 3.5.x |
| Lombok getters/setters not found | Enable annotation processing and install the Lombok plugin |
| Empty shows list | The sample show dates have passed. Run: `UPDATE shows SET show_time = NOW() + INTERVAL '1 day';` |
