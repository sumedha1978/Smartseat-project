package com.example.demo.controller;

import com.example.demo.dto.VehicleDto;
import com.example.demo.model.User;
import com.example.demo.model.Vehicle;
import com.example.demo.model.VehicleStatus;
import com.example.demo.service.VehicleService;
import com.example.demo.service.UserService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Optional;
import java.util.stream.Collectors;
@CrossOrigin(origins = "*",allowedHeaders = "*")
@RestController
@RequestMapping("/vehicles")
public class VehicleController {

    @Autowired
    private VehicleService vehicleService;
    @Autowired
    private UserService userService;

    private VehicleDto toDto(Vehicle vehicle) {
        return new VehicleDto(
                vehicle.getId(),
                vehicle.getModel(),
                vehicle.getVin(),
                vehicle.getYear(),
                vehicle.getOperator(),
//                vehicle.getStatus() != null ? vehicle.getStatus().name() : null,
                vehicle.getOperatorUser() != null ? vehicle.getOperatorUser().getId() : null
        );
    }

    @PreAuthorize("hasRole('ADMIN')")
    @PostMapping("/addvehicle")
    public ResponseEntity<VehicleDto> createVehicle(@RequestBody VehicleDto request) {
        if (vehicleService.existsByVin(request.getVin())) {
            return ResponseEntity.badRequest().build();
        }

        Vehicle vehicle = new Vehicle();
        vehicle.setModel(request.getModel());
        vehicle.setVin(request.getVin());
        vehicle.setYear(request.getYear());
        vehicle.setOperator(request.getOperator());

        if (request.getOperatorId() != null) {
            User operator = userService.getUserById(request.getOperatorId());
            if (operator != null) {
                vehicle.setOperatorUser(operator);
            }
        }

        Vehicle saved = vehicleService.createVehicle(vehicle);
        return ResponseEntity.ok(toDto(saved));
    }

    @PreAuthorize("hasRole('ADMIN')")
    @GetMapping("/getallvehicles")
    public ResponseEntity<List<VehicleDto>> getAllVehicles() {
        List<VehicleDto> result = vehicleService.getAllVehicles()
                .stream()
                .map(this::toDto)
                .collect(Collectors.toList());
        return ResponseEntity.ok(result);
    }

    @PreAuthorize("hasRole('ADMIN')")
    @GetMapping("getVehicleById/{id}")
    public ResponseEntity<VehicleDto> getVehicleById(@PathVariable Long id) {
        Optional<Vehicle> vehicle = vehicleService.getVehicleById(id);
        return vehicle.map(v -> ResponseEntity.ok(toDto(v)))
                .orElse(ResponseEntity.notFound().build());
    }

    @PreAuthorize("hasRole('ADMIN')")
    @GetMapping("/by-vin/{vin}")
    public ResponseEntity<VehicleDto> getVehicleByVin(@PathVariable String vin) {
        Optional<Vehicle> vehicle = vehicleService.getVehicleByVin(vin);
        return vehicle.map(v -> ResponseEntity.ok(toDto(v)))
                .orElse(ResponseEntity.notFound().build());
    }

    @PreAuthorize("hasRole('ADMIN')")
    @PutMapping("/updateVehicle/{id}")
    public ResponseEntity<VehicleDto> updateVehicle(@PathVariable Long id, @RequestBody VehicleDto request) {
        try {
            Vehicle existing = vehicleService.getVehicleById(id)
                    .orElseThrow(() -> new RuntimeException("Vehicle not found"));

            existing.setModel(request.getModel());
            existing.setVin(request.getVin());
            existing.setYear(request.getYear());
            existing.setOperator(request.getOperator());

            if (request.getOperatorId() != null) {
                User operator = userService.getUserById(request.getOperatorId());
                existing.setOperatorUser(operator);
            }

            Vehicle updated = vehicleService.createVehicle(existing);
            return ResponseEntity.ok(toDto(updated));
        } catch (RuntimeException e) {
            return ResponseEntity.notFound().build();
        }
    }


    @PreAuthorize("hasRole('ADMIN')")
    @DeleteMapping("deleteVehicle/{id}")
    public ResponseEntity<Void> deleteVehicle(@PathVariable Long id) {
        vehicleService.deleteVehicle(id);
        return ResponseEntity.noContent().build();
    }
}
