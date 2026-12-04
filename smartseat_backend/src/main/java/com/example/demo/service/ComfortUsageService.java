//package com.example.demo.service;
//
//import java.time.LocalDateTime;
//import java.util.List;
//import java.util.Optional;
//
//import org.springframework.beans.factory.annotation.Autowired;
//import org.springframework.stereotype.Service;
//
//import com.example.demo.dto.ComfortDto;
//import com.example.demo.model.ComfortUsage;
//import com.example.demo.model.SeatData;
//import com.example.demo.model.SeatPersonalization;
//import com.example.demo.repo.ComfortUsageRepository;
//import com.example.demo.repo.SeatDataRepository;
//import com.example.demo.repo.SeatPersonalizationRepository;
//
//@Service
//public class ComfortUsageService {
//
//    // Repos used to (re)compute and persist a user's current comfort so that
//    // EVERY read path (live endpoint, history, last-score) stays in sync.
//    @Autowired private SeatDataRepository seatDataRepo;
//    @Autowired private SeatPersonalizationRepository personalizationRepo;
//    @Autowired private ComfortUsageRepository comfortUsageRepo;
//
//    // -------------------------------
//    // CONFIGURABLE WEIGHTS (sum to 1.0)
//    // -------------------------------
//    private static final double WEIGHT_PREFERENCE = 0.60;
//    private static final double WEIGHT_STABILITY  = 0.20;
//    private static final double WEIGHT_HEIGHT     = 0.10;
//    private static final double WEIGHT_PENALTY    = 0.10;
//
//    // Max penalty cap (on a 0–1 scale, before weighting)
//    private static final double MAX_PENALTY = 1.0;
//
//    // -------------------------------
//    // MAIN METHOD
//    // -------------------------------
//    // PER-OPERATOR comfort (individual seat view).
//    //
//    // Status priority:
//    //   1. no saved personalization (brand-new user)  → PERSONALIZE_SEAT
//    //        (a setup prompt — shown regardless of occupancy, since there is
//    //         nothing to compare against and the user must set one up first)
//    //   2. no telemetry / empty seat (not occupied)    → UNKNOWN
//    //   3. occupied, profile exists but NOT loaded      → ADJUST_SEAT
//    //        (fresh login, or after logout→login: do NOT trust a stale match)
//    //   4. occupied, profile loaded this session        → match-based:
//    //        full match = IDEAL_COMFORT; drift after manual changes degrades
//    //        the status until the user saves a new personalization.
//    public ComfortDto calculateComfort(SeatData data, SeatPersonalization pref) {
//
//        // No personalization on record → always prompt to personalise. This is
//        // a setup state, not a comfort reading, so it is checked before the
//        // occupancy gate (a brand-new user has no telemetry yet either).
//        if (pref == null) {
//            return ComfortDto.personalizeSeat();
//        }
//
//        // No telemetry row at all → nothing to report.
//        if (data == null) {
//            return ComfortDto.unknown();
//        }
//
//        // Occupancy is the master gate for an EXISTING profile. An empty seat
//        // is UNKNOWN regardless of login state — this is what stops a
//        // logged-out / vacated seat from showing a stale IDEAL_COMFORT.
//        if (!isOccupied(data)) {
//            return ComfortDto.unknown();
//        }
//
//        // Personalization exists but has NOT been loaded/applied in the current
//        // session (fresh login, or after logout→login). We deliberately do NOT
//        // trust a stale telemetry match here — the user must load their profile
//        // first, so surface "Adjust the seat".
//        if (!Boolean.TRUE.equals(data.getPersonalizationLoaded())) {
//            return ComfortDto.adjustSeat();
//        }
//
//        // Occupied + profile loaded → compare live seat to the LATEST saved
//        // personalization.
//        return computeIndex(data, pref);
//    }
//
//    // -------------------------------------------------------------------------
//    // RECOMPUTE + PERSIST a user's current comfort. Called after telemetry /
//    // personalization changes AND on login/logout, so the stored score+status
//    // never lags reality (e.g. a logout immediately records UNKNOWN instead of
//    // leaving the last IDEAL_COMFORT row behind). Returns the computed DTO.
//    // -------------------------------------------------------------------------
//    public ComfortDto persistComfort(Long userId) {
//        if (userId == null) return ComfortDto.unknown();
//
//        SeatData data = seatDataRepo.findTop1ByUserIdOrderByTimestampDesc(userId);
//        SeatPersonalization pref = personalizationRepo
//                .findTopByUserIdOrderByIdDesc(userId)
//                .orElse(null);
//
//        ComfortDto dto = calculateComfort(data, pref);
//
//        ComfortUsage usage = new ComfortUsage();
//        usage.setUserId(userId);
//        usage.setComfortIndex(dto.getComfortIndex());
//        usage.setComfortScore(dto.getComfortScore());
//        usage.setStatus(dto.getStatus());
//        usage.setTimestamp(LocalDateTime.now());
//        comfortUsageRepo.save(usage);
//
//        return dto;
//    }
//
//    // Raw match-based comfort (no gating). Only reached from calculateComfort
//    // once the occupancy + profile-loaded gates have already passed, so callers
//    // never see this for an empty / unloaded seat.
//    private ComfortDto computeIndex(SeatData data, SeatPersonalization pref) {
//
//        if (data == null || pref == null) {
//            return new ComfortDto(0, 0.0, "UNKNOWN");
//        }
//
//        // Comfort index = PURELY how closely the live seat matches the user's
//        // saved personalization. It is the fraction of monitored actuators
//        // whose ON/OFF state equals the saved preference (0.0 – 1.0).
//        // Stability, height and adjustment-penalty factors are intentionally
//        // not included.
//        double comfortIndex = clamp(computePreferenceScore(data, pref));
//
//        int score = mapScore(comfortIndex);
//        String status = mapStatus(score);
//
//        return new ComfortDto(score, comfortIndex, status);
//    }
//
//    // -------------------------------
//    // VALIDATION
//    // -------------------------------
//    // Occupancy is the single gate for the per-operator view. Only a seat that
//    // is explicitly reported occupied (occupied == TRUE) is considered active;
//    // a false OR unknown/null occupancy is treated as empty → UNKNOWN. This is
//    // intentionally stricter than before: comfort is only shown for a seat we
//    // can confirm someone is sitting in.
//    private boolean isOccupied(SeatData data) {
//        return data != null && Boolean.TRUE.equals(data.getOccupied());
//    }
//
//    // True only for real, match-based comfort readings (occupied + loaded).
//    // The setup / empty states (UNKNOWN, ADJUST_SEAT, PERSONALIZE_SEAT,
//    // INACTIVE) are excluded from the fleet average.
//    private boolean isActiveComfort(String status) {
//        if (status == null) return false;
//        switch (status) {
//            case "IDEAL_COMFORT":
//            case "COMFORTABLE":
//            case "ADJUSTING":
//            case "UNSTABLE":
//            case "DISCOMFORT":
//                return true;
//            default:
//                return false;
//        }
//    }
//
//    // -------------------------------
//    // PREFERENCE SCORE (0 → 1)
//    // Measures how well current seat
//    // state matches user preferences
//    // -------------------------------
//    private double computePreferenceScore(SeatData d, SeatPersonalization p) {
//
//        int total = 8;
//        int match = 0;
//
//        match += match(onOff(d.getSuspensionCompressor1()), p.getSuspensionCompressorActive());
//        match += match(onOff(d.getSuspensionValve1()), p.getSuspensionValveActive());
//        match += match(onOff(d.getLumbarCompressor2()), p.getLumbarCompressorActive());
//        match += match(onOff(d.getLumbarValve2()), p.getLumbarValve1Active());
//        match += match(onOff(d.getLumbarValve3()), p.getLumbarValve2Active());
//        match += match(onOff(d.getHeater1()), p.getClimateHeater1Active());
//        match += match(onOff(d.getHeater2()), p.getClimateHeater2Active());
//        match += match(onOff(d.getFan()), p.getClimateFanOn());
//
//        return (double) match / total;
//    }
//
//    private int match(int actual, int expected) {
//        return actual == expected ? 1 : 0;
//    }
//
//    // -------------------------------------------
//    // ADJUSTMENT PENALTY (0 → 1, normalized)
//    // More adjustments = higher penalty = less comfort
//    // -------------------------------------------
//    private double computeAdjustmentPenalty(SeatData d) {
//
//        long adjustments =
//                safe(d.getSuspCompressorOnCount()) +
//                safe(d.getSuspValveOnCount()) +
//                safe(d.getLumbarCompressorOnCount()) +
//                safe(d.getLumbarValve2OnCount()) +
//                safe(d.getLumbarValve3OnCount());
//
//        // Log-based scaling normalized to 0–1 range
//        // log1p(20)/3 ≈ 1.0, so ~20 adjustments → full penalty
//        double penalty = Math.log1p(adjustments) / Math.log1p(20);
//
//        return Math.min(penalty, MAX_PENALTY);
//    }
//
//    // -------------------------------------------
//    // STABILITY SCORE (0 → 1, normalized)
//    // Fewer adjustments = more stable = higher score
//    // -------------------------------------------
//    private double computeStabilityScore(SeatData d) {
//
//        long adjustments =
//                safe(d.getSuspCompressorOnCount()) +
//                safe(d.getSuspValveOnCount()) +
//                safe(d.getLumbarCompressorOnCount());
//
//        if (adjustments <= 2) return 1.0;   // Very stable
//        if (adjustments <= 5) return 0.7;   // Moderately stable
//        if (adjustments <= 10) return 0.4;  // Somewhat unstable
//
//        return 0.1;                         // Highly unstable
//    }
//
//    // -------------------------------------------
//    // HEIGHT SCORE (0 → 1, normalized)
//    // Ideal range gets highest score
//    // -------------------------------------------
//    private double computeHeightScore(Double h) {
//
//        if (h == null) return 0.5;          // No data — neutral score
//
//        if (h >= 45 && h <= 55) return 1.0; // Ideal range
//        if (h >= 40 && h <= 60) return 0.7; // Acceptable range
//        if (h >= 35 && h <= 65) return 0.4; // Marginal
//
//        return 0.1;                         // Poor
//    }
//
//    // -------------------------------
//    // FINAL SCORE COMPUTATION
//    // Formula: weighted sum of positives minus weighted penalty
//    // All component scores are on 0–1 scale
//    // -------------------------------
//    private double computeFinalScore(
//            double preference,
//            double stability,
//            double height,
//            double penalty) {
//
//        double score =
//                (preference * WEIGHT_PREFERENCE) +
//                (stability  * WEIGHT_STABILITY)  +
//                (height     * WEIGHT_HEIGHT)     -
//                (penalty    * WEIGHT_PENALTY);
//
//        return clamp(score);
//    }
//
//    private double clamp(double value) {
//        return Math.max(0.0, Math.min(1.0, value));
//    }
//
//    // -------------------------------
//    // SCORE → LEVEL
//    // -------------------------------
//    private int mapScore(double index) {
//
//        if (index >= 0.85) return 5;
//        if (index >= 0.70) return 4;
//        if (index >= 0.55) return 3;
//        if (index >= 0.40) return 2;
//
//        return 1;
//    }
//
//    // -------------------------------
//    // LEVEL → STATUS
//    // -------------------------------
//    private String mapStatus(int score) {
//
//        switch (score) {
//            case 5: return "IDEAL_COMFORT";
//            case 4: return "COMFORTABLE";
//            case 3: return "ADJUSTING";
//            case 2: return "UNSTABLE";
//            case 1: return "DISCOMFORT";
//            default: return "UNKNOWN";
//        }
//    }
//
//    // -------------------------------
//    // ADMIN OVERALL
//    // -------------------------------
//    public ComfortDto calculateAdminOverallComfort(
//            List<SeatData> seatDataList,
//            List<SeatPersonalization> prefList) {
//
//        if (seatDataList == null || seatDataList.isEmpty()) {
//            return new ComfortDto(0, 0, "UNKNOWN");
//        }
//
//        double totalIndex = 0;
//        int count = 0;
//
//        for (SeatData data : seatDataList) {
//
//            if (data == null || data.getUserId() == null) {
//                continue;
//            }
//
//            // Pick the LATEST personalization for this user (highest id),
//            // so repeated personalizations use the most recent settings.
//            Optional<SeatPersonalization> prefOpt =
//                    prefList.stream()
//                            .filter(p -> p.getUserId() != null
//                                    && p.getUserId().equals(data.getUserId()))
//                            .max((a, b) -> Long.compare(
//                                    a.getId() == null ? 0L : a.getId(),
//                                    b.getId() == null ? 0L : b.getId()));
//
//            if (!prefOpt.isPresent()) continue;
//
//            // Fleet overall now uses the SAME gated per-seat logic as the
//            // individual view: a seat only contributes if it is occupied AND
//            // its profile is loaded this session (i.e. it yields a real
//            // match-based reading). Empty / logged-out / not-loaded seats are
//            // skipped instead of dragging a stale IDEAL_COMFORT into the average.
//            ComfortDto dto = calculateComfort(data, prefOpt.get());
//
//            if (!isActiveComfort(dto.getStatus())) {
//                continue;
//            }
//
//            totalIndex += dto.getComfortIndex();
//            count++;
//        }
//
//        if (count == 0) {
//            return new ComfortDto(0, 0, "UNKNOWN");
//        }
//
//        double avgIndex = totalIndex / count;
//
//        return new ComfortDto(
//                mapScore(avgIndex),
//                avgIndex,
//                mapStatus(mapScore(avgIndex))
//        );
//    }
//
//    // -------------------------------
//    // UTILITIES
//    // -------------------------------
//    private int onOff(String v) {
//        if (v == null) return 0;
//        if (v.equalsIgnoreCase("ON") || v.equalsIgnoreCase("ACTIVE")) return 1;
//        try {
//            return Integer.parseInt(v.trim()) > 0 ? 1 : 0;
//        } catch (NumberFormatException e) {
//            return 0;
//        }
//    }
//
//    private long safe(Long v) {
//        return v == null ? 0 : v;
//    }
//}








