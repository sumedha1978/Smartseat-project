package com.example.demo.service;


import com.example.demo.model.SeatData;
import com.example.demo.repo.SeatDataRepository;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import java.time.DayOfWeek;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.time.ZonedDateTime;
import java.time.temporal.ChronoUnit;
import java.time.temporal.TemporalAdjusters;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
import java.util.TreeMap;
import java.util.function.Function;
import java.util.stream.Collectors;

@Service
public class SeatStatsService {

    @Autowired
    private SeatDataRepository seatDataRepo;
    

    private static final long SUSP_LIFECYCLE = 100;
    private static final long LUMBAR_LIFECYCLE = 100;
    private static final long FAN_LIFECYCLE = 100;
    private static final long HEATER_LIFECYCLE = 100;
    private Map<String, Object> lifecycleAlert(String name, long usage, long lifecycleLimit) {

        double rawPercentage = lifecycleLimit == 0 ? 0 : (usage * 100.0 / lifecycleLimit);

        // Once a component reaches its rated limit it is fully consumed. Cap the
        // reported usage at 100% (it can never be "more than used up") and mark
        // it as needing maintenance.
        double percentage = Math.min(rawPercentage, 100.0);
        boolean maintenanceNeeded = rawPercentage >= 100.0;

        String status;
        if (maintenanceNeeded) {
            status = "MAINTENANCE_NEEDED";
        } else if (percentage >= 90) {
            status = "CRITICAL";
        } else if (percentage >= 80) {
            status = "WARNING";
        } else {
            status = "NORMAL";
        }

        Map<String, Object> map = new HashMap<>();
        map.put("name", name);
        map.put("usage", usage);
        map.put("lifecycleLimit", lifecycleLimit);

        // Usage capped at 100%; remaining floored at 0 (component is "down").
        map.put("lifecycleUsedPercent", Math.round(percentage * 100.0) / 100.0);
        map.put("remainingLifecycle", Math.max(lifecycleLimit - usage, 0));
        map.put("maintenanceNeeded", maintenanceNeeded);
        map.put("status", status);

        return map;
    }
    public List<Map<String, Object>> getAllMaintenanceAlerts(Long userId) {

        List<SeatData> dataList = seatDataRepo.findByUserId(userId);

        if (dataList == null || dataList.isEmpty()) {
            return List.of(Map.of("message", "No data"));
        }

        // OPTIONAL but recommended: sort by timestamp ASC
        dataList.sort(Comparator.comparing(SeatData::getTimestamp));

        // 🔥 Calculate lifecycle using reset-safe delta logic
        long suspCompressor = calculateDelta(dataList,
            d -> nz(d.getSuspCompressorOnCount()) + nz(d.getSuspCompressorOffCount()));

        long suspValve = calculateDelta(dataList,
            d -> nz(d.getSuspValveOnCount()) + nz(d.getSuspValveOffCount()));

        long lumbarCompressor = calculateDelta(dataList,
            d -> nz(d.getLumbarCompressorOnCount()) + nz(d.getLumbarCompressorOffCount()));

        long lumbarValve2 = calculateDelta(dataList,
            d -> nz(d.getLumbarValve2OnCount())
               + nz(d.getLumbarValve2OffCount()));
              
        long lumbarValve3 = calculateDelta(dataList,
                d -> nz(d.getLumbarValve3OnCount())
                   + nz(d.getLumbarValve3OffCount()));

        long fan = calculateDelta(dataList,
            d -> nz(d.getFanOnCount()) + nz(d.getFanOffCount()));

        long heaterLow = calculateDelta(dataList,
        	    d -> nz(d.getHeaterLowOnCount()) + nz(d.getHeaterLowOffCount()));

        long heaterHigh = calculateDelta(dataList,
        	    d -> nz(d.getHeaterHighOnCount()) + nz(d.getHeaterHighOffCount()));
        // 🔥 Build response
        List<Map<String, Object>> result = new ArrayList<>();

        result.add(lifecycleAlert("Suspension Compressor", suspCompressor, SUSP_LIFECYCLE));
        result.add(lifecycleAlert("Suspension Valve", suspValve, SUSP_LIFECYCLE));
        result.add(lifecycleAlert("Lumbar Compressor", lumbarCompressor, LUMBAR_LIFECYCLE));
        result.add(lifecycleAlert("Lumbar Valve2", lumbarValve2, LUMBAR_LIFECYCLE));
        result.add(lifecycleAlert("Lumbar Valve3", lumbarValve3, LUMBAR_LIFECYCLE));
        result.add(lifecycleAlert("Fan", fan, FAN_LIFECYCLE));
        result.add(lifecycleAlert("Heater Low", heaterLow, HEATER_LIFECYCLE));
        result.add(lifecycleAlert("Heater High", heaterHigh, HEATER_LIFECYCLE));

        return result;
    }
    private long calculateDelta(List<SeatData> dataList, Function<SeatData, Long> extractor) {

        long total = 0;
        long prev = 0;

        for (SeatData d : dataList) {

            long current = extractor.apply(d);

            if (current >= prev) {
                total += (current - prev);
            } else {
                // 🔥 Counter reset detected
                total += current;
            }

            prev = current;
        }

        return total;
    }
    private long nz(Long v) {
        return v == null ? 0L : v;
    }
    public Map<String, Object> calculateSeatStats(Long userId) {

        List<SeatData> dataList = seatDataRepo.findByUserId(userId);

        if (dataList == null || dataList.isEmpty()) {
            return Map.of("message", "No data", "userId", userId);
        }

        dataList.sort(Comparator.comparing(SeatData::getTimestamp));

        long suspCompressorOn = calculateDelta(dataList, d -> nz(d.getSuspCompressorOnCount()));
        long suspCompressorOff = calculateDelta(dataList, d -> nz(d.getSuspCompressorOffCount()));
        long suspValveOn = calculateDelta(dataList, d -> nz(d.getSuspValveOnCount()));
        long suspValveOff = calculateDelta(dataList, d -> nz(d.getSuspValveOffCount()));
        long suspAdjustOn = calculateDelta(dataList, d -> nz(d.getSuspAdjustOnCount()));
        long suspAdjustOff = calculateDelta(dataList, d -> nz(d.getSuspAdjustOffCount()));

        long lumbarCompressorOn = calculateDelta(dataList, d -> nz(d.getLumbarCompressorOnCount()));
        long lumbarCompressorOff = calculateDelta(dataList, d -> nz(d.getLumbarCompressorOffCount()));
        long lumbarValve2On = calculateDelta(dataList, d -> nz(d.getLumbarValve2OnCount()));
        long lumbarValve2Off = calculateDelta(dataList, d -> nz(d.getLumbarValve2OffCount()));
        long lumbarValve3On = calculateDelta(dataList, d -> nz(d.getLumbarValve3OnCount()));
        long lumbarValve3Off = calculateDelta(dataList, d -> nz(d.getLumbarValve3OffCount()));

        long fanOn = calculateDelta(dataList, d -> nz(d.getFanOnCount()));
        long fanOff = calculateDelta(dataList, d -> nz(d.getFanOffCount()));

        long heaterLow = calculateDelta(dataList, d -> nz(d.getHeaterLowOnCount()));
        long heaterHigh = calculateDelta(dataList, d -> nz(d.getHeaterHighOnCount()));
        long heaterOff = calculateDelta(dataList, d -> nz(d.getHeaterOffCount()));

        Map<String, Object> suspension = Map.of(
                "compressorOn", suspCompressorOn,
                "compressorOff", suspCompressorOff,
                "valveOn", suspValveOn,
                "valveOff", suspValveOff,
                "adjustOn", suspAdjustOn,
                "adjustOff", suspAdjustOff
        );

        Map<String, Object> lumbar = Map.of(
                "compressorOn", lumbarCompressorOn,
                "compressorOff", lumbarCompressorOff,
                "valve2On", lumbarValve2On,
                "valve2Off", lumbarValve2Off,
                "valve3On", lumbarValve3On,
                "valve3Off", lumbarValve3Off
        );

        Map<String, Object> fan = Map.of(
                "on", fanOn,
                "off", fanOff
        );

        Map<String, Object> heater = Map.of(
                "lowCount", heaterLow,
                "highCount", heaterHigh,
                "offCount", heaterOff
        );

        Map<String, Object> stats = new LinkedHashMap<>();
        stats.put("userId", userId);
        stats.put("suspension", suspension);
        stats.put("lumbar", lumbar);
        stats.put("fan", fan);
        stats.put("heater", heater);

        return stats;
    }
 public List<Map<String, Object>> getWeeklyTrend() {

	 Instant now = Instant.now();
	 Instant start = now.minus(42, ChronoUnit.DAYS);


	 List<SeatData> data =
	     seatDataRepo.findByTimestampBetweenOrderByTimestamp(start, now);


    // Group by week start date
    Map<LocalDate, List<SeatData>> grouped = new TreeMap<>();

    for (SeatData d : data) {
        if (d.getTimestamp() == null) continue;

        LocalDate weekStart =
        	    d.getTimestamp()
        	     .atZone(ZoneId.systemDefault())
        	     .toLocalDate()
        	     .with(TemporalAdjusters.previousOrSame(DayOfWeek.MONDAY));


        grouped.computeIfAbsent(weekStart, k -> new ArrayList<>())
               .add(d);
    }

    List<Map<String, Object>> result = new ArrayList<>();

    for (Map.Entry<LocalDate, List<SeatData>> entry : grouped.entrySet()) {

        List<SeatData> weekData = entry.getValue();
        weekData.sort((a, b) ->
                a.getTimestamp().compareTo(b.getTimestamp()));

        SeatData first = weekData.get(0);
        SeatData last  = weekData.get(weekData.size() - 1);

        Map<String, Object> map = new LinkedHashMap<>();
        map.put("week", entry.getKey().toString());

        map.put("heater",
                Math.max(0,
                        nz(last.getHeaterLowOnCount())
                      - nz(first.getHeaterLowOnCount())));

        map.put("fan",
                Math.max(0,
                        nz(last.getFanOnCount())
                      - nz(first.getFanOnCount())));

        map.put("lumbar",
                Math.max(0,
                        nz(last.getLumbarCompressorOnCount())
                      - nz(first.getLumbarCompressorOnCount())));

        map.put("suspension",
                Math.max(0,
                        nz(last.getSuspCompressorOnCount())
                      - nz(first.getSuspCompressorOnCount())));

        result.add(map);
    }

    return result;
}
 
 
// private static final long MAX_LIFECYCLE = 100000;

// public Map<String, Object> getMaintenanceAlert(Long userId) {
//
//	    SeatData last =
//	        seatDataRepo.findTop1ByUserIdOrderByTimestampDesc(userId);
//
//	    if (last == null) {
//	        return Map.of("message", "No data available");
//	    }
//
//	    // Choose correct stroke counter
//	    long strokeCount = nz(last.getSuspCompressorOnCount());
//
//	    long remaining = Math.max(0, MAX_LIFECYCLE - strokeCount);
//
//	    double usagePercent =
//	            (strokeCount * 100.0) / MAX_LIFECYCLE;
//
//	    String alertLevel;
//
//	    if (usagePercent >= 85) {
//	        alertLevel = "CRITICAL";
//	    } else if (usagePercent >= 70) {
//	        alertLevel = "WARNING";
//	    } else {
//	        alertLevel = "NORMAL";
//	    }
//
//	    return Map.of(
//	            "userId", userId,
//	            "strokeCount", strokeCount,
//	            "remainingLife", remaining,
//	            "usagePercent", Math.round(usagePercent),
//	            "alertLevel", alertLevel
//	    );
//	}


//    public Map<String, Object> getOccupancyStats(Long userId) {
//
//        List<SeatData> list = seatDataRepo.findByUserId(userId);
//
//        int total = list.size();
//        if (total == 0)
//            return Map.of("message", "No data", "userId", userId);
//
//        long occupiedCount = list.stream()
//                .filter(d -> Boolean.TRUE.equals(d.getOccupied()))
//                .count();
//
//        long emptyCount = total - occupiedCount;
//
//        double occupancyPercent = (occupiedCount * 100.0) / total;
//
//        return Map.of(
//                "userId", userId,
//                "occupiedCount", occupiedCount,
//                "emptyCount", emptyCount,
//                "percentage", Math.round(occupancyPercent * 100) / 100.0
//        );
//    }
    public List<Map<String, Object>> getDailyOccupiedHours(Long userId, int offset) {

        List<SeatData> list = seatDataRepo.findByUserId(userId);

        // Precompute occupied hours
        Set<String> occupiedHours = new HashSet<>();
        for (SeatData d : list) {
            if (d != null && d.getTimestamp() != null && Boolean.TRUE.equals(d.getOccupied())) {
                ZonedDateTime zdt = d.getTimestamp().atZone(ZoneId.systemDefault());
                occupiedHours.add(zdt.toLocalDate().toString() + "-" + zdt.getHour());
            }
        }

        List<Map<String, Object>> result = new ArrayList<>();
        LocalDate today = LocalDate.now().minusDays(offset * 7L);

        // Last 7 days
        for (int i = 6; i >= 0; i--) {

            LocalDate day = today.minusDays(i);
            String dayStr = day.toString();

            Map<String, Object> dayMap = new LinkedHashMap<>();
            dayMap.put("date", dayStr);

            int streakStart = -1;
            int totalHours = 0;

            List<Map<String, Object>> streaks = new ArrayList<>();

            // Loop through 24 hours
            for (int hour = 0; hour < 24; hour++) {

                boolean isTrue = occupiedHours.contains(dayStr + "-" + hour);

                if (isTrue) {
                    totalHours++;

                    // Start of a new streak
                    if (streakStart == -1) {
                        streakStart = hour;
                    }

                } else {
                    // streak ends here
                    if (streakStart != -1) {
                        streaks.add(Map.of(
                                "start", streakStart,
                                "end", hour - 1,
                                "duration_hours", hour - streakStart
                        ));
                        streakStart = -1; // reset
                    }
                }
            }

            // Finish last streak at 23 if still running
            if (streakStart != -1) {
                streaks.add(Map.of(
                        "start", streakStart,
                        "end", 23,
                        "duration_hours", 24 - streakStart
                ));
            }

            dayMap.put("streaks", streaks);
            dayMap.put("total_hours_occupied", totalHours);

            result.add(dayMap);
        }

        return result;
    }



