package com.moviebooking.backend.dto;

import java.math.BigDecimal;
import java.time.LocalDateTime;

public record ShowResponse(Integer id, Integer movieId, String movieTitle,
                           String theatreName, String city, String screenName,
                           LocalDateTime showTime, BigDecimal price) {}
