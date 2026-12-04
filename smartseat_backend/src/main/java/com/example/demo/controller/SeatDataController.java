package com.example.demo.controller;


import com.example.demo.model.SeatData;
import com.example.demo.repo.SeatDataRepository;

import java.util.List;
import java.util.Map;

import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/seatdata")
@CrossOrigin(origins = "*")
public class SeatDataController {

    private final SeatDataRepository repo;

    public SeatDataController(SeatDataRepository repo) {
        this.repo = repo;
    }

    @GetMapping("/latest/{userId}")
    public SeatData getLatestForUser(@PathVariable Long userId) {
        return repo.findTop1ByUserIdOrderByTimestampDesc(userId);
    }
    @GetMapping("/all-latest")
    public List<SeatData> getAllLatestByUser() {
        return repo.findAllLatestByUser();
    }
//    @PreAuthorize("hasRole('ADMIN')")
//    @GetMapping("/connectivity-summary")
//    public Map<String,String> getConnectivitySummary() {
//        boolean hw1Connected = repo.existsByHw1Status("1");
//        boolean hw2Connected = repo.existsByHw2Status("1");
//
//        return Map.of(
//            "hw1Status", hw1Connected ? "1" : "0",
//            "hw2Status", hw2Connected ? "1" : "0"
//        );
//        
//    }
    @GetMapping("/connectivity-summary")
    public Map<String, String> getConnectivitySummary() {

        SeatData latest = repo.findTop1ByOrderByTimestampDesc();

        if (latest == null) {
            return Map.of("hw1Status", "0", "hw2Status", "0");
        }

        return Map.of(
            "hw1Status", "1".equals(latest.getHw1Status()) ? "1" : "0",
            "hw2Status", "1".equals(latest.getHw2Status()) ? "1" : "0"
        );
    }
//    @GetMapping("/connectivity-summary")
//    public Map<String,String> getConnectivitySummary() {
//
//        SeatData latest = repo.findTop1ByOrderByTimestampDesc();
//
//        if (latest == null) {
//            return Map.of(
//                "hw1Status", "0",
//                "hw2Status", "0"
//            );
//        }
//
//        return Map.of(
//            "hw1Status", latest.getHw1Status() != null ? latest.getHw1Status() : "0",
//            "hw2Status", latest.getHw2Status() != null ? latest.getHw2Status() : "0"
//        );
//    }
}