package com.example.demo.service;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import com.example.demo.dto.ComfortDto;
import com.example.demo.model.ComfortUsage;
import com.example.demo.model.SeatData;
import com.example.demo.model.SeatPersonalization;
import com.example.demo.repo.ComfortUsageRepository;
import com.example.demo.repo.SeatDataRepository;
import com.example.demo.repo.SeatPersonalizationRepository;

@Service
public class ComfortUsageService {

    // Repos used to (re)compute and persist a user's current comfort so that
    // EVERY read path (live endpoint, history, last-score) stays in sync.
    @Autowired private SeatDataRepository seatDataRepo;
    @Autowired private SeatPersonalizationRepository personalizationRepo;
    @Autowired private ComfortUsageRepository comfortUsageRepo;

    // -------------------------------
    // CONFIGURABLE WEIGHTS (sum to 1.0)
    // -------------------------------
    private static final double WEIGHT_PREFERENCE = 0.60;
    private static final double WEIGHT_STABILITY  = 0.20;
    private static final double WEIGHT_HEIGHT     = 0.10;
    private static final double WEIGHT_PENALTY    = 0.10;

    // Max penalty cap (on a 0–1 scale, before weighting)
    private static final double MAX_PENALTY = 1.0;

    // -------------------------------
    // MAIN METHOD
    // -------------------------------
    // PER-OPERATOR comfort (individual seat view).
    //
    // Status priority:
    //   1. no saved personalization (brand-new user)  → PERSONALIZE_SEAT
    //        (a setup prompt — shown regardless of occupancy, since there is
    //         nothing to compare against and the user must set one up first)
    //   2. no telemetry / empty seat (not occupied)    → UNKNOWN
    //   3. occupied, profile exists but NOT loaded      → ADJUST_SEAT
    //        (fresh login, or after logout→login: do NOT trust a stale match)
    //   4. occupied, profile loaded this session        → match-based:
    //        full match = IDEAL_COMFORT; drift after manual changes degrades
    //        the status until the user saves a new personalization.
    public ComfortDto calculateComfort(SeatData data, SeatPersonalization pref) {

        // No personalization on record → always prompt to personalise. This is
        // a setup state, not a comfort reading, so it is checked before the
        // occupancy gate (a brand-new user has no telemetry yet either).
        if (pref == null) {
            return ComfortDto.personalizeSeat();
        }

        // No telemetry row at all → nothing to report.
        if (data == null) {
            return ComfortDto.unknown();
        }

        // Occupancy is the master gate for an EXISTING profile. An empty seat
        // is UNKNOWN regardless of login state — this is what stops a
        // logged-out / vacated seat from showing a stale IDEAL_COMFORT.
        if (!isOccupied(data)) {
            return ComfortDto.unknown();
        }

        // Personalization exists but has NOT been loaded/applied in the current
        // session (fresh login, or after logout→login). We deliberately do NOT
        // trust a stale telemetry match here — the user must load their profile
        // first, so surface "Adjust the seat".
        if (!Boolean.TRUE.equals(data.getPersonalizationLoaded())) {
            return ComfortDto.adjustSeat();
        }

        // Occupied + profile loaded → compare live seat to the LATEST saved
        // personalization.
        return computeIndex(data, pref);
    }

