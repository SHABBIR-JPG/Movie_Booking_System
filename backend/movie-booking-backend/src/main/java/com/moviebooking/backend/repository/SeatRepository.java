package com.moviebooking.backend.repository;

import com.moviebooking.backend.entity.Seat;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface SeatRepository extends JpaRepository<Seat, Integer> {
    List<Seat> findByScreenIdOrderByRowLabelAscSeatNumberAsc(Integer screenId);
}
