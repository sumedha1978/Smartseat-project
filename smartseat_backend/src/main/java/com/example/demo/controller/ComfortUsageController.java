//package com.example.demo.controller;
//
//import java.time.LocalDateTime;
//import java.util.List;
//
//import org.springframework.http.ResponseEntity;
//import org.springframework.security.access.prepost.PreAuthorize;
//import org.springframework.web.bind.annotation.GetMapping;
//import org.springframework.web.bind.annotation.PathVariable;
//import org.springframework.web.bind.annotation.PostMapping;
//import org.springframework.web.bind.annotation.RequestMapping;
//import org.springframework.web.bind.annotation.RestController;
//
//import com.example.demo.dto.ComfortDto;
//import com.example.demo.model.ComfortUsage;
//import com.example.demo.model.SeatData;
//import com.example.demo.model.SeatPersonalization;
//import com.example.demo.repo.ComfortUsageRepository;
//import com.example.demo.repo.SeatDataRepository;
//import com.example.demo.repo.SeatPersonalizationRepository;
//import com.example.demo.service.ComfortUsageService;
//
//import lombok.RequiredArgsConstructor;
//
//@RestController
//@RequestMapping("/comfort")
//@RequiredArgsConstructor
//public class ComfortUsageController {
//
//    private final ComfortUsageService comfortService;
//    private final SeatDataRepository seatDataRepo;
//    private final SeatPersonalizationRepository personalizationRepo;
//    private final ComfortUsageRepository usageRepo;
//
//    // -------------------------------------------------
//    // 1️⃣ GET CURRENT COMFORT BY USER
//    // -------------------------------------------------
//    @GetMapping("/current/{userId}")
//    @PreAuthorize("hasRole('ADMIN') or hasRole('USER')")
//    public ResponseEntity<ComfortDto> getCurrentComfort(
//            @PathVariable Long userId) {
//
//        // Both may legitimately be absent (brand-new user, first login before
//        // any telemetry / personalization). Pass null through instead of
//        // throwing — calculateComfort maps that to UNKNOWN / ADJUST_SEAT.
//        SeatData data = seatDataRepo
//                .findTopByUserIdOrderByTimestampDesc(userId)
//                .orElse(null);
//
//        SeatPersonalization pref = personalizationRepo
//                .findTopByUserIdOrderByIdDesc(userId)
//                .orElse(null);
//
//        ComfortDto result =
//                comfortService.calculateComfort(data, pref);
//
//        return ResponseEntity.ok(result);
//    }
//
//    // -------------------------------------------------
//    // 2️⃣ CALCULATE & SAVE COMFORT USAGE
//    // (trigger after telemetry update)
//    // -------------------------------------------------
//    @PostMapping("/calculate/{userId}")
//    @PreAuthorize("hasRole('ADMIN') or #userId == authentication.principal.id")
//    public ResponseEntity<ComfortUsage> calculateComfortUsage(
//            @PathVariable Long userId) {
//
//        SeatData data = seatDataRepo
//                .findTopByUserIdOrderByTimestampDesc(userId)
//                .orElseThrow();
//
//        SeatPersonalization pref = personalizationRepo
//                .findTopByUserIdOrderByIdDesc(userId)
//                .orElseThrow(() ->
//                    new RuntimeException("Personalization not found"));
//        ComfortDto result =
//                comfortService.calculateComfort(data, pref);
//
//        ComfortUsage usage = new ComfortUsage();
//        usage.setUserId(userId);
//        usage.setComfortIndex(result.getComfortIndex());
//        usage.setComfortScore(result.getComfortScore());
//        usage.setTimestamp(LocalDateTime.now());
//
//        usageRepo.save(usage);
//
//        return ResponseEntity.ok(usage);
//    }
//
//    // -------------------------------------------------
//    // 3️⃣ GET COMFORT HISTORY
//    // -------------------------------------------------
//    @GetMapping("/history/{userId}")
//    public ResponseEntity<List<ComfortUsage>> getHistory(
//            @PathVariable Long userId) {
//
//        return ResponseEntity.ok(
//                usageRepo.findByUserId(userId));
//    }
// // -------------------------------------------------
// // 4️⃣ ADMIN - GET OVERALL COMFORT (ALL USERS)
// // -------------------------------------------------
//    @GetMapping("/overall-comfort")
//    public ComfortDto getAdminOverallComfort(){
//
//        // Use the LATEST telemetry row and the LATEST personalization per user
//        // (not the full history) so the fleet comfort reflects current state
//        // and the most recent personalization changes.
//        List<SeatData> seatData = seatDataRepo.findAllLatestByUser();
//        List<SeatPersonalization> pref = personalizationRepo.findAllLatestByUser();
//
//        return comfortService.calculateAdminOverallComfort(seatData, pref);
//    }
//}







