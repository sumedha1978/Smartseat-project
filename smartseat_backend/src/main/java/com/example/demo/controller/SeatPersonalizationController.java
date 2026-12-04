//package com.example.demo.controller;
//
//import com.example.demo.config.JwtUtil;
//import com.example.demo.model.SeatData;
//import com.example.demo.model.SeatPersonalization;
//import com.example.demo.repo.SeatDataRepository;
//import com.example.demo.repo.SeatPersonalizationRepository;
//import com.example.demo.security.AesDecrypt;
//import com.fasterxml.jackson.databind.ObjectMapper;
//
//import jakarta.transaction.Transactional;
//
//import org.springframework.beans.factory.annotation.Autowired;
//import org.springframework.web.bind.annotation.*;
//import java.util.List;
//import java.util.Optional;
//
//@RestController
//@RequestMapping("/seatpersonalization")
//public class SeatPersonalizationController {
//
//    @Autowired
//    private SeatPersonalizationRepository repository;
//
//    // Needed to flip the session-scoped "personalization loaded" flag that
//    // drives the comfort status.
//    @Autowired
//    private SeatDataRepository seatDataRepo;
//
//    @Autowired
//    private JwtUtil jwtUtil;
//
//    // Marks the user's latest telemetry row as "profile loaded this session"
//    // so comfort can move from ADJUST_SEAT → IDEAL_COMFORT.
//    private void markPersonalizationLoaded(Long userId) {
//        if (userId == null) return;
//        try {
//            SeatData latest = seatDataRepo.findTop1ByUserIdOrderByTimestampDesc(userId);
//            if (latest != null) {
//                latest.setPersonalizationLoaded(true);
//                seatDataRepo.save(latest);
//            }
//        } catch (Exception e) {
//            System.err.println("⚠ Could not mark personalization loaded for userId="
//                    + userId + ": " + e.getMessage());
//        }
//    }
//
//    // 🟢 1. Get all personalization records
//    @GetMapping("/all")
//    public List<SeatPersonalization> getAllPersonalizations() {
//        return repository.findAll();
//    }
//
//    // 🟢 2. Get personalization by userId (latest one)
//    //
//    // This is the LOAD action: the mobile app calls it to fetch/apply the
//    // user's saved profile. Fetching your OWN profile (JWT caller == userId)
//    // marks the session's personalization as loaded, which lets comfort reach
//    // IDEAL_COMFORT. The caller is identified from the JWT so an admin/operator
//    // viewing someone else's profile does NOT trip the flag.
//    @GetMapping("/user/{userId}")
//    public Optional<SeatPersonalization> getLatestByUserId(
//            @PathVariable Long userId,
//            @RequestHeader(value = "Authorization", required = false) String authHeader) {
//
//        Optional<SeatPersonalization> latest = repository.findAll()
//                .stream()
//                .filter(seat -> seat.getUserId() != null && seat.getUserId().equals(userId))
//                .reduce((first, second) -> second); // returns latest if multiple
//
//        try {
//            if (authHeader != null && authHeader.startsWith("Bearer ")) {
//                Long callerId = jwtUtil.getUserIdFromToken(authHeader.substring(7));
//                if (callerId != null && callerId.equals(userId)) {
//                    markPersonalizationLoaded(userId);
//                }
//            }
//        } catch (Exception e) {
//            // Never fail the profile fetch because of the flag update.
//            System.err.println("⚠ Load-flag update skipped: " + e.getMessage());
//        }
//
//        return latest;
//    }
//
//    // 🟢 3. Add manually (optional, if not coming from MQTT)
//    @PostMapping("/add")
//    public SeatPersonalization savePersonalization(@RequestBody SeatPersonalization seatPersonalization) {
//        SeatPersonalization saved = repository.save(seatPersonalization);
//        // Saving a profile makes it the active/loaded profile for the session.
//        markPersonalizationLoaded(saved.getUserId());
//        return saved;
//    }
//
//    // 🟢 4. Delete all (for testing or reset)
//    @DeleteMapping("/delete/all")
//    public String deleteAll() {
//        repository.deleteAll();
//        return "All seat personalization data deleted!";
//    }
// // 🛑 Delete all personalization records by userId
//    @DeleteMapping("/delete/{userId}")
//    @Transactional
//    public String deleteByUserId(@PathVariable Long userId) {
//        repository.deleteByUserId(userId);
//        return "Deleted all seat personalization records for userId: " + userId;
//    }
//
//
//    @GetMapping("/all-latest")
//    public List<SeatPersonalization> getAllLatestByUser() {
//        return repository.findAllLatestByUser();
//    }
//
//}
//
//
//
//
//// Encryption Code for seat personalisation
////@RestController
////@RequestMapping("/seatpersonalization")
////public class SeatPersonalizationController {
////
////    @Autowired
////    private SeatPersonalizationRepository repository;
////
////    private final ObjectMapper mapper = new ObjectMapper()
////            .registerModule(new com.fasterxml.jackson.datatype.jsr310.JavaTimeModule());
////
////
////    // 🔐 1. Get ALL records (encrypted)
////    @GetMapping("/all")
////    public String getAllPersonalizationsEncrypted() throws Exception {
////
////        List<SeatPersonalization> list = repository.findAll();
////        String json = mapper.writeValueAsString(list);
////
////        return AesDecrypt.encrypt(json);
////    }
////
////    // 🔐 2. Get latest personalization by userId (encrypted)
////    @GetMapping("/user/{userId}")
////    public String getLatestByUserIdEncrypted(@PathVariable Long userId) throws Exception {
////
////        Optional<SeatPersonalization> latest =
////                repository.findAll()
////                        .stream()
////                        .filter(seat -> seat.getUserId().equals(userId))
////                        .reduce((first, second) -> second);
////
////        if (latest.isEmpty()) {
////            return AesDecrypt.encrypt("{}");
////        }
////
////        String json = mapper.writeValueAsString(latest.get());
////        return AesDecrypt.encrypt(json);
////    }
////
////    // 🟢 3. Add manually (PLAIN – internal use)
////    @PostMapping("/add")
////    public SeatPersonalization savePersonalization(
////            @RequestBody SeatPersonalization seatPersonalization) {
////        return repository.save(seatPersonalization);
////    }
////
////    // 🟢 4. Delete all
////    @DeleteMapping("/delete/all")
////    public String deleteAll() {
////        repository.deleteAll();
////        return "All seat personalization data deleted!";
////    }
////
////    // 🟢 5. Delete by userId
////    @DeleteMapping("/delete/{userId}")
////    @Transactional
////    public String deleteByUserId(@PathVariable Long userId) {
////        repository.deleteByUserId(userId);
////        return "Deleted all seat personalization records for userId: " + userId;
////    }
////
////    // 🔐 6. Get all latest by user (encrypted)
////    @GetMapping("/all-latest")
////    public String getAllLatestByUserEncrypted() throws Exception {
////
////        List<SeatPersonalization> list = repository.findAllLatestByUser();
////        String json = mapper.writeValueAsString(list);
////
////        return AesDecrypt.encrypt(json);
////    }
////}