    // -------------------------------------------------------------------------
    // RECOMPUTE + PERSIST a user's current comfort. Called after telemetry /
    // personalization changes AND on login/logout, so the stored score+status
    // never lags reality (e.g. a logout immediately records UNKNOWN instead of
    // leaving the last IDEAL_COMFORT row behind). Returns the computed DTO.
    // -------------------------------------------------------------------------
    public ComfortDto persistComfort(Long userId) {
        if (userId == null) return ComfortDto.unknown();

        SeatData data = seatDataRepo.findTop1ByUserIdOrderByTimestampDesc(userId);
        SeatPersonalization pref = personalizationRepo
                .findTopByUserIdOrderByIdDesc(userId)
                .orElse(null);

        ComfortDto dto = calculateComfort(data, pref);

        ComfortUsage usage = new ComfortUsage();
        usage.setUserId(userId);
        usage.setComfortIndex(dto.getComfortIndex());
        usage.setComfortScore(dto.getComfortScore());
        usage.setStatus(dto.getStatus());
        usage.setTimestamp(LocalDateTime.now());
        comfortUsageRepo.save(usage);

        return dto;
    }

    // Raw match-based comfort (no gating). Only reached from calculateComfort
    // once the occupancy + profile-loaded gates have already passed, so callers
    // never see this for an empty / unloaded seat.
    private ComfortDto computeIndex(SeatData data, SeatPersonalization pref) {

        if (data == null || pref == null) {
            return new ComfortDto(0, 0.0, "UNKNOWN");
        }

        // Comfort index = PURELY how closely the live seat matches the user's
        // saved personalization. It is the fraction of monitored actuators
        // whose ON/OFF state equals the saved preference (0.0 – 1.0).
        // Stability, height and adjustment-penalty factors are intentionally
        // not included.
        double comfortIndex = clamp(computePreferenceScore(data, pref));

        int score = mapScore(comfortIndex);
        String status = mapStatus(score);

        return new ComfortDto(score, comfortIndex, status);
    }

