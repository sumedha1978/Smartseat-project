//package com.example.demo.model;
//
//import jakarta.persistence.*;
//import java.time.Instant;
//
//@Entity
//public class SeatData {
//    @Id
//    @GeneratedValue(strategy = GenerationType.IDENTITY)
//    private Long id;
//
//    private Long userId;
//
//    // Suspension
//    private String suspensionCompressor1;
//    private String suspensionValve1;
//    private String suspensionCompressor1Adjustment;
//    // Lumbar
//    private String lumbarCompressor2;
//    private String lumbarValve2;
//    private String lumbarValve3;
//
//    // Climate
//    private String heater1;
//    private String heater2;
//    private String fan;
//
//    // Height and occupancy
//    private Double seatHeight;
//    private Boolean occupied;
//
//    private Instant timestamp;
//
//    // ✅ Getters & Setters
//    public Long getId() { return id; }
//    public void setId(Long id) { this.id = id; }
//
//    public Long getUserId() { return userId; }
//    public void setUserId(Long userId) { this.userId = userId; }
//
//    public String getSuspensionCompressor1() { return suspensionCompressor1; }
//    public void setSuspensionCompressor1(String suspensionCompressor1) { this.suspensionCompressor1 = suspensionCompressor1; }
//
//    public String getSuspensionValve1() { return suspensionValve1; }
//    public void setSuspensionValve1(String suspensionValve1) { this.suspensionValve1 = suspensionValve1; }
//    
//    public String getSuspensionCompressor1Adjustment() { return suspensionCompressor1Adjustment; }
//    public void setSuspensionCompressor1Adjustment(String s) { this.suspensionCompressor1Adjustment = s; }
//
//    public String getLumbarCompressor2() { return lumbarCompressor2; }
//    public void setLumbarCompressor2(String lumbarCompressor2) { this.lumbarCompressor2 = lumbarCompressor2; }
//
//    public String getLumbarValve2() { return lumbarValve2; }
//    public void setLumbarValve2(String lumbarValve2) { this.lumbarValve2 = lumbarValve2; }
//
//    public String getLumbarValve3() { return lumbarValve3; }
//    public void setLumbarValve3(String lumbarValve3) { this.lumbarValve3 = lumbarValve3; }
//
//    public String getHeater1() { return heater1; }
//    public void setHeater1(String heater1) { this.heater1 = heater1; }
//
//    public String getHeater2() { return heater2; }
//    public void setHeater2(String heater2) { this.heater2 = heater2; }
//
//    public String getFan() { return fan; }
//    public void setFan(String fan) { this.fan = fan; }
//
//    public Double getSeatHeight() { return seatHeight; }
//    public void setSeatHeight(Double seatHeight) { this.seatHeight = seatHeight; }
//
//    public Boolean getOccupied() { return occupied; }
//    public void setOccupied(Boolean occupied) { this.occupied = occupied; }
//
//    public Instant getTimestamp() { return timestamp; }
//    public void setTimestamp(Instant timestamp) { this.timestamp = timestamp; }
//}




package com.example.demo.model;

import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.Instant;

@Entity
@Data
@NoArgsConstructor
@AllArgsConstructor
public class SeatData {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;
    @Column(nullable = false)
    private Boolean userLoggedIn = false;

    // Session-scoped flag: has the user LOADED / APPLIED their saved
    // personalization in the current login (JWT) session?
    //   • reset to false on login          → fresh session
    //   • set true when the profile is fetched (loaded) or (re)saved
    // Comfort status uses this so that an occupied seat whose profile has NOT
    // been loaded shows "Adjust the seat" instead of a stale telemetry match.
    // Left nullable (defaults to false) so ddl-auto=update can add the column
    // to a table that already has rows without a NOT NULL violation.
    private Boolean personalizationLoaded = false;

    private Long userId;
//    @ManyToOne
//    @JoinColumn(name = "seat_id")
//    private Seat seat;
    // Suspension
    private String suspensionCompressor1;
    private String suspensionValve1;
    private String suspensionCompressor1Adjustment;

    // Lumbar
    private String lumbarCompressor2;
    private String lumbarValve2;
    private String lumbarValve3;

    // Climate
    private String heater1;
    private String heater2;
    private String fan;

    // Height & occupancy
    private Double seatHeight;
    private Boolean occupied;
    
    //ECU1 ECU2 
    private String hw1Status;
    private String hw2Status;

    private Instant timestamp;

    // -----------------------------------------
    // NEW EVENT COUNTERS (auto maintained)
    // -----------------------------------------

    // Suspension counters
    private Long suspCompressorOnCount;
    private Long suspCompressorOffCount;
    private Long suspValveOnCount;
    private Long suspValveOffCount;
    private Long suspAdjustOnCount;
    private Long suspAdjustOffCount;

    // Lumbar counters
    private Long lumbarCompressorOnCount;
    private Long lumbarCompressorOffCount;
    private Long lumbarValve2OnCount;
    private Long lumbarValve2OffCount;
    private Long lumbarValve3OnCount;
    private Long lumbarValve3OffCount;

    // Fan counters
    private Long fanOnCount;
    private Long fanOffCount;

    // Heater counters


    // Heater counters
    private Long heaterLowOnCount;    // heater1 ON events
    private Long heaterHighOnCount;   // heater2 ON events
    private Long heaterLowOffCount;   // heater1 OFF events
    private Long heaterHighOffCount;  // heater2 OFF events
    private Long heaterOffCount;      // overall OFF events (kept for backward compatibility / combined view)
}