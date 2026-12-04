//package com.example.demo.controller;
//
//import com.example.demo.config.JwtUtil;
//import com.example.demo.dto.AuthResponse;
//import com.example.demo.model.AuthRequest;
//import com.example.demo.model.Role;
//import com.example.demo.model.SeatData;
//import com.example.demo.model.User;
//import com.example.demo.repo.SeatDataRepository;
//import com.example.demo.repo.UserRepository;
//import com.example.demo.service.ComfortUsageService;
//import com.example.demo.service.UserService;
//import org.springframework.beans.factory.annotation.Autowired;
//import org.springframework.http.HttpStatus;
//import org.springframework.http.ResponseEntity;
//import org.springframework.security.authentication.AuthenticationManager;
//import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
//import org.springframework.security.core.Authentication;
//import org.springframework.security.core.AuthenticationException;
//import org.springframework.security.crypto.password.PasswordEncoder;
//import org.springframework.web.bind.annotation.*;
//
//import java.util.Map;
//import java.util.Optional;
//
//@CrossOrigin(origins = "*", allowedHeaders = "*")
//@RestController
//@RequestMapping("/auth")
//public class AuthController {
//
//    @Autowired
//    private AuthenticationManager authenticationManager;
//
//    @Autowired
//    private UserService userService;
//
//    @Autowired
//    private UserRepository userRepository;
//
//    @Autowired
//    private PasswordEncoder passwordEncoder;
//
//    @Autowired
//    private JwtUtil jwtUtil;
//
//    @Autowired
//    private SeatDataRepository seatDataRepo;
//
//    @Autowired
//    private ComfortUsageService comfortUsageService;
//
//    // ---------------- LOGIN ----------------
//    @PostMapping("/login")
//    public ResponseEntity<?> login(@RequestBody AuthRequest authRequest) {
//        try {
//            Authentication authenticate = authenticationManager.authenticate(
//                    new UsernamePasswordAuthenticationToken(authRequest.getUsername(), authRequest.getPassword())
//            );
//
//            if (authenticate.isAuthenticated()) {
//                User user = userService.getUserByUsername(authRequest.getUsername());
//                if (user == null) {
//                    return ResponseEntity.status(HttpStatus.UNAUTHORIZED).body("User not found");
//                }
//
//                if (user.getRole() == null) user.setRole(Role.USER); // safety
//
//                String jwt;
//                try {
//                    jwt = jwtUtil.generateToken(
//                            user.getId(),
//                            user.getUsername(),
//                            user.getEmail(),
//                            user.getRole().name()
//                    );
//                } catch (Exception e) {
//                    return ResponseEntity.status(HttpStatus.INTERNAL_SERVER_ERROR)
//                            .body("Error generating token: " + e.getMessage());
//                }
//
//                // Fresh login starts a new JWT session: mark the seat logged-in
//                // and RESET personalizationLoaded=false so comfort shows
//                // "Adjust the seat" until the user loads their profile again.
//                try {
//                    SeatData latest =
//                            seatDataRepo.findTop1ByUserIdOrderByTimestampDesc(user.getId());
//                    if (latest != null) {
//                        latest.setUserLoggedIn(true);
//                        latest.setPersonalizationLoaded(false);
//                        seatDataRepo.save(latest);
//                    }
//                    // Refresh the persisted comfort immediately so any stored /
//                    // last-value read reflects the fresh session (not a stale
//                    // IDEAL_COMFORT from before).
//                    comfortUsageService.persistComfort(user.getId());
//                } catch (Exception e) {
//                    // Never block login because of a seat-state update.
//                    System.err.println("⚠ Failed to reset seat session state on login: "
//                            + e.getMessage());
//                }
//
//                // Return as JSON: {"JWT_token": "<token>"}
//                return ResponseEntity.ok(Map.of("JWT_token", jwt));
//
//            } else {
//                return ResponseEntity.status(HttpStatus.UNAUTHORIZED).body("Invalid credentials");
//            }
//
//        } catch (AuthenticationException e) {
//            return ResponseEntity.status(HttpStatus.UNAUTHORIZED).body("Invalid credentials");
//        }
//    }
//
//
//    // ---------------- REGISTER ----------------
//    @PostMapping("/register")
//    public ResponseEntity<?> register(@RequestBody User user) {
//        if (userService.getUserByUsername(user.getEmail()) != null) {
//            return ResponseEntity.status(HttpStatus.CONFLICT).body("Email already registered");
//        }
//
//        // Set default role; encoding is handled in UserService.createUser
//        if (user.getRole() == null) user.setRole(Role.USER);
//        userService.createUser(user);
//
//        return ResponseEntity.ok("User registered successfully");
//    }
//
//    // ---------------- FORGET PASSWORD ----------------
//    @PostMapping("/forgetPassword")
//    public ResponseEntity<?> forgetPassword(@RequestParam String email, @RequestParam String password) {
//        Optional<User> userInfo = userRepository.findByEmail(email.trim());
//        if (userInfo.isPresent()) {
//            User user = userInfo.get();
//            user.setPassword(passwordEncoder.encode(password));
//            userRepository.save(user);
//            return ResponseEntity.ok("Password changed successfully");
//        } else {
//            return ResponseEntity.status(HttpStatus.NOT_FOUND).body("User not found");
//        }
//    }
// // ---------------- LOGOUT ----------------
//    @PostMapping("/logout")
//    public ResponseEntity<?> logout(@RequestHeader("Authorization") String authHeader) {
//        if (authHeader == null || !authHeader.startsWith("Bearer ")) {
//            return ResponseEntity.status(HttpStatus.BAD_REQUEST).body("Invalid token");
//        }
//
//        // Mark the operator's seat as logged-out / unoccupied so comfort and
//        // occupancy views correctly show an inactive session after logout.
//        try {
//            String token = authHeader.substring(7);
//            Long userId = jwtUtil.getUserIdFromToken(token);
//            if (userId != null) {
//                SeatData latest =
//                        seatDataRepo.findTop1ByUserIdOrderByTimestampDesc(userId);
//                if (latest != null) {
//                    latest.setUserLoggedIn(false);
//                    latest.setOccupied(false);
//                    // End of session: the profile is no longer "loaded".
//                    latest.setPersonalizationLoaded(false);
//                    seatDataRepo.save(latest);
//                }
//                // Record the post-logout comfort right away so history / last
//                // value no longer reports the pre-logout IDEAL_COMFORT.
//                comfortUsageService.persistComfort(userId);
//            }
//        } catch (Exception e) {
//            // Logout must always succeed even if the seat update fails.
//            System.err.println("⚠ Failed to reset seat state on logout: " + e.getMessage());
//        }
//
//        return ResponseEntity.ok("Logout successful");
//    }
//
//    
//}