    // -------------------------------
    // VALIDATION
    // -------------------------------
    // Occupancy is the single gate for the per-operator view. Only a seat that
    // is explicitly reported occupied (occupied == TRUE) is considered active;
    // a false OR unknown/null occupancy is treated as empty → UNKNOWN. This is
    // intentionally stricter than before: comfort is only shown for a seat we
    // can confirm someone is sitting in.
    private boolean isOccupied(SeatData data) {
        return data != null && Boolean.TRUE.equals(data.getOccupied());
    }

    // True only for real, match-based comfort readings (occupied + loaded).
    // The setup / empty states (UNKNOWN, ADJUST_SEAT, PERSONALIZE_SEAT,
    // INACTIVE) are excluded from the fleet average.
    private boolean isActiveComfort(String status) {
        if (status == null) return false;
        switch (status) {
            case "IDEAL_COMFORT":
            case "COMFORTABLE":
            case "ADJUSTING":
            case "UNSTABLE":
            case "DISCOMFORT":
                return true;
            default:
                return false;
        }
    }

    // -------------------------------
    // PREFERENCE SCORE (0 → 1)
    // Measures how well current seat
    // state matches user preferences
    // -------------------------------
    private double computePreferenceScore(SeatData d, SeatPersonalization p) {

        int total = 8;
        int match = 0;

        match += match(onOff(d.getSuspensionCompressor1()), p.getSuspensionCompressorActive());
        match += match(onOff(d.getSuspensionValve1()), p.getSuspensionValveActive());
        match += match(onOff(d.getLumbarCompressor2()), p.getLumbarCompressorActive());
        match += match(onOff(d.getLumbarValve2()), p.getLumbarValve1Active());
        match += match(onOff(d.getLumbarValve3()), p.getLumbarValve2Active());
        match += match(onOff(d.getHeater1()), p.getClimateHeater1Active());
        match += match(onOff(d.getHeater2()), p.getClimateHeater2Active());
        match += match(onOff(d.getFan()), p.getClimateFanOn());

        return (double) match / total;
    }

