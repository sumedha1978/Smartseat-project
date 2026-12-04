package com.example.demo.dto;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@NoArgsConstructor
@AllArgsConstructor
public class AuthLoginResponse {
    private Long id;
    private String name;
    private String email;
    private String role;
    private String jwt;
    private SeatPersonalizationDto latestPersonalization;
}


