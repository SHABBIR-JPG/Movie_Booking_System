package com.moviebooking.backend.ai;

import com.moviebooking.backend.entity.Movie;
import com.moviebooking.backend.entity.Show;
import com.moviebooking.backend.repository.MovieRepository;
import com.moviebooking.backend.repository.ShowRepository;
import org.springframework.ai.tool.annotation.Tool;
import org.springframework.ai.tool.annotation.ToolParam;
import org.springframework.stereotype.Component;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Locale;

/**
 * Functions the AI model is allowed to call. They are READ-ONLY and only expose public
 * catalogue data (movies, show times, prices). The AI can never book, cancel, pay,
 * or see any user's data, so even a prompt-injection attempt cannot touch private data.
 */
@Component
public class MovieTools {

    public record MovieInfo(Integer movieId, String title, String genre, String language,
                            Integer durationMin, String description) {}

    public record ShowInfo(Integer showId, String theatre, String city, String showTime,
                           BigDecimal price) {}

    private final MovieRepository movieRepository;
    private final ShowRepository showRepository;

    public MovieTools(MovieRepository movieRepository, ShowRepository showRepository) {
        this.movieRepository = movieRepository;
        this.showRepository = showRepository;
    }

    @Tool(description = "List movies in the catalogue. Filter by a keyword that matches the title, "
            + "genre or language. Use an empty string to list all movies.")
    public List<MovieInfo> findMovies(
            @ToolParam(description = "Keyword such as 'comedy', 'hindi' or part of a title; empty for all")
            String keyword) {
        String k = keyword == null ? "" : keyword.trim().toLowerCase(Locale.ROOT);
        return movieRepository.findAll().stream()
                .filter(m -> k.isEmpty()
                        || contains(m.getTitle(), k)
                        || contains(m.getGenre(), k)
                        || contains(m.getLanguage(), k))
                .limit(20)
                .map(this::toInfo)
                .toList();
    }

    @Tool(description = "Get upcoming show times, theatres and ticket prices for one movie.")
    public List<ShowInfo> upcomingShows(
            @ToolParam(description = "The numeric movieId returned by findMovies") Integer movieId) {
        if (movieId == null) return List.of();
        return showRepository
                .findByMovieIdAndShowTimeAfterOrderByShowTime(movieId, LocalDateTime.now())
                .stream()
                .limit(20)
                .map(this::toShowInfo)
                .toList();
    }

    private boolean contains(String value, String keyword) {
        return value != null && value.toLowerCase(Locale.ROOT).contains(keyword);
    }

    private MovieInfo toInfo(Movie m) {
        return new MovieInfo(m.getId(), m.getTitle(), m.getGenre(), m.getLanguage(),
                m.getDurationMin(), m.getDescription());
    }

    private ShowInfo toShowInfo(Show s) {
        return new ShowInfo(s.getId(), s.getScreen().getTheatre().getName(),
                s.getScreen().getTheatre().getCity(), s.getShowTime().toString(), s.getPrice());
    }
}
