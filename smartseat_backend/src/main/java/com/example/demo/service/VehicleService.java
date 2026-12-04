package com.example.demo.service;

import com.example.demo.dto.VehicleDto;
import com.example.demo.model.Vehicle;
import com.example.demo.model.VehicleStatus;
import com.example.demo.repo.VehicleRepository;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import java.util.List;
import java.util.Optional;

@Service
public class VehicleService {

    @Autowired
    private VehicleRepository vehicleRepository;

    public Vehicle createVehicle(Vehicle vehicle) {
        return vehicleRepository.save(vehicle);
    }

    public List<Vehicle> getAllVehicles() {
        return vehicleRepository.findAll();
    }

    public Optional<Vehicle> getVehicleById(Long id) {
        return vehicleRepository.findById(id);
    }

    public Optional<Vehicle> getVehicleByVin(String vin) {
        return vehicleRepository.findByVin(vin);
    }

    public Vehicle updateVehicle(Long id, Vehicle vehicleDetails) {
        Vehicle vehicle = vehicleRepository.findById(id)
                .orElseThrow(() -> new RuntimeException("Vehicle not found"));
        
        vehicle.setModel(vehicleDetails.getModel());
        vehicle.setVin(vehicleDetails.getVin());
        vehicle.setYear(vehicleDetails.getYear());
        vehicle.setOperator(vehicleDetails.getOperator());
//        vehicle.setStatus(vehicleDetails.getStatus());
        vehicle.setOperatorUser(vehicleDetails.getOperatorUser());
        
        return vehicleRepository.save(vehicle);
    }

    public void deleteVehicle(Long id) {
        vehicleRepository.deleteById(id);
    }

    public boolean existsByVin(String vin) {
        return vehicleRepository.existsByVin(vin);
    }
}
