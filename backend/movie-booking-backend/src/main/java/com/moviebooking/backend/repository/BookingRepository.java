package com.moviebooking.backend.repository;

import com.moviebooking.backend.entity.Booking;
import org.springframework.data.jpa.repository.JpaRepository;

import java.time.LocalDateTime;
import java.util.List;

public interface BookingRepository extends JpaRepository<Booking, Integer> {
    List<Booking> findByUserIdOrderByCreatedAtDesc(Integer userId);

    List<Booking> findByStatusAndCreatedAtBefore(Booking.Status status, LocalDateTime time);
}