    public List<Map<String, Object>> getWeeklyOccupiedHours(Long userId, int offset) {

        List<SeatData> list = seatDataRepo.findByUserId(userId);

        // Precompute occupied hours
        Set<String> occupiedHours = new HashSet<>();
        for (SeatData d : list) {
            if (d != null && d.getTimestamp() != null && Boolean.TRUE.equals(d.getOccupied())) {
                ZonedDateTime zdt = d.getTimestamp().atZone(ZoneId.systemDefault());
                occupiedHours.add(zdt.toLocalDate().toString() + "-" + zdt.getHour());
            }
        }

        List<Map<String, Object>> result = new ArrayList<>();

        LocalDate today = LocalDate.now().minusWeeks(offset * 4L);

        // Last 4 weeks
        for (int i = 3; i >= 0; i--) {

            LocalDate start = today.minusWeeks(i).with(DayOfWeek.MONDAY);
            LocalDate end = start.plusDays(6);

            int totalHours = 0;

            // Check every day & hour in week
            for (int d = 0; d < 7; d++) {
                LocalDate day = start.plusDays(d);
                String dayStr = day.toString();

                for (int hour = 0; hour < 24; hour++) {
                    if (occupiedHours.contains(dayStr + "-" + hour)) {
                        totalHours++;
                    }
                }
            }

            result.add(Map.of(
                    "week", "Week " + (4 - i),
                    "total_hours_occupied", totalHours
            ));
        }

        return result;
    }