package com.example.demo.controller;

import com.example.demo.config.JwtUtil;
import com.example.demo.dto.AuthResponse;
import com.example.demo.model.AuthRequest;
import com.example.demo.model.Role;
import com.example.demo.model.SeatData;
import com.example.demo.model.User;
import com.example.demo.repo.SeatDataRepository;
import com.example.demo.repo.UserRepository;
import com.example.demo.service.ComfortUsageService;
import com.example.demo.service.UserService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.authentication.AuthenticationManager;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.AuthenticationException;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.web.bind.annotation.*;

import java.util.Map;
import java.util.Optional;

@CrossOrigin(origins = "*", allowedHeaders = "*")
@RestController
@RequestMapping("/auth")
public class AuthController {

    @Autowired
    private AuthenticationManager authenticationManager;

    @Autowired
    private UserService userService;

    @Autowired
    private UserRepository userRepository;

    @Autowired
    private PasswordEncoder passwordEncoder;

    @Autowired
    private JwtUtil jwtUtil;

    @Autowired
    private SeatDataRepository seatDataRepo;

    @Autowired
    private ComfortUsageService comfortUsageService;

    // ---------------- LOGIN ----------------
    @PostMapping("/login")
    public ResponseEntity<?> login(@RequestBody AuthRequest authRequest) {
        try {
            Authentication authenticate = authenticationManager.authenticate(
                    new UsernamePasswordAuthenticationToken(authRequest.getUsername(), authRequest.getPassword())
            );

            if (authenticate.isAuthenticated()) {
                User user = userService.getUserByUsername(authRequest.getUsername());
                if (user == null) {
                    return ResponseEntity.status(HttpStatus.UNAUTHORIZED).body("User not found");
                }

                if (user.getRole() == null) user.setRole(Role.USER); // safety

                String jwt;
                try {
                    jwt = jwtUtil.generateToken(
                            user.getId(),
                            user.getUsername(),
                            user.getEmail(),
                            user.getRole().name()
                    );
                } catch (Exception e) {
                    return ResponseEntity.status(HttpStatus.INTERNAL_SERVER_ERROR)
                            .body("Error generating token: " + e.getMessage());
                }

                // Fresh login starts a new JWT session: mark the seat logged-in
                // and RESET personalizationLoaded=false so comfort shows
                // "Adjust the seat" until the user loads their profile again.
                try {
                    SeatData latest =
                            seatDataRepo.findTop1ByUserIdOrderByTimestampDesc(user.getId());
                    if (latest != null) {
                        latest.setUserLoggedIn(true);
                        latest.setPersonalizationLoaded(false);
                        seatDataRepo.save(latest);
                    }
                    // Refresh the persisted comfort immediately so any stored /
                    // last-value read reflects the fresh session (not a stale
                    // IDEAL_COMFORT from before).
                    comfortUsageService.persistComfort(user.getId());
                } catch (Exception e) {
                    // Never block login because of a seat-state update.
                    System.err.println("⚠ Failed to reset seat session state on login: "
                            + e.getMessage());
                }

                // Return as JSON: {"JWT_token": "<token>"}
                return ResponseEntity.ok(Map.of("JWT_token", jwt));

            } else {
                return ResponseEntity.status(HttpStatus.UNAUTHORIZED).body("Invalid credentials");
            }

        } catch (AuthenticationException e) {
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED).body("Invalid credentials");
        }
    }


    // ---------------- REGISTER ----------------
    @PostMapping("/register")
    public ResponseEntity<?> register(@RequestBody User user) {
        if (userService.getUserByUsername(user.getEmail()) != null) {
            return ResponseEntity.status(HttpStatus.CONFLICT).body("Email already registered");
        }

        // Set default role; encoding is handled in UserService.createUser
        if (user.getRole() == null) user.setRole(Role.USER);
        userService.createUser(user);

        return ResponseEntity.ok("User registered successfully");
    }

    // ---------------- FORGET PASSWORD ----------------
    @PostMapping("/forgetPassword")
    public ResponseEntity<?> forgetPassword(@RequestParam String email, @RequestParam String password) {
        Optional<User> userInfo = userRepository.findByEmail(email.trim());
        if (userInfo.isPresent()) {
            User user = userInfo.get();
            user.setPassword(passwordEncoder.encode(password));
            userRepository.save(user);
            return ResponseEntity.ok("Password changed successfully");
        } else {
            return ResponseEntity.status(HttpStatus.NOT_FOUND).body("User not found");
        }
    }
 // ---------------- LOGOUT ----------------
    @PostMapping("/logout")
    public ResponseEntity<?> logout(@RequestHeader("Authorization") String authHeader) {
        if (authHeader == null || !authHeader.startsWith("Bearer ")) {
            return ResponseEntity.status(HttpStatus.BAD_REQUEST).body("Invalid token");
        }

        // Mark the operator's seat as logged-out / unoccupied so comfort and
        // occupancy views correctly show an inactive session after logout.
        try {
            String token = authHeader.substring(7);
            Long userId = jwtUtil.getUserIdFromToken(token);
            if (userId != null) {
                SeatData latest =
                        seatDataRepo.findTop1ByUserIdOrderByTimestampDesc(userId);
                if (latest != null) {
                    latest.setUserLoggedIn(false);
                    latest.setOccupied(false);
                    // End of session: the profile is no longer "loaded".
                    latest.setPersonalizationLoaded(false);
                    seatDataRepo.save(latest);
                }
                // Record the post-logout comfort right away so history / last
                // value no longer reports the pre-logout IDEAL_COMFORT.
                comfortUsageService.persistComfort(userId);
            }
        } catch (Exception e) {
            // Logout must always succeed even if the seat update fails.
            System.err.println("⚠ Failed to reset seat state on logout: " + e.getMessage());
        }

        return ResponseEntity.ok("Logout successful");
    }

    
}