package com.example.demo.controller;

import java.util.List;
import java.util.Map;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import com.example.demo.service.SeatStatsService;


@RestController
@RequestMapping("/seatstats")
public class SeatStatsController {

    @Autowired
    private SeatStatsService seatStatsService;

    @GetMapping("/stats/{userId}")
    public ResponseEntity<?> getSeatStats(@PathVariable Long userId) {
        return ResponseEntity.ok(seatStatsService.calculateSeatStats(userId));
    }

//    @GetMapping("/occupancy/{userId}")
//    public ResponseEntity<?> getOccupancy(@PathVariable Long userId) {
//        return ResponseEntity.ok(seatStatsService.getOccupancyStats(userId));
//    }
    @GetMapping("/occupancy/daily/{userId}")
    public ResponseEntity<?> daily(@PathVariable Long userId, @RequestParam(defaultValue = "0") int offset) {
        return ResponseEntity.ok(seatStatsService.getDailyOccupiedHours(userId, offset));
    }

    @GetMapping("/occupancy/weekly/{userId}")
    public ResponseEntity<?> weekly(@PathVariable Long userId, @RequestParam(defaultValue = "0") int offset) {
        return ResponseEntity.ok(seatStatsService.getWeeklyOccupiedHours(userId, offset));
    }
    @GetMapping("/weekly-trend")
    @PreAuthorize("hasRole('ADMIN')")
    public List<Map<String, Object>> getWeeklyTrend() {
        return seatStatsService.getWeeklyTrend();
    }
    @GetMapping("/maintenance/all/{userId}")
    public List<Map<String, Object>> maintenance(
            @PathVariable Long userId) {

        return seatStatsService.getAllMaintenanceAlerts(userId);
    }
    @GetMapping("/admin/maintenance-summary")
    public ResponseEntity<Map<String, Object>> getFleetSummary() {

        return ResponseEntity.ok(
                seatStatsService.getFleetMaintenanceSummary());
    }
    @PreAuthorize("hasRole('ADMIN')")
    @GetMapping("/comfort-rating")
    public Map<String, Object> getRating() {
        return seatStatsService.getComfortRating();
    }
    @PreAuthorize("hasRole('ADMIN')")
    @GetMapping("/overall-comfort-usage")
    public Map<String, Long> getComfortUsageTrend() {
        return seatStatsService.getOverallComfortUsage();
    }
    @GetMapping("/comfort-usage-trend")
    public List<Map<String, Object>> getTrend(@RequestParam(defaultValue = "0") int offset) {
        return seatStatsService.getComfortUsageTrend(offset);
    }
    @GetMapping("/mtbf")
    public Map<String, Object> getMTBF() {
        return seatStatsService.getMTBF();
    }
}