package com.example.demo.controller;

import com.example.demo.config.JwtUtil;
import com.example.demo.model.SeatData;
import com.example.demo.model.SeatPersonalization;
import com.example.demo.repo.SeatDataRepository;
import com.example.demo.repo.SeatPersonalizationRepository;
import com.example.demo.security.AesDecrypt;
import com.fasterxml.jackson.databind.ObjectMapper;

import jakarta.transaction.Transactional;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;
import java.util.List;
import java.util.Optional;

@RestController
@RequestMapping("/seatpersonalization")
public class SeatPersonalizationController {

    @Autowired
    private SeatPersonalizationRepository repository;

    // Needed to flip the session-scoped "personalization loaded" flag that
    // drives the comfort status.
    @Autowired
    private SeatDataRepository seatDataRepo;

    @Autowired
    private JwtUtil jwtUtil;

    // Marks the user's latest telemetry row as "profile loaded this session"
    // so comfort can move from ADJUST_SEAT → IDEAL_COMFORT.
    private void markPersonalizationLoaded(Long userId) {
        if (userId == null) return;
        try {
            SeatData latest = seatDataRepo.findTop1ByUserIdOrderByTimestampDesc(userId);
            if (latest != null) {
                latest.setPersonalizationLoaded(true);
                seatDataRepo.save(latest);
            }
        } catch (Exception e) {
            System.err.println("⚠ Could not mark personalization loaded for userId="
                    + userId + ": " + e.getMessage());
        }
    }

    // 🟢 1. Get all personalization records
    @GetMapping("/all")
    public List<SeatPersonalization> getAllPersonalizations() {
        return repository.findAll();
    }

