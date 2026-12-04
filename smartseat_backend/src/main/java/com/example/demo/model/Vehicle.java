package com.example.demo.model;

import jakarta.persistence.*;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

@Entity
@Data
@Table(name = "vehicle", uniqueConstraints = @UniqueConstraint(columnNames = {"vin"}))
@AllArgsConstructor
@NoArgsConstructor
public class Vehicle {
    
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;
    
    @NotBlank(message = "Model is required")
    private String model;
    
    @NotBlank(message = "VIN is required")
    @Pattern(regexp = "^[A-HJ-NPR-Z0-9]{17}$", message = "VIN must be 17 characters, no I, O, Q")
    private String vin;
    
    @NotNull(message = "Year is required")
    private Integer year;
    
    @NotBlank(message = "Operator is required")
    private String operator;
    
//    @Enumerated(EnumType.STRING)
//    private VehicleStatus status = VehicleStatus.ACTIVE;
    
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "operator_id")
    private User operatorUser;
}