    private int match(int actual, int expected) {
        return actual == expected ? 1 : 0;
    }

    // -------------------------------------------
    // ADJUSTMENT PENALTY (0 → 1, normalized)
    // More adjustments = higher penalty = less comfort
    // -------------------------------------------
    private double computeAdjustmentPenalty(SeatData d) {

        long adjustments =
                safe(d.getSuspCompressorOnCount()) +
                safe(d.getSuspValveOnCount()) +
                safe(d.getLumbarCompressorOnCount()) +
                safe(d.getLumbarValve2OnCount()) +
                safe(d.getLumbarValve3OnCount());

        // Log-based scaling normalized to 0–1 range
        // log1p(20)/3 ≈ 1.0, so ~20 adjustments → full penalty
        double penalty = Math.log1p(adjustments) / Math.log1p(20);

        return Math.min(penalty, MAX_PENALTY);
    }

    // -------------------------------------------
    // STABILITY SCORE (0 → 1, normalized)
    // Fewer adjustments = more stable = higher score
    // -------------------------------------------
    private double computeStabilityScore(SeatData d) {

        long adjustments =
                safe(d.getSuspCompressorOnCount()) +
                safe(d.getSuspValveOnCount()) +
                safe(d.getLumbarCompressorOnCount());

        if (adjustments <= 2) return 1.0;   // Very stable
        if (adjustments <= 5) return 0.7;   // Moderately stable
        if (adjustments <= 10) return 0.4;  // Somewhat unstable

        return 0.1;                         // Highly unstable
    }

