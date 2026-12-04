package com.example.demo.repo;

import java.util.List;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import com.example.demo.model.ComfortUsage;

@Repository
public interface ComfortUsageRepository
        extends JpaRepository<ComfortUsage, Long> {

//    List<ComfortUsage> findByVehicleId(Long vehicleId);
    List<ComfortUsage> findByUserId(Long UserId);
}
