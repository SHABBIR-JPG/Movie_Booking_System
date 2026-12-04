package com.moviebooking.backend.repository;

import com.moviebooking.backend.entity.BookingSeat;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;

public interface BookingSeatRepository extends JpaRepository<BookingSeat, Integer> {

    @Query("select bs.seat.id from BookingSeat bs where bs.show.id = :showId")
    List<Integer> findBookedSeatIds(@Param("showId") Integer showId);

    List<BookingSeat> findByBookingId(Integer bookingId);

    void deleteByBookingId(Integer bookingId);
}
