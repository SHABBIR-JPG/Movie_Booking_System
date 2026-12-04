package com.moviebooking.backend.dto;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;

public record BookingResponse(Integer id, Integer showId, String movieTitle,
                              String theatreName, LocalDateTime showTime,
                              List<String> seats, BigDecimal totalAmount, String status) {}
