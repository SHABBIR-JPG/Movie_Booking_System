package com.moviebooking.backend.controller;

import com.moviebooking.backend.dto.BookingRequest;
import com.moviebooking.backend.dto.BookingResponse;
import com.moviebooking.backend.service.BookingService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import java.security.Principal;
import java.util.List;

@RestController
@RequestMapping("/api/bookings")
public class BookingController {

    private final BookingService bookingService;

    public BookingController(BookingService bookingService) {
        this.bookingService = bookingService;
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public BookingResponse create(@Valid @RequestBody BookingRequest req, Principal principal) {
        return bookingService.create(principal.getName(), req);
    }

    @GetMapping("/my")
    public List<BookingResponse> my(Principal principal) {
        return bookingService.myBookings(principal.getName());
    }

    @DeleteMapping("/{id}")
    public BookingResponse cancel(@PathVariable Integer id, Principal principal) {
        return bookingService.cancel(principal.getName(), id);
    }
}
