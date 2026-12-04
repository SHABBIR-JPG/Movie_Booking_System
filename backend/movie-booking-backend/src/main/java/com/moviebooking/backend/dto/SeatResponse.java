package com.moviebooking.backend.dto;

public record SeatResponse(Integer seatId, String rowLabel, Integer seatNumber,
                           String seatType, boolean booked) {}
