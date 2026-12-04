package com.moviebooking.backend.controller;

import com.moviebooking.backend.entity.Movie;
import com.moviebooking.backend.repository.MovieRepository;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;

@RestController
@RequestMapping("/api/movies")
public class MovieController {

    private final MovieRepository movieRepository;

    public MovieController(MovieRepository movieRepository) {
        this.movieRepository = movieRepository;
    }

    @GetMapping
    public List<Movie> getAll(@RequestParam(required = false) String search) {
        if (search != null && !search.isBlank()) {
            return movieRepository.findByTitleContainingIgnoreCase(search.trim());
        }
        return movieRepository.findAll();
    }

    @GetMapping("/{id}")
    public Movie getOne(@PathVariable Integer id) {
        return movieRepository.findById(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Movie not found"));
    }
}
