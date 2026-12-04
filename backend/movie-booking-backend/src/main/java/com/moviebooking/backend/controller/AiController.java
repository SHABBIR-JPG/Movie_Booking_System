package com.moviebooking.backend.controller;

import com.moviebooking.backend.ai.AiAssistantService;
import com.moviebooking.backend.dto.AiChatRequest;
import com.moviebooking.backend.dto.AiChatResponse;
import jakarta.validation.Valid;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.security.Principal;

@RestController
@RequestMapping("/api/ai")
public class AiController {

    private final AiAssistantService assistant;

    public AiController(AiAssistantService assistant) {
        this.assistant = assistant;
    }

    // Requires a valid JWT (see SecurityConfig: anyRequest().authenticated())
    @PostMapping("/chat")
    public AiChatResponse chat(@Valid @RequestBody AiChatRequest req, Principal principal) {
        return new AiChatResponse(assistant.chat(principal.getName(), req.message().trim()));
    }
}