    // -------------------------------------------
    // HEIGHT SCORE (0 → 1, normalized)
    // Ideal range gets highest score
    // -------------------------------------------
    private double computeHeightScore(Double h) {

        if (h == null) return 0.5;          // No data — neutral score

        if (h >= 45 && h <= 55) return 1.0; // Ideal range
        if (h >= 40 && h <= 60) return 0.7; // Acceptable range
        if (h >= 35 && h <= 65) return 0.4; // Marginal

        return 0.1;                         // Poor
    }

    // -------------------------------
    // FINAL SCORE COMPUTATION
    // Formula: weighted sum of positives minus weighted penalty
    // All component scores are on 0–1 scale
    // -------------------------------
    private double computeFinalScore(
            double preference,
            double stability,
            double height,
            double penalty) {

        double score =
                (preference * WEIGHT_PREFERENCE) +
                (stability  * WEIGHT_STABILITY)  +
                (height     * WEIGHT_HEIGHT)     -
                (penalty    * WEIGHT_PENALTY);

        return clamp(score);
    }

    private double clamp(double value) {
        return Math.max(0.0, Math.min(1.0, value));
    }

    // -------------------------------
    // SCORE → LEVEL
    // -------------------------------
    private int mapScore(double index) {

        if (index >= 0.85) return 5;
        if (index >= 0.70) return 4;
        if (index >= 0.55) return 3;
        if (index >= 0.40) return 2;

        return 1;
    }

