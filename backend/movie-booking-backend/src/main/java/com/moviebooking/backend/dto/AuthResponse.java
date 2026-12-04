package com.moviebooking.backend.dto;

public record AuthResponse(String token, Integer userId, String name, String email) {}
