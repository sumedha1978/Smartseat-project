package com.example.demo.repo;

import com.example.demo.model.SeatData;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface OperationsRepository extends JpaRepository<SeatData, Long> {

    @Query("SELECT s.suspensionCompressor1 FROM SeatData s " +
            "WHERE s.userId = :userId AND s.suspensionCompressor1 IS NOT NULL ORDER BY s.timestamp")
    List<String> findSuspensionCompressor1Values(Long userId);

    @Query("SELECT s.suspensionValve1 FROM SeatData s " +
            "WHERE s.userId = :userId AND s.suspensionValve1 IS NOT NULL ORDER BY s.timestamp")
    List<String> findSuspensionValve1Values(Long userId);

    @Query("SELECT s.suspensionCompressor1Adjustment FROM SeatData s " +
            "WHERE s.userId = :userId AND s.suspensionCompressor1Adjustment IS NOT NULL ORDER BY s.timestamp")
    List<String> findSuspensionCompressor1AdjustmentValues(Long userId);

    @Query("SELECT s.lumbarCompressor2 FROM SeatData s " +
            "WHERE s.userId = :userId AND s.lumbarCompressor2 IS NOT NULL ORDER BY s.timestamp")
    List<String> findLumbarCompressor2Values(Long userId);

    @Query("SELECT s.lumbarValve2 FROM SeatData s " +
            "WHERE s.userId = :userId AND s.lumbarValve2 IS NOT NULL ORDER BY s.timestamp")
    List<String> findLumbarValve2Values(Long userId);

    @Query("SELECT s.lumbarValve3 FROM SeatData s " +
            "WHERE s.userId = :userId AND s.lumbarValve3 IS NOT NULL ORDER BY s.timestamp")
    List<String> findLumbarValve3Values(Long userId);

    @Query("SELECT s.heater1 FROM SeatData s " +
            "WHERE s.userId = :userId AND s.heater1 IS NOT NULL ORDER BY s.timestamp")
    List<String> findHeater1Values(Long userId);

    @Query("SELECT s.heater2 FROM SeatData s " +
            "WHERE s.userId = :userId AND s.heater2 IS NOT NULL ORDER BY s.timestamp")
    List<String> findHeater2Values(Long userId);

    @Query("SELECT s.fan FROM SeatData s " +
            "WHERE s.userId = :userId AND s.fan IS NOT NULL ORDER BY s.timestamp")
    List<String> findFanValues(Long userId);
}