    // -------------------------------
    // LEVEL → STATUS
    // -------------------------------
    private String mapStatus(int score) {

        switch (score) {
            case 5: return "IDEAL_COMFORT";
            case 4: return "COMFORTABLE";
            case 3: return "ADJUSTING";
            case 2: return "UNSTABLE";
            case 1: return "DISCOMFORT";
            default: return "UNKNOWN";
        }
    }

    // -------------------------------
    // ADMIN OVERALL
    // -------------------------------
    public ComfortDto calculateAdminOverallComfort(
            List<SeatData> seatDataList,
            List<SeatPersonalization> prefList) {

        if (seatDataList == null || seatDataList.isEmpty()) {
            return new ComfortDto(0, 0, "UNKNOWN");
        }

        double totalIndex = 0;
        int count = 0;

        for (SeatData data : seatDataList) {

            if (data == null || data.getUserId() == null) {
                continue;
            }

            // Pick the LATEST personalization for this user (highest id),
            // so repeated personalizations use the most recent settings.
            Optional<SeatPersonalization> prefOpt =
                    prefList.stream()
                            .filter(p -> p.getUserId() != null
                                    && p.getUserId().equals(data.getUserId()))
                            .max((a, b) -> Long.compare(
                                    a.getId() == null ? 0L : a.getId(),
                                    b.getId() == null ? 0L : b.getId()));

            if (!prefOpt.isPresent()) continue;

            // Fleet overall now uses the SAME gated per-seat logic as the
            // individual view: a seat only contributes if it is occupied AND
            // its profile is loaded this session (i.e. it yields a real
            // match-based reading). Empty / logged-out / not-loaded seats are
            // skipped instead of dragging a stale IDEAL_COMFORT into the average.
            ComfortDto dto = calculateComfort(data, prefOpt.get());

            if (!isActiveComfort(dto.getStatus())) {
                continue;
            }

            totalIndex += dto.getComfortIndex();
            count++;
        }

        if (count == 0) {
            return new ComfortDto(0, 0, "UNKNOWN");
        }

        double avgIndex = totalIndex / count;

        return new ComfortDto(
                mapScore(avgIndex),
                avgIndex,
                mapStatus(mapScore(avgIndex))
        );
    }

    // -------------------------------
    // UTILITIES
    // -------------------------------
    private int onOff(String v) {
        if (v == null) return 0;
        if (v.equalsIgnoreCase("ON") || v.equalsIgnoreCase("ACTIVE")) return 1;
        try {
            return Integer.parseInt(v.trim()) > 0 ? 1 : 0;
        } catch (NumberFormatException e) {
            return 0;
        }
    }

    private long safe(Long v) {
        return v == null ? 0 : v;
    }
}