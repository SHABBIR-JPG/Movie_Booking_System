package com.moviebooking.backend.controller;

import com.moviebooking.backend.dto.SeatResponse;
import com.moviebooking.backend.dto.ShowResponse;
import com.moviebooking.backend.entity.Show;
import com.moviebooking.backend.repository.BookingSeatRepository;
import com.moviebooking.backend.repository.SeatRepository;
import com.moviebooking.backend.repository.ShowRepository;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import java.time.LocalDateTime;
import java.util.HashSet;
import java.util.List;
import java.util.Set;

@RestController
public class ShowController {

    private final ShowRepository showRepository;
    private final SeatRepository seatRepository;
    private final BookingSeatRepository bookingSeatRepository;

    public ShowController(ShowRepository showRepository,
                          SeatRepository seatRepository,
                          BookingSeatRepository bookingSeatRepository) {
        this.showRepository = showRepository;
        this.seatRepository = seatRepository;
        this.bookingSeatRepository = bookingSeatRepository;
    }

    @GetMapping("/api/movies/{movieId}/shows")
    public List<ShowResponse> showsForMovie(@PathVariable Integer movieId) {
        return showRepository
                .findByMovieIdAndShowTimeAfterOrderByShowTime(movieId, LocalDateTime.now())
                .stream()
                .map(this::toResponse)
                .toList();
    }

    @GetMapping("/api/shows/{id}/seats")
    public List<SeatResponse> seats(@PathVariable Integer id) {
        Show show = showRepository.findById(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Show not found"));
        Set<Integer> booked = new HashSet<>(bookingSeatRepository.findBookedSeatIds(id));

        return seatRepository
                .findByScreenIdOrderByRowLabelAscSeatNumberAsc(show.getScreen().getId())
                .stream()
                .map(s -> new SeatResponse(s.getId(), s.getRowLabel(), s.getSeatNumber(),
                        s.getSeatType().name(), booked.contains(s.getId())))
                .toList();
    }

    private ShowResponse toResponse(Show s) {
        return new ShowResponse(s.getId(), s.getMovie().getId(), s.getMovie().getTitle(),
                s.getScreen().getTheatre().getName(), s.getScreen().getTheatre().getCity(),
                s.getScreen().getName(), s.getShowTime(), s.getPrice());
    }
}
