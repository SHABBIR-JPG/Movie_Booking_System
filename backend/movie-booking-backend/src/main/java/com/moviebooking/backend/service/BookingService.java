package com.moviebooking.backend.service;

import com.moviebooking.backend.dto.BookingRequest;
import com.moviebooking.backend.dto.BookingResponse;
import com.moviebooking.backend.entity.Booking;
import com.moviebooking.backend.entity.BookingSeat;
import com.moviebooking.backend.entity.Payment;
import com.moviebooking.backend.entity.Seat;
import com.moviebooking.backend.entity.Show;
import com.moviebooking.backend.entity.User;
import com.moviebooking.backend.repository.BookingRepository;
import com.moviebooking.backend.repository.BookingSeatRepository;
import com.moviebooking.backend.repository.PaymentRepository;
import com.moviebooking.backend.repository.SeatRepository;
import com.moviebooking.backend.repository.ShowRepository;
import com.moviebooking.backend.repository.UserRepository;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.HashSet;
import java.util.List;
import java.util.Set;

@Service
public class BookingService {

    /** Minutes a PENDING booking holds its seats before they are released. */
    public static final int HOLD_MINUTES = 10;

    private final BookingRepository bookingRepository;
    private final BookingSeatRepository bookingSeatRepository;
    private final ShowRepository showRepository;
    private final SeatRepository seatRepository;
    private final UserRepository userRepository;
    private final PaymentRepository paymentRepository;

    public BookingService(BookingRepository bookingRepository,
                          BookingSeatRepository bookingSeatRepository,
                          ShowRepository showRepository,
                          SeatRepository seatRepository,
                          UserRepository userRepository,
                          PaymentRepository paymentRepository) {
        this.bookingRepository = bookingRepository;
        this.bookingSeatRepository = bookingSeatRepository;
        this.showRepository = showRepository;
        this.seatRepository = seatRepository;
        this.userRepository = userRepository;
        this.paymentRepository = paymentRepository;
    }

    @Transactional
    public BookingResponse create(String email, BookingRequest req) {
        User user = findUser(email);

        Show show = showRepository.findById(req.showId())
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Show not found"));
        if (show.getShowTime().isBefore(LocalDateTime.now())) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "This show has already started");
        }

        List<Integer> seatIds = req.seatIds().stream().distinct().toList();
        List<Seat> seats = seatRepository.findAllById(seatIds);
        if (seats.size() != seatIds.size()) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "One or more seats do not exist");
        }
        for (Seat seat : seats) {
            if (!seat.getScreen().getId().equals(show.getScreen().getId())) {
                throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Seat does not belong to this show");
            }
        }

        // Layer 1: quick check
        Set<Integer> alreadyBooked = new HashSet<>(bookingSeatRepository.findBookedSeatIds(show.getId()));
        for (Seat seat : seats) {
            if (alreadyBooked.contains(seat.getId())) {
                throw new ResponseStatusException(HttpStatus.CONFLICT, "Seat already booked");
            }
        }

        Booking booking = new Booking();
        booking.setUser(user);
        booking.setShow(show);
        booking.setStatus(Booking.Status.PENDING);
        booking.setCreatedAt(LocalDateTime.now());
        booking.setTotalAmount(show.getPrice().multiply(BigDecimal.valueOf(seats.size())));
        bookingRepository.save(booking);

        List<BookingSeat> rows = seats.stream().map(seat -> {
            BookingSeat bs = new BookingSeat();
            bs.setBooking(booking);
            bs.setShow(show);
            bs.setSeat(seat);
            return bs;
        }).toList();

        // Layer 2: UNIQUE (show_id, seat_id) in the database decides the race between two users
        try {
            bookingSeatRepository.saveAllAndFlush(rows);
        } catch (DataIntegrityViolationException e) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "Seat was just booked by someone else");
        }

        return toResponse(booking, seats);
    }

    public List<BookingResponse> myBookings(String email) {
        User user = findUser(email);
        return bookingRepository.findByUserIdOrderByCreatedAtDesc(user.getId()).stream()
                .map(b -> toResponse(b, bookingSeatRepository.findByBookingId(b.getId())
                        .stream().map(BookingSeat::getSeat).toList()))
                .toList();
    }

    @Transactional
    public BookingResponse cancel(String email, Integer bookingId) {
        Booking booking = bookingRepository.findById(bookingId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Booking not found"));

        // Ownership check: users can only cancel their own bookings
        if (!booking.getUser().getEmail().equals(email)) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Not your booking");
        }
        if (booking.getStatus() == Booking.Status.CANCELLED) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Already cancelled");
        }
        if (booking.getShow().getShowTime().isBefore(LocalDateTime.now())) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Show already started");
        }

        List<Seat> seats = bookingSeatRepository.findByBookingId(bookingId)
                .stream().map(BookingSeat::getSeat).toList();

        boolean wasPaid = booking.getStatus() == Booking.Status.CONFIRMED;
        bookingSeatRepository.deleteByBookingId(bookingId);
        booking.setStatus(Booking.Status.CANCELLED);
        bookingRepository.save(booking);

        if (wasPaid) {
            paymentRepository.findByBookingId(bookingId).ifPresent(p -> {
                p.setStatus(Payment.Status.REFUNDED);
                paymentRepository.save(p);
            });
        }
        return toResponse(booking, seats);
    }

    /** Called by the cleanup job: frees seats of bookings that were never paid. */
    @Transactional
    public int releaseExpired() {
        LocalDateTime cutoff = LocalDateTime.now().minusMinutes(HOLD_MINUTES);
        List<Booking> expired = bookingRepository
                .findByStatusAndCreatedAtBefore(Booking.Status.PENDING, cutoff);
        for (Booking b : expired) {
            bookingSeatRepository.deleteByBookingId(b.getId());
            b.setStatus(Booking.Status.CANCELLED);
        }
        bookingRepository.saveAll(expired);
        return expired.size();
    }

    private User findUser(String email) {
        return userRepository.findByEmail(email)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED, "User not found"));
    }

    private BookingResponse toResponse(Booking b, List<Seat> seats) {
        Show s = b.getShow();
        List<String> labels = seats.stream()
                .map(x -> x.getRowLabel() + x.getSeatNumber())
                .toList();
        return new BookingResponse(b.getId(), s.getId(), s.getMovie().getTitle(),
                s.getScreen().getTheatre().getName(), s.getShowTime(),
                labels, b.getTotalAmount(), b.getStatus().name());
    }
}
