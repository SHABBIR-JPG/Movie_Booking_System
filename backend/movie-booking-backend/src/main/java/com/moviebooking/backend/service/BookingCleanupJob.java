package com.moviebooking.backend.service;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

@Component
public class BookingCleanupJob {

    private static final Logger log = LoggerFactory.getLogger(BookingCleanupJob.class);

    private final BookingService bookingService;

    public BookingCleanupJob(BookingService bookingService) {
        this.bookingService = bookingService;
    }

    @Scheduled(fixedDelay = 60000)
    public void run() {
        int released = bookingService.releaseExpired();
        if (released > 0) {
            log.info("Released {} expired bookings", released);
        }
    }
}
