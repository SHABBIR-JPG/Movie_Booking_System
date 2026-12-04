package com.moviebooking.backend.service;

import com.moviebooking.backend.dto.PaymentRequest;
import com.moviebooking.backend.dto.PaymentResponse;
import com.moviebooking.backend.entity.Booking;
import com.moviebooking.backend.entity.Payment;
import com.moviebooking.backend.repository.BookingRepository;
import com.moviebooking.backend.repository.PaymentRepository;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.time.LocalDateTime;

@Service
public class PaymentService {

    private final BookingRepository bookingRepository;
    private final PaymentRepository paymentRepository;

    public PaymentService(BookingRepository bookingRepository, PaymentRepository paymentRepository) {
        this.bookingRepository = bookingRepository;
        this.paymentRepository = paymentRepository;
    }

    @Transactional
    public PaymentResponse pay(String email, PaymentRequest req) {
        Booking booking = bookingRepository.findById(req.bookingId())
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Booking not found"));

        if (!booking.getUser().getEmail().equals(email)) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Not your booking");
        }
        if (booking.getStatus() != Booking.Status.PENDING) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST,
                    "Booking is " + booking.getStatus() + ", payment not allowed");
        }
        LocalDateTime expiry = booking.getCreatedAt().plusMinutes(BookingService.HOLD_MINUTES);
        if (LocalDateTime.now().isAfter(expiry)) {
            throw new ResponseStatusException(HttpStatus.GONE, "Booking expired, please book again");
        }

        // The amount always comes from the booking in the database, never from the client.
        // Mock gateway: always succeeds. Replace with Razorpay or Stripe later.
        Payment payment = new Payment();
        payment.setBooking(booking);
        payment.setAmount(booking.getTotalAmount());
        payment.setMethod(req.method());
        payment.setStatus(Payment.Status.SUCCESS);
        payment.setPaidAt(LocalDateTime.now());
        paymentRepository.save(payment);

        booking.setStatus(Booking.Status.CONFIRMED);
        bookingRepository.save(booking);

        return new PaymentResponse(payment.getId(), booking.getId(), payment.getAmount(),
                payment.getMethod(), payment.getStatus().name(), booking.getStatus().name());
    }
}