    // 🟢 2. Get personalization by userId (latest one)
    //
    // This is the LOAD action: the mobile app calls it to fetch/apply the
    // user's saved profile. Fetching your OWN profile (JWT caller == userId)
    // marks the session's personalization as loaded, which lets comfort reach
    // IDEAL_COMFORT. The caller is identified from the JWT so an admin/operator
    // viewing someone else's profile does NOT trip the flag.
    @GetMapping("/user/{userId}")
    public Optional<SeatPersonalization> getLatestByUserId(
            @PathVariable Long userId,
            @RequestHeader(value = "Authorization", required = false) String authHeader) {

        Optional<SeatPersonalization> latest = repository.findAll()
                .stream()
                .filter(seat -> seat.getUserId() != null && seat.getUserId().equals(userId))
                .reduce((first, second) -> second); // returns latest if multiple

        try {
            if (authHeader != null && authHeader.startsWith("Bearer ")) {
                Long callerId = jwtUtil.getUserIdFromToken(authHeader.substring(7));
                if (callerId != null && callerId.equals(userId)) {
                    markPersonalizationLoaded(userId);
                }
            }
        } catch (Exception e) {
            // Never fail the profile fetch because of the flag update.
            System.err.println("⚠ Load-flag update skipped: " + e.getMessage());
        }

        return latest;
    }

    // 🟢 3. Add manually (optional, if not coming from MQTT)
    @PostMapping("/add")
    public SeatPersonalization savePersonalization(@RequestBody SeatPersonalization seatPersonalization) {
        SeatPersonalization saved = repository.save(seatPersonalization);
        // Saving a profile makes it the active/loaded profile for the session.
        markPersonalizationLoaded(saved.getUserId());
        return saved;
    }

    // 🟢 4. Delete all (for testing or reset)
    @DeleteMapping("/delete/all")
    public String deleteAll() {
        repository.deleteAll();
        return "All seat personalization data deleted!";
    }
 // 🛑 Delete all personalization records by userId
    @DeleteMapping("/delete/{userId}")
    @Transactional
    public String deleteByUserId(@PathVariable Long userId) {
        repository.deleteByUserId(userId);
        return "Deleted all seat personalization records for userId: " + userId;
    }


    @GetMapping("/all-latest")
    public List<SeatPersonalization> getAllLatestByUser() {
        return repository.findAllLatestByUser();
    }

}




// Encryption Code for seat personalisation
//@RestController
//@RequestMapping("/seatpersonalization")
//public class SeatPersonalizationController {
//
//    @Autowired
//    private SeatPersonalizationRepository repository;
//
//    private final ObjectMapper mapper = new ObjectMapper()
//            .registerModule(new com.fasterxml.jackson.datatype.jsr310.JavaTimeModule());
//
//
//    // 🔐 1. Get ALL records (encrypted)
//    @GetMapping("/all")
//    public String getAllPersonalizationsEncrypted() throws Exception {
//
//        List<SeatPersonalization> list = repository.findAll();
//        String json = mapper.writeValueAsString(list);
//
//        return AesDecrypt.encrypt(json);
//    }
//
//    // 🔐 2. Get latest personalization by userId (encrypted)
//    @GetMapping("/user/{userId}")
//    public String getLatestByUserIdEncrypted(@PathVariable Long userId) throws Exception {
//
//        Optional<SeatPersonalization> latest =
//                repository.findAll()
//                        .stream()
//                        .filter(seat -> seat.getUserId().equals(userId))
//                        .reduce((first, second) -> second);
//
//        if (latest.isEmpty()) {
//            return AesDecrypt.encrypt("{}");
//        }
//
//        String json = mapper.writeValueAsString(latest.get());
//        return AesDecrypt.encrypt(json);
//    }
//
//    // 🟢 3. Add manually (PLAIN – internal use)
//    @PostMapping("/add")
//    public SeatPersonalization savePersonalization(
//            @RequestBody SeatPersonalization seatPersonalization) {
//        return repository.save(seatPersonalization);
//    }
//
//    // 🟢 4. Delete all
//    @DeleteMapping("/delete/all")
//    public String deleteAll() {
//        repository.deleteAll();
//        return "All seat personalization data deleted!";
//    }
//
//    // 🟢 5. Delete by userId
//    @DeleteMapping("/delete/{userId}")
//    @Transactional
//    public String deleteByUserId(@PathVariable Long userId) {
//        repository.deleteByUserId(userId);
//        return "Deleted all seat personalization records for userId: " + userId;
//    }
//
//    // 🔐 6. Get all latest by user (encrypted)
//    @GetMapping("/all-latest")
//    public String getAllLatestByUserEncrypted() throws Exception {
//
//        List<SeatPersonalization> list = repository.findAllLatestByUser();
//        String json = mapper.writeValueAsString(list);
//
//        return AesDecrypt.encrypt(json);
//    }
//}