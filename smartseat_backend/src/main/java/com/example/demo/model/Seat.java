package com.example.demo.model;

import com.fasterxml.jackson.annotation.JsonProperty;

import jakarta.persistence.*;
import lombok.*;

@Entity
@Data
@NoArgsConstructor
@AllArgsConstructor
public class Seat {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id; // seat_id

    @Column(nullable = false)
    private Long userId; // operator/user ID
    
   
    @JsonProperty("seatvariant")
    private String seatvariant;

}
