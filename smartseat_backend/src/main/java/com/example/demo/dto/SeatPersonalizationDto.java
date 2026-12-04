package com.example.demo.dto;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@NoArgsConstructor
@AllArgsConstructor
public class SeatPersonalizationDto {
    private Long id;
//    private Long operatorId;
    private Long vehicleId;
    private Double suspension;
    private Double lumbar;
    private Double fan;
    private Double heater1;
    private Double heater2;
    private String lastUpdated;
}


