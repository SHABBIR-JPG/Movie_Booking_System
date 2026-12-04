package com.moviebooking.backend.repository;

import com.moviebooking.backend.entity.Show;
import org.springframework.data.jpa.repository.JpaRepository;

import java.time.LocalDateTime;
import java.util.List;

public interface ShowRepository extends JpaRepository<Show, Integer> {
    List<Show> findByMovieIdAndShowTimeAfterOrderByShowTime(Integer movieId, LocalDateTime after);
}