package com.example.demo.controller;

import java.time.LocalDateTime;
import java.util.List;

import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.example.demo.dto.ComfortDto;
import com.example.demo.model.ComfortUsage;
import com.example.demo.model.SeatData;
import com.example.demo.model.SeatPersonalization;
import com.example.demo.repo.ComfortUsageRepository;
import com.example.demo.repo.SeatDataRepository;
import com.example.demo.repo.SeatPersonalizationRepository;
import com.example.demo.service.ComfortUsageService;

import lombok.RequiredArgsConstructor;

@RestController
@RequestMapping("/comfort")
@RequiredArgsConstructor
public class ComfortUsageController {

    private final ComfortUsageService comfortService;
    private final SeatDataRepository seatDataRepo;
    private final SeatPersonalizationRepository personalizationRepo;
    private final ComfortUsageRepository usageRepo;

    // -------------------------------------------------
    // 1️⃣ GET CURRENT COMFORT BY USER
    // -------------------------------------------------
    @GetMapping("/current/{userId}")
    @PreAuthorize("hasRole('ADMIN') or hasRole('USER')")
    public ResponseEntity<ComfortDto> getCurrentComfort(
            @PathVariable Long userId) {

        // Both may legitimately be absent (brand-new user, first login before
        // any telemetry / personalization). Pass null through instead of
        // throwing — calculateComfort maps that to UNKNOWN / ADJUST_SEAT.
        SeatData data = seatDataRepo
                .findTopByUserIdOrderByTimestampDesc(userId)
                .orElse(null);

        SeatPersonalization pref = personalizationRepo
                .findTopByUserIdOrderByIdDesc(userId)
                .orElse(null);

        ComfortDto result =
                comfortService.calculateComfort(data, pref);

        return ResponseEntity.ok(result);
    }

    // -------------------------------------------------
    // 2️⃣ CALCULATE & SAVE COMFORT USAGE
    // (trigger after telemetry update)
    // -------------------------------------------------
    @PostMapping("/calculate/{userId}")
    @PreAuthorize("hasRole('ADMIN') or #userId == authentication.principal.id")
    public ResponseEntity<ComfortUsage> calculateComfortUsage(
            @PathVariable Long userId) {

        SeatData data = seatDataRepo
                .findTopByUserIdOrderByTimestampDesc(userId)
                .orElseThrow();

        SeatPersonalization pref = personalizationRepo
                .findTopByUserIdOrderByIdDesc(userId)
                .orElseThrow(() ->
                    new RuntimeException("Personalization not found"));
        ComfortDto result =
                comfortService.calculateComfort(data, pref);

        ComfortUsage usage = new ComfortUsage();
        usage.setUserId(userId);
        usage.setComfortIndex(result.getComfortIndex());
        usage.setComfortScore(result.getComfortScore());
        usage.setTimestamp(LocalDateTime.now());

        usageRepo.save(usage);

        return ResponseEntity.ok(usage);
    }

    // -------------------------------------------------
    // 3️⃣ GET COMFORT HISTORY
    // -------------------------------------------------
    @GetMapping("/history/{userId}")
    public ResponseEntity<List<ComfortUsage>> getHistory(
            @PathVariable Long userId) {

        return ResponseEntity.ok(
                usageRepo.findByUserId(userId));
    }
 // -------------------------------------------------
 // 4️⃣ ADMIN - GET OVERALL COMFORT (ALL USERS)
 // -------------------------------------------------
    @GetMapping("/overall-comfort")
    public ComfortDto getAdminOverallComfort(){

        // Use the LATEST telemetry row and the LATEST personalization per user
        // (not the full history) so the fleet comfort reflects current state
        // and the most recent personalization changes.
        List<SeatData> seatData = seatDataRepo.findAllLatestByUser();
        List<SeatPersonalization> pref = personalizationRepo.findAllLatestByUser();

        return comfortService.calculateAdminOverallComfort(seatData, pref);
    }
}
