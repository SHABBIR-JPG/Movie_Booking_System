package com.moviebooking.backend.controller;

import com.moviebooking.backend.dto.PaymentRequest;
import com.moviebooking.backend.dto.PaymentResponse;
import com.moviebooking.backend.service.PaymentService;
import jakarta.validation.Valid;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.security.Principal;

@RestController
@RequestMapping("/api/payments")
public class PaymentController {

    private final PaymentService paymentService;

    public PaymentController(PaymentService paymentService) {
        this.paymentService = paymentService;
    }

    @PostMapping
    public PaymentResponse pay(@Valid @RequestBody PaymentRequest req, Principal principal) {
        return paymentService.pay(principal.getName(), req);
    }
}