    public Map<String, Object> getFleetMaintenanceSummary() {

        List<SeatData> allSeats =
                seatDataRepo.findLatestSeatDataForAllUsers();

        int critical = 0;
        int warning = 0;
        int normal = 0;

        for (SeatData d : allSeats) {

            List<Map<String, Object>> alerts = new ArrayList<>();

            alerts.add(lifecycleAlert("Suspension Compressor",
                    nz(d.getSuspCompressorOnCount()), SUSP_LIFECYCLE));

            alerts.add(lifecycleAlert("Suspension Valve",
                    nz(d.getSuspValveOnCount()), SUSP_LIFECYCLE));

            alerts.add(lifecycleAlert("Lumbar Compressor",
                    nz(d.getLumbarCompressorOnCount()), LUMBAR_LIFECYCLE));

            alerts.add(lifecycleAlert("Lumbar Valve",
                    nz(d.getLumbarValve2OnCount())
                            + nz(d.getLumbarValve3OnCount()),
                    LUMBAR_LIFECYCLE));

            alerts.add(lifecycleAlert("Fan",
                    nz(d.getFanOnCount()), FAN_LIFECYCLE));

            alerts.add(lifecycleAlert("Heater Low",
                    nz(d.getHeaterLowOnCount()) + nz(d.getHeaterLowOffCount()),
                    HEATER_LIFECYCLE));

            alerts.add(lifecycleAlert("Heater High",
                    nz(d.getHeaterHighOnCount()) + nz(d.getHeaterHighOffCount()),
                    HEATER_LIFECYCLE));

            for (Map<String, Object> a : alerts) {

                String alert = (String) a.get("status");

                if ("CRITICAL".equals(alert) || "MAINTENANCE_NEEDED".equals(alert))
                    critical++;
                else if ("WARNING".equals(alert))
                    warning++;
                else
                    normal++;
            }
        }

        int total = critical + warning + normal;

        return Map.of(
                "totalComponents", total,
                "criticalCount", critical,
                "warningCount", warning,
                "normalCount", normal,
                "totalSeats", allSeats.size()
        );
    }
    public Map<String, Object> getComfortRating() {

        List<Map<String, Object>> weeklyTrend = getWeeklyTrend();

        double totalScore = 0;
        int count = 0;
        int maxExpectedUsage = 10; // adjust later if needed

        for (Map<String, Object> week : weeklyTrend) {

            int heater = ((Number) week.get("heater")).intValue();
            int fan = ((Number) week.get("fan")).intValue();
            int lumbar = ((Number) week.get("lumbar")).intValue();
            int suspension = ((Number) week.get("suspension")).intValue();

            double rawAvg =
                (heater + fan + lumbar + suspension) / 4.0;

            double normalizedScore =
                (rawAvg / maxExpectedUsage) * 100;

            totalScore += normalizedScore;
            count++;
        }

        double comfortScore = count > 0 ? totalScore / count : 0;

        double rating =
            Math.round((comfortScore / 20.0) * 10) / 10.0;

        Map<String, Object> result = new HashMap<>();
        result.put("rating", Math.min(5, rating));
        result.put("comfortScore", comfortScore);

        return result;
    }
 

