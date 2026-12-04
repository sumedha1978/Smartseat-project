package com.example.demo.model;

import java.time.LocalDateTime;

import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

@Entity
@Table(name = "comfort_usage")
@Data
@NoArgsConstructor
@AllArgsConstructor
public class ComfortUsage {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    private Long userId;
//    private Long vehicleId;

    private Double comfortIndex;
    private Integer comfortScore;

    // Human/machine-readable comfort status persisted alongside the score so
    // that history/last-value readers see the same value the live endpoint
    // returns (e.g. UNKNOWN after logout instead of a stale IDEAL_COMFORT).
    private String status;

    private LocalDateTime timestamp;
}
