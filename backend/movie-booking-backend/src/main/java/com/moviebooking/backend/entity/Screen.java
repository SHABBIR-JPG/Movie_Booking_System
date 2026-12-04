package com.moviebooking.backend.entity;

import jakarta.persistence.*;
import lombok.*;

@Entity
@Table(name = "screens")
@Getter @Setter @NoArgsConstructor
public class Screen {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Integer id;

    @ManyToOne
    @JoinColumn(name = "theatre_id")
    private Theatre theatre;

    private String name;

    @Column(name = "total_seats")
    private Integer totalSeats;
}
