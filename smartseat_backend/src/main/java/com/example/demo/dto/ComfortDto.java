//package com.example.demo.dto;
//
//import lombok.AllArgsConstructor;
//import lombok.Data;
//import lombok.NoArgsConstructor;
//
//@Data
//@NoArgsConstructor
//@AllArgsConstructor
//public class ComfortDto {
//
//    private int comfortScore;
//    private double comfortIndex;
//    private String status;
//
//    public static ComfortDto inactive() {
//        return new ComfortDto(0, 0.0, "INACTIVE");
//    }
//
//    // Seat empty / no telemetry — nothing meaningful to report.
//    public static ComfortDto unknown() {
//        return new ComfortDto(0, 0.0, "UNKNOWN");
//    }
//
//    // Occupied, profile EXISTS but has not been loaded/applied this session
//    // (or the seat has drifted) — prompt the user to adjust / load their seat.
//    public static ComfortDto adjustSeat() {
//        return new ComfortDto(0, 0.0, "ADJUST_SEAT");
//    }
//
//    // No saved personalization at all (brand-new user) — prompt them to set
//    // one up. Distinct from ADJUST_SEAT so the app can say "Personalise your
//    // seat" vs "Adjust the seat".
//    public static ComfortDto personalizeSeat() {
//        return new ComfortDto(0, 0.0, "PERSONALIZE_SEAT");
//    }
//}



package com.example.demo.dto;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@NoArgsConstructor
@AllArgsConstructor
public class ComfortDto {

    private int comfortScore;
    private double comfortIndex;
    private String status;

    public static ComfortDto inactive() {
        return new ComfortDto(0, 0.0, "INACTIVE");
    }

    // Seat empty / no telemetry — nothing meaningful to report.
    public static ComfortDto unknown() {
        return new ComfortDto(0, 0.0, "UNKNOWN");
    }

    // Occupied, profile EXISTS but has not been loaded/applied this session
    // (or the seat has drifted) — prompt the user to adjust / load their seat.
    public static ComfortDto adjustSeat() {
        return new ComfortDto(0, 0.0, "ADJUST_SEAT");
    }

    // No saved personalization at all (brand-new user) — prompt them to set
    // one up. Distinct from ADJUST_SEAT so the app can say "Personalise your
    // seat" vs "Adjust the seat".
    public static ComfortDto personalizeSeat() {
        return new ComfortDto(0, 0.0, "PERSONALIZE_SEAT");
    }
}