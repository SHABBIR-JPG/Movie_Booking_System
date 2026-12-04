package com.moviebooking.backend.dto;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;

public record PaymentRequest(
        @NotNull(message = "bookingId is required") Integer bookingId,
        @Pattern(regexp = "UPI|CARD|NETBANKING", message = "Method must be UPI, CARD or NETBANKING")
        String method) {}
