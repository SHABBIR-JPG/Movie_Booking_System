package com.moviebooking.backend.dto;

import java.math.BigDecimal;

public record PaymentResponse(Integer paymentId, Integer bookingId, BigDecimal amount,
                              String method, String paymentStatus, String bookingStatus) {}