        // =========================================================
        // ✅ 1. GRAPH DATA (Time-series)
        // =========================================================
    public List<Map<String, Object>> getComfortUsageTrend(int offset) {

        Instant now = Instant.now().minus(offset * 42L, ChronoUnit.DAYS);
        Instant start = now.minus(42, ChronoUnit.DAYS);

        List<SeatData> data =
            seatDataRepo.findByTimestampBetweenOrderByTimestamp(start, now);

        Map<LocalDate, List<SeatData>> grouped = new LinkedHashMap<>();
        if (data != null && !data.isEmpty()) {
            data.stream()
                .filter(d -> d.getTimestamp() != null)
                .sorted(Comparator.comparing(SeatData::getTimestamp))
                .forEach(d -> {
                    LocalDate ld = d.getTimestamp().atZone(ZoneId.systemDefault()).toLocalDate();
                    grouped.computeIfAbsent(ld, k -> new ArrayList<>()).add(d);
                });
        }

        List<Map<String, Object>> result = new ArrayList<>();
        LocalDate endDate = now.atZone(ZoneId.systemDefault()).toLocalDate();
        LocalDate startDate = start.atZone(ZoneId.systemDefault()).toLocalDate();

        for (LocalDate d = startDate.plusDays(1); !d.isAfter(endDate); d = d.plusDays(1)) {
            long heater = 0;
            long fan = 0;
            long lumbar = 0;
            long suspension = 0;

            List<SeatData> dayData = grouped.get(d);
            if (dayData != null && !dayData.isEmpty()) {
                if (dayData.size() == 1) {
                    SeatData sd = dayData.get(0);
                    heater = nz(sd.getHeaterLowOnCount()) + nz(sd.getHeaterHighOnCount());
                    fan = nz(sd.getFanOnCount());
                    lumbar = nz(sd.getLumbarCompressorOnCount());
                    suspension = nz(sd.getSuspCompressorOnCount());
                } else {
                    for (int i = 1; i < dayData.size(); i++) {
                        SeatData prev = dayData.get(i - 1);
                        SeatData curr = dayData.get(i);
                        heater += diff(curr.getHeaterLowOnCount(), prev.getHeaterLowOnCount());
                        heater += diff(curr.getHeaterHighOnCount(), prev.getHeaterHighOnCount());
                        fan += diff(curr.getFanOnCount(), prev.getFanOnCount());
                        lumbar += diff(curr.getLumbarCompressorOnCount(), prev.getLumbarCompressorOnCount());
                        lumbar += diff(curr.getLumbarValve2OnCount(), prev.getLumbarValve2OnCount());
                        lumbar += diff(curr.getLumbarValve3OnCount(), prev.getLumbarValve3OnCount());
                        suspension += diff(curr.getSuspCompressorOnCount(), prev.getSuspCompressorOnCount());
                        suspension += diff(curr.getSuspValveOnCount(), prev.getSuspValveOnCount());
                        suspension += diff(curr.getSuspAdjustOnCount(), prev.getSuspAdjustOnCount());
                    }
                }
            }

            Map<String, Object> dayMap = new LinkedHashMap<>();
            dayMap.put("date", d.toString());
            dayMap.put("heater", heater);
            dayMap.put("fan", fan);
            dayMap.put("lumbar", lumbar);
            dayMap.put("suspension", suspension);
            result.add(dayMap);
        }

        return result;
    }
        // =========================================================
        // ✅ 2. SUMMARY DATA (For cards)
        // =========================================================
    public Map<String, Long> getOverallComfortUsage() {

        Instant now = Instant.now();
        Instant start = now.minus(42, ChronoUnit.DAYS);

        List<SeatData> data =
            seatDataRepo.findByTimestampBetweenOrderByTimestamp(start, now);

        if (data == null || data.isEmpty()) return Map.of();

        // ✅ Ensure sorting (IMPORTANT)
        data.sort(Comparator.comparing(SeatData::getTimestamp));

        long heater = 0;
        long fan = 0;
        long lumbar = 0;
        long suspension = 0;

        for (int i = 1; i < data.size(); i++) {

            SeatData prev = data.get(i - 1);
            SeatData curr = data.get(i);

            heater += diff(curr.getHeaterLowOnCount(), prev.getHeaterLowOnCount());
            heater += diff(curr.getHeaterHighOnCount(), prev.getHeaterHighOnCount());

            fan += diff(curr.getFanOnCount(), prev.getFanOnCount());

            lumbar += diff(curr.getLumbarCompressorOnCount(), prev.getLumbarCompressorOnCount());
            lumbar += diff(curr.getLumbarValve2OnCount(), prev.getLumbarValve2OnCount());
            lumbar += diff(curr.getLumbarValve3OnCount(), prev.getLumbarValve3OnCount());

            suspension += diff(curr.getSuspCompressorOnCount(), prev.getSuspCompressorOnCount());
            suspension += diff(curr.getSuspValveOnCount(), prev.getSuspValveOnCount());
            suspension += diff(curr.getSuspAdjustOnCount(), prev.getSuspAdjustOnCount());
        }

        Map<String, Long> result = new LinkedHashMap<>();
        result.put("heater", heater);
        result.put("fan", fan);
        result.put("lumbar", lumbar);
        result.put("suspension", suspension);

        return result;
    }
        // =========================================================
        // ✅ COMMON HELPERS
        // =========================================================
        private long diff(Long last, Long first) {
            return Math.max(0L, nz(last) - nz(first));
        }

   
    // ✅ Helper method: null-safe
   

//    public Map<String, Long> getOverallComfortUsage() {
//
//        Instant now = Instant.now();
//        Instant start = now.minus(42, ChronoUnit.DAYS);
//
//        List<SeatData> data =
//            seatDataRepo.findByTimestampBetweenOrderByTimestamp(start, now);
//
//        if (data.isEmpty()) return Map.of();
//
//        SeatData first = data.get(0);
//        SeatData last = data.get(data.size() - 1);
//
//        Map<String, Long> result = new LinkedHashMap<>();
//
//        result.put("heater",
//                Math.max(0L,
//                        nz(last.getHeaterLowOnCount()) -
//                        nz(first.getHeaterLowOnCount())));
//
//        result.put("fan",
//                Math.max(0L,
//                        nz(last.getFanOnCount()) -
//                        nz(first.getFanOnCount())));
//
//        result.put("lumbar",
//                Math.max(0L,
//                        nz(last.getLumbarCompressorOnCount()) -
//                        nz(first.getLumbarCompressorOnCount())));
//
//        result.put("suspension",
//                Math.max(0L,
//                        nz(last.getSuspCompressorOnCount()) -
//                        nz(first.getSuspCompressorOnCount())));
//
//        return result;
//    }
    public Map<String, Object> getMTBF() {

        SeatData first = seatDataRepo.findTop1ByOrderByTimestampAsc();
        SeatData last  = seatDataRepo.findTop1ByOrderByTimestampDesc();

        if (first == null || last == null)
            return Map.of("mtbfHours", 0);

        long totalHours =
            ChronoUnit.HOURS.between(first.getTimestamp(), last.getTimestamp());

        int failures = 0;

        List<Map<String, Object>> alerts =
                getAllMaintenanceAlerts(last.getUserId());

        for (Map<String, Object> alert : alerts) {

            if ("CRITICAL".equals(alert.get("status"))
                    || "MAINTENANCE_NEEDED".equals(alert.get("status"))) {
                failures++;
            }
        }

        long mtbf = failures == 0 ? totalHours : totalHours / failures;

        return Map.of(
            "mtbfHours", mtbf,
            "failures", failures
        );
    }
//    public Map<String, Object> getMTBF() {
//
//        SeatData last = seatDataRepo.findTop1ByOrderByTimestampDesc();
//
//        if (last == null)
//            return Map.of("mtbf", 0);
//
//        long totalCycles =
//                nz(last.getFanOnCount()) +
//                nz(last.getFanOffCount()) +
//                nz(last.getSuspCompressorOnCount()) +
//                nz(last.getSuspCompressorOffCount()) +
//                nz(last.getLumbarCompressorOnCount()) +
//                nz(last.getLumbarCompressorOffCount());
//
//        int failures = 0;
//
//        List<Map<String,Object>> alerts =
//                getAllMaintenanceAlerts(last.getUserId());
//
//        for(Map<String,Object> alert : alerts){
//            if("CRITICAL".equals(alert.get("alert"))){
//                failures++;
//            }
//        }
//
//        long mtbf = failures == 0 ? totalCycles : totalCycles / failures;
//
//        return Map.of(
//                "mtbfCycles", mtbf,
//                "totalCycles", totalCycles,
//                "failures", failures
//        );
//    }
}

