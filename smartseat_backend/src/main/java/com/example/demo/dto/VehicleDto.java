package com.example.demo.dto;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@NoArgsConstructor
@AllArgsConstructor
public class VehicleDto {
    private Long id;
    private String model;
    private String vin;
    private Integer year;
    private String operator;
//    private String status;
    private Long operatorId;
}
