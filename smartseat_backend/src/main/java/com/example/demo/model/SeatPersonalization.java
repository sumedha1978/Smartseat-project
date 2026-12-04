package com.example.demo.model;

import jakarta.persistence.*;
import lombok.Data;
import java.time.Instant;

@Data
@Entity
@Table(name = "seat_personalization")
public class SeatPersonalization {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    private Long userId;

    // ✅ Keep operatorId so it matches your DB (and avoid NOT NULL error)
//    private Long operatorId;

    // Suspension
    private int suspensionCompressorActive;
    private int suspensionCompressorLevel;
    private int suspensionValveActive;
   

    // Lumbar
    private int lumbarCompressorActive;
    private int lumbarValve1Active;
    private int lumbarValve2Active;
    private int lumbarCompressorLevel;

    // Climate
    private int climateHeater1Active;
    private int climateHeater2Active;
    private int climateFanOn;

    private Instant timestamp;
}
