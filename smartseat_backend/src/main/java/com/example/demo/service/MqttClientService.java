//package com.example.demo.service;
//
//import com.example.demo.model.SeatData;
//import com.example.demo.model.SeatPersonalization;
//import com.example.demo.model.ComfortUsage;
//import com.example.demo.dto.ComfortDto;
//import com.example.demo.repo.SeatDataRepository;
//import com.example.demo.repo.SeatPersonalizationRepository;
//import com.example.demo.repo.ComfortUsageRepository;
//import com.example.demo.service.ComfortUsageService;
//import com.example.demo.security.AesDecrypt;
//import com.fasterxml.jackson.databind.JsonNode;
//import com.fasterxml.jackson.databind.ObjectMapper;
//import jakarta.annotation.PostConstruct;
//import jakarta.annotation.PreDestroy;
//import org.eclipse.paho.client.mqttv3.*;
//import org.eclipse.paho.client.mqttv3.persist.MemoryPersistence;
//import org.springframework.beans.factory.annotation.Value;
//import org.springframework.stereotype.Service;
//
//import java.nio.charset.StandardCharsets;
//import java.time.Instant;
//import java.util.UUID;
//
//@Service
//public class MqttClientService implements MqttCallback {
//
//    @Value("${mqtt.broker}")
//    private String brokerUrl;
//
//    @Value("${mqtt.username}")
//    private String username;
//
//    @Value("${mqtt.password}")
//    private String password;
//
//    @Value("${mqtt.client-id-prefix}")
//    private String clientIdPrefix;
//
//    @Value("${mqtt.topic}")
//    private String rootTopic;
//
//    // Default user if raw HW messages have no userId
//    @Value("${seat.default-user-id:6}")
//    private Long defaultUserId;
//
//    private MqttClient client;
//    private final ObjectMapper objectMapper = new ObjectMapper();
//
//    private final SeatPersonalizationRepository seatPersonalizationRepo;
//    private final SeatDataRepository seatDataRepo;
//    private final ComfortUsageService comfortUsageService;
//    private final ComfortUsageRepository comfortUsageRepo;
//
//    // Cached height + occupancy (always latest)
//    private Double latestHeight = null;
//    private Boolean latestOccupied = null;
//
//    public MqttClientService(
//            SeatPersonalizationRepository seatPersonalizationRepo,
//            SeatDataRepository seatDataRepo,
//            ComfortUsageService comfortUsageService,
//            ComfortUsageRepository comfortUsageRepo
//    ) {
//        this.seatPersonalizationRepo = seatPersonalizationRepo;
//        this.seatDataRepo = seatDataRepo;
//        this.comfortUsageService = comfortUsageService;
//        this.comfortUsageRepo = comfortUsageRepo;
//    }
//
//    // -------------------------------------------------------------------------
//    // MQTT CONNECTION
//    // -------------------------------------------------------------------------
//    @PostConstruct
//    public void connect() {
//        try {
//            client = new MqttClient(
//                    brokerUrl,
//                    clientIdPrefix + UUID.randomUUID(),
//                    new MemoryPersistence()
//            );
//
//            MqttConnectOptions opt = new MqttConnectOptions();
//            opt.setUserName(username);
//            opt.setPassword(password.toCharArray());
//            opt.setCleanSession(true);
//
//            client.setCallback(this);
//            client.connect(opt);
//
//            client.subscribe(rootTopic);
//
//            System.out.println("✔ Connected to broker");
//            System.out.println("✔ Subscribed to " + rootTopic);
//
//        } catch (Exception e) {
//            System.err.println("❌ MQTT Connect Error");
//            e.printStackTrace();
//        }
//    }
//
//    @PreDestroy
//    public void shutdown() {
//        try {
//            if (client.isConnected()) {
//                client.disconnect();
//                client.close();
//            }
//        } catch (Exception ignored) {}
//    }
//
//    // -------------------------------------------------------------------------
//    // MQTT MESSAGE HANDLER
//    // -------------------------------------------------------------------------
//    @Override
////    public void messageArrived(String topic, MqttMessage message) {
//////        String payload = new String(message.getPayload(), StandardCharsets.UTF_8);
//////    	String rawMessage = new String(message.getPayload(), StandardCharsets.UTF_8);
//////    	String payload = rawMessage;
//////
//////    	try {
//////    	    // Attempt AES decrypt — ignore if fails
//////    	    payload = AesDecrypt.decrypt(payload);
//////
//////    	    System.out.println("🔓 AES decrypted payload = " + payload);
//////    	} catch (Exception e) {
//////    	    // Not encrypted — continue normal processing
//////    	    System.out.println("⚠ Payload not encrypted or invalid AES, using raw = " + rawMessage);
//////    	}
////    	String payload = new String(message.getPayload(), StandardCharsets.UTF_8);
////        System.out.println("📩 [" + topic + "] " + payload);
////
////        try {
////
////            if (topic.equals("seat/personalize")) {
////                handleSeatPersonalization(payload);
////                return;
////            }
////
////            if (topic.equals("seat/Height")) {
////                handleHeightPayload(payload);
////                return;
////            }
////
////            if (topic.startsWith("seat/")) {
////                handleSeatDataPayload(topic, payload);
////                return;
////            }
////
////            System.out.println("⚠ Unhandled topic: " + topic);
////
////        } catch (Exception e) {
////            System.err.println("❌ MQTT Handling Error");
////            e.printStackTrace();
////        }
////    }
//    public void messageArrived(String topic, MqttMessage message) {
//
//        String payload = new String(message.getPayload(), StandardCharsets.UTF_8);
//        System.out.println("📩 [" + topic + "] " + payload);
//
//        try {
//
//            // ✅ FIRST handle HW signals (HW1/HW2)
//            if (!payload.trim().startsWith("{") && payload.contains("HW")) {
//                handleSeatDataPayload(topic, payload);
//                return;
//            }
//
//            if (topic.equals("seat/personalize")) {
//                handleSeatPersonalization(payload);
//                return;
//            }
//
//            if (topic.equals("seat/Height")) {
//                handleHeightPayload(payload);
//                return;
//            }
//
//            if (topic.startsWith("seat/")) {
//                handleSeatDataPayload(topic, payload);
//                return;
//            }
//
//            System.out.println("⚠ Unhandled topic: " + topic);
//
//        } catch (Exception e) {
//            System.err.println("❌ MQTT Handling Error");
//            e.printStackTrace();
//        }
//    }
//    @Override
//    public void connectionLost(Throwable t) {
//        System.err.println("⚠ MQTT Lost – reconnecting");
//        connect();
//    }
//
//    @Override public void deliveryComplete(IMqttDeliveryToken t) {}
//
//    // -------------------------------------------------------------------------
//    // 1) HANDLE SEAT PERSONALIZATION
//    // -------------------------------------------------------------------------
//    private void handleSeatPersonalization(String payload) {
//
//        try {
//            JsonNode json = objectMapper.readTree(payload);
//
//            SeatPersonalization sp = new SeatPersonalization();
//
//            if (json.has("userId")) sp.setUserId(json.get("userId").asLong());
//
//            JsonNode susp = json.get("suspension");
//            if (susp != null) {
//                sp.setSuspensionCompressorActive(susp.path("compressorActive").asInt());
//                sp.setSuspensionCompressorLevel(susp.path("compressorLevel").asInt());
//                sp.setSuspensionValveActive(susp.path("valveActive").asInt());
//            }
//
//            JsonNode lum = json.get("lumbar");
//            if (lum != null) {
//                sp.setLumbarCompressorActive(lum.path("compressorActive").asInt());
//                sp.setLumbarValve1Active(lum.path("valve1Active").asInt());
//                sp.setLumbarValve2Active(lum.path("valve2Active").asInt());
//                sp.setLumbarCompressorLevel(lum.path("compressorLevel").asInt());
//            }
//
//            JsonNode clim = json.get("climate");
//            if (clim != null) {
//                sp.setClimateHeater1Active(clim.path("heater1Active").asInt());
//                sp.setClimateHeater2Active(clim.path("heater2Active").asInt());
//                sp.setClimateFanOn(clim.path("fanOn").asInt());
//            }
//
//            sp.setTimestamp(Instant.now());
//            seatPersonalizationRepo.save(sp);
//
//            System.out.println("💾 Saved SeatPersonalization");
//
//            // Saving a profile makes it the active/loaded profile for the
//            // session → mark loaded so comfort can reach IDEAL_COMFORT. Must
//            // run BEFORE recalculateComfort so the recalc sees the flag.
//            markPersonalizationLoaded(sp.getUserId());
//
//            // ✅ Auto-recalculate comfort after personalization change
//            recalculateComfort(sp.getUserId());
//
//        } catch (Exception e) {
//            System.err.println("❌ Error in seat/personalize");
//            e.printStackTrace();
//        }
//    }
//
//    // -------------------------------------------------------------------------
//    // 2) HANDLE HEIGHT + OCCUPANCY
//    // -------------------------------------------------------------------------
//    private void handleHeightPayload(String payload) {
//
//        try {
//            String p = payload.trim();
//
//            if (p.startsWith("D:")) {
//                latestHeight = Double.valueOf(p.substring(2));
//                System.out.println("📏 Height = " + latestHeight);
//                return;
//            }
//
//            if (p.startsWith("O:")) {
//                latestOccupied = p.endsWith("1");
//                System.out.println("🪑 Occupied = " + latestOccupied);
//                return;
//            }
//
//            // JSON format support: {"height":12.3, "occupied":true}
//            if (p.startsWith("{")) {
//                JsonNode json = objectMapper.readTree(p);
//                if (json.has("height"))      latestHeight = json.get("height").asDouble();
//                if (json.has("occupied"))    latestOccupied = json.get("occupied").asBoolean();
//            }
//
//        } catch (Exception e) {
//            System.err.println("⚠ Invalid Height Payload: " + payload);
//        }
//    }
//
//    // -------------------------------------------------------------------------
//    // 3) HANDLE SEAT/xxx → SAVE INTO SEATDATA TABLE
//    // -------------------------------------------------------------------------
//    private void handleSeatDataPayload(String topic, String payload) {
//
//        try {
//
//            String trimmed = payload.trim();
//
//            // ------------------------------------------------------
//            // RAW HW FORMAT → "HW1:1"
//            // ------------------------------------------------------
//            if (!trimmed.startsWith("{") && trimmed.contains(":")) {
//                String[] parts = trimmed.split(":");
//                if (parts.length == 2) {
//                    mapHardwareValue(
//                            defaultUserId,
//                            topic,
//                            parts[0].trim(),
//                            parts[1].trim()
//                    );
//                }
//                return;
//            }
//
//            // ------------------------------------------------------
//            // JSON PAYLOAD
//            // ------------------------------------------------------
//            JsonNode json = objectMapper.readTree(trimmed);
//
//            if (!json.has("userId")) {
//                System.out.println("⚠ Missing userId → Ignored");
//                return;
//            }
//
//            Long userId = json.get("userId").asLong();
//            int newValue = json.has("value") ? json.get("value").asInt() : 0;
//
//            saveSeatDataUpdate(userId, topic, String.valueOf(newValue));
//
//        } catch (Exception e) {
//            System.err.println("❌ Error saving seat data " + topic);
//            e.printStackTrace();
//        }
//    }
//    private String to01(String v) {
//        if (v == null) return "0";
//        try {
//            int num = Integer.parseInt(v.trim());
//            return num > 0 ? "1" : "0";
//        } catch (Exception e) {
//            return "0";
//        }
//    }
//
//    private long nz(Long v) {
//        return v == null ? 0L : v;
//    }
//
//
//    // -------------------------------------------------------------------------
//    // SAVE A NEW ROW WITH MERGED FIELDS
//    // -------------------------------------------------------------------------
//    private void saveSeatDataUpdate(Long userId, String topic, String value) {
//
//        SeatData prev = seatDataRepo.findTop1ByUserIdOrderByTimestampDesc(userId);
//
//        SeatData d = new SeatData();
//        d.setUserId(userId);
//
//        // 1) Copy previous values (state + counts)
//        if (prev != null) {
//            // state fields
//            d.setSuspensionCompressor1(prev.getSuspensionCompressor1());
//            d.setSuspensionValve1(prev.getSuspensionValve1());
//            d.setSuspensionCompressor1Adjustment(prev.getSuspensionCompressor1Adjustment());
//
//            d.setLumbarCompressor2(prev.getLumbarCompressor2());
//            d.setLumbarValve2(prev.getLumbarValve2());
//            d.setLumbarValve3(prev.getLumbarValve3());
//
//            d.setHeater1(prev.getHeater1());
//            d.setHeater2(prev.getHeater2());
//            d.setFan(prev.getFan());
//
//            d.setSeatHeight(prev.getSeatHeight());
//            d.setOccupied(prev.getOccupied());
//
//            // Carry the session's "profile loaded" flag forward so ongoing
//            // telemetry does not silently reset the comfort status.
//            d.setPersonalizationLoaded(prev.getPersonalizationLoaded());
//
//            // counters
//            d.setSuspCompressorOnCount(prev.getSuspCompressorOnCount());
//            d.setSuspCompressorOffCount(prev.getSuspCompressorOffCount());
//            d.setSuspValveOnCount(prev.getSuspValveOnCount());
//            d.setSuspValveOffCount(prev.getSuspValveOffCount());
//            d.setSuspAdjustOnCount(prev.getSuspAdjustOnCount());
//            d.setSuspAdjustOffCount(prev.getSuspAdjustOffCount());
//
//            d.setLumbarCompressorOnCount(prev.getLumbarCompressorOnCount());
//            d.setLumbarCompressorOffCount(prev.getLumbarCompressorOffCount());
//            d.setLumbarValve2OnCount(prev.getLumbarValve2OnCount());
//            d.setLumbarValve2OffCount(prev.getLumbarValve2OffCount());
//            d.setLumbarValve3OnCount(prev.getLumbarValve3OnCount());
//            d.setLumbarValve3OffCount(prev.getLumbarValve3OffCount());
//
//            d.setFanOnCount(prev.getFanOnCount());
//            d.setFanOffCount(prev.getFanOffCount());
//
//            d.setHeaterLowOnCount(prev.getHeaterLowOnCount());
//            d.setHeaterHighOnCount(prev.getHeaterHighOnCount());
//            d.setHeaterOffCount(prev.getHeaterOffCount());
//        }
//
//        // 2) Get previous binary states BEFORE applying new value
//        String prevSuspCompBin   = to01(prev != null ? prev.getSuspensionCompressor1() : null);
//        String prevSuspValveBin  = to01(prev != null ? prev.getSuspensionValve1() : null);
//        String prevSuspAdjBin    = to01(prev != null ? prev.getSuspensionCompressor1Adjustment() : null);
//
//        String prevLumCompBin    = to01(prev != null ? prev.getLumbarCompressor2() : null);
//        String prevLumV2Bin      = to01(prev != null ? prev.getLumbarValve2() : null);
//        String prevLumV3Bin      = to01(prev != null ? prev.getLumbarValve3() : null);
//
//        String prevFanBin        = to01(prev != null ? prev.getFan() : null);
//        String prevLowBin        = to01(prev != null ? prev.getHeater1() : null);
//        String prevHighBin       = to01(prev != null ? prev.getHeater2() : null);
//
//        // 3) Apply update from this topic to NEW row
//        switch (topic) {
//            case "seat/suspension/compressor1" ->
//                    d.setSuspensionCompressor1(value);
//            case "seat/suspension/valve1" ->
//                    d.setSuspensionValve1(value);
//            case "seat/suspension/compressor1/adjustment" ->
//                    d.setSuspensionCompressor1Adjustment(value);
//
//            case "seat/lumbar/compressor2" ->
//                    d.setLumbarCompressor2(value);
//            case "seat/lumbar/valve2" ->
//                    d.setLumbarValve2(value);
//            case "seat/lumbar/valve3" ->
//                    d.setLumbarValve3(value);
//
//            case "seat/heater1" ->
//                    d.setHeater1(value);
//            case "seat/heater2" ->
//                    d.setHeater2(value);
//            case "seat/fan" ->
//                    d.setFan(value);
//        }
//
//        // 4) Compute NEW binary states after update
//        String newSuspCompBin   = to01(d.getSuspensionCompressor1());
//        String newSuspValveBin  = to01(d.getSuspensionValve1());
//        String newSuspAdjBin    = to01(d.getSuspensionCompressor1Adjustment());
//
//        String newLumCompBin    = to01(d.getLumbarCompressor2());
//        String newLumV2Bin      = to01(d.getLumbarValve2());
//        String newLumV3Bin      = to01(d.getLumbarValve3());
//
//        String newFanBin        = to01(d.getFan());
//        String newLowBin        = to01(d.getHeater1());
//        String newHighBin       = to01(d.getHeater2());
//
//        // 5) Count transitions per component
//
//        // --- Suspension compressor ---
//        if (prev != null && prevSuspCompBin.equals("0") && newSuspCompBin.equals("1")) {
//            d.setSuspCompressorOnCount(nz(d.getSuspCompressorOnCount()) + 1);
//        }
//        if (prev != null && prevSuspCompBin.equals("1") && newSuspCompBin.equals("0")) {
//            d.setSuspCompressorOffCount(nz(d.getSuspCompressorOffCount()) + 1);
//        }
//
//        // --- Suspension valve ---
//        if (prev != null && prevSuspValveBin.equals("0") && newSuspValveBin.equals("1")) {
//            d.setSuspValveOnCount(nz(d.getSuspValveOnCount()) + 1);
//        }
//        if (prev != null && prevSuspValveBin.equals("1") && newSuspValveBin.equals("0")) {
//            d.setSuspValveOffCount(nz(d.getSuspValveOffCount()) + 1);
//        }
//
//        // --- Suspension adjustment (level → ON if >0) ---
//        if (prev != null && prevSuspAdjBin.equals("0") && newSuspAdjBin.equals("1")) {
//            d.setSuspAdjustOnCount(nz(d.getSuspAdjustOnCount()) + 1);
//        }
//        if (prev != null && prevSuspAdjBin.equals("1") && newSuspAdjBin.equals("0")) {
//            d.setSuspAdjustOffCount(nz(d.getSuspAdjustOffCount()) + 1);
//        }
//
//        // --- Lumbar compressor ---
//        if (prev != null && prevLumCompBin.equals("0") && newLumCompBin.equals("1")) {
//            d.setLumbarCompressorOnCount(nz(d.getLumbarCompressorOnCount()) + 1);
//        }
//        if (prev != null && prevLumCompBin.equals("1") && newLumCompBin.equals("0")) {
//            d.setLumbarCompressorOffCount(nz(d.getLumbarCompressorOffCount()) + 1);
//        }
//
//        // --- Lumbar valve2 ---
//        if (prev != null && prevLumV2Bin.equals("0") && newLumV2Bin.equals("1")) {
//            d.setLumbarValve2OnCount(nz(d.getLumbarValve2OnCount()) + 1);
//        }
//        if (prev != null && prevLumV2Bin.equals("1") && newLumV2Bin.equals("0")) {
//            d.setLumbarValve2OffCount(nz(d.getLumbarValve2OffCount()) + 1);
//        }
//
//        // --- Lumbar valve3 ---
//        if (prev != null && prevLumV3Bin.equals("0") && newLumV3Bin.equals("1")) {
//            d.setLumbarValve3OnCount(nz(d.getLumbarValve3OnCount()) + 1);
//        }
//        if (prev != null && prevLumV3Bin.equals("1") && newLumV3Bin.equals("0")) {
//            d.setLumbarValve3OffCount(nz(d.getLumbarValve3OffCount()) + 1);
//        }
//
//        // --- Fan ---
//        if (prev != null && prevFanBin.equals("0") && newFanBin.equals("1")) {
//            d.setFanOnCount(nz(d.getFanOnCount()) + 1);
//        }
//        if (prev != null && prevFanBin.equals("1") && newFanBin.equals("0")) {
//            d.setFanOffCount(nz(d.getFanOffCount()) + 1);
//        }
//
//        // --- Heater low/high ON events ---
//        if (prev != null && prevLowBin.equals("0") && newLowBin.equals("1")) {
//            d.setHeaterLowOnCount(nz(d.getHeaterLowOnCount()) + 1);
//        }
//        if (prev != null && prevHighBin.equals("0") && newHighBin.equals("1")) {
//            d.setHeaterHighOnCount(nz(d.getHeaterHighOnCount()) + 1);
//        }
//
//        // --- Heater OFF events: previously any ON, now both OFF ---
//        boolean prevHeaterOn  = prev != null && ("1".equals(prevLowBin) || "1".equals(prevHighBin));
//        boolean nowHeaterOff  = "0".equals(newLowBin) && "0".equals(newHighBin);
//        if (prev != null && prevHeaterOn && nowHeaterOff) {
//            d.setHeaterOffCount(nz(d.getHeaterOffCount()) + 1);
//        }
//
//        // 6) Apply latest height + occupied
//        if (latestHeight != null) d.setSeatHeight(latestHeight);
//        if (latestOccupied != null) d.setOccupied(latestOccupied);
//
//        // ✅ Set userLoggedIn = true when userId is present
//        d.setUserLoggedIn(true);
//
//        d.setTimestamp(Instant.now());
//
//        seatDataRepo.save(d);
//        System.out.println("💾 SeatData saved with updated counters (" + topic + ")");
//
//        // ✅ Auto-recalculate comfort after seat data change
//        recalculateComfort(userId);
//    }
//
//
//    // -------------------------------------------------------------------------
//    // MAP RAW HARDWARE MESSAGES (HW1, HW2)
//    // -------------------------------------------------------------------------
//    private void mapHardwareValue(Long userId, String topic, String hw, String val) {
//
//        // ✅ Get latest row for this user
//        SeatData latest = seatDataRepo.findTop1ByUserIdOrderByTimestampDesc(userId);
//
//        if (latest == null) {
//            latest = new SeatData();
//            latest.setUserId(userId);
//        }
//
//        // ✅ Update only changed field
//        if ("HW1".equals(hw)) {
//            latest.setHw1Status(val);
//        }
//
//        if ("HW2".equals(hw)) {
//            latest.setHw2Status(val);
//        }
//
//        // ✅ Always update timestamp
//        latest.setTimestamp(Instant.now());
//
//        seatDataRepo.save(latest);
//
//        System.out.println("✅ HW Updated → " + hw + " = " + val);
//    }
////    public void handleBlePayload(String payload) {
////        try {
////            JsonNode root = objectMapper.readTree(payload);
////
////            if (!root.has("logs")) return;
////
////            for (JsonNode log : root.get("logs")) {
////
////                JsonNode command = log.get("commandSent");
////                if (command == null) continue;
////
////                Long userId = command.has("userId")
////                        ? command.get("userId").asLong()
////                        : defaultUserId;
////
////                // -------------------------------
////                // CASE 1: topic-based (same as MQTT)
////                // -------------------------------
////                if (command.has("topic")) {
////                    String topic = command.get("topic").asText();
////                    String value = command.get("value").asText();
////
////                    saveSeatDataUpdate(userId, topic, value);
////                }
////
////                // -------------------------------
////                // CASE 2: FULL STATE OBJECT (IMPORTANT)
////                // -------------------------------
////                else {
////                    handleBleStateObject(userId, command);
////                }
////            }
////
////        } catch (Exception e) {
////            System.err.println("❌ BLE parse error");
////            e.printStackTrace();
////        }
////    }
////    private void handleBleStateObject(Long userId, JsonNode command) {
////
////        // Suspension
////        JsonNode susp = command.get("suspension");
////        if (susp != null) {
////            saveSeatDataUpdate(userId, "seat/suspension/compressor1",
////                    susp.path("compressorActive").asText());
////
////            saveSeatDataUpdate(userId, "seat/suspension/valve1",
////                    susp.path("valveActive").asText());
////        }
////
////        // Lumbar
////        JsonNode lum = command.get("lumbar");
////        if (lum != null) {
////            saveSeatDataUpdate(userId, "seat/lumbar/compressor2",
////                    lum.path("compressorActive").asText());
////
////            saveSeatDataUpdate(userId, "seat/lumbar/valve2",
////                    lum.path("valve1Active").asText());
////
////            saveSeatDataUpdate(userId, "seat/lumbar/valve3",
////                    lum.path("valve2Active").asText());
////        }
////
////        // Climate
////        JsonNode clim = command.get("climate");
////        if (clim != null) {
////            saveSeatDataUpdate(userId, "seat/heater1",
////                    clim.path("heater1Active").asText());
////
////            saveSeatDataUpdate(userId, "seat/heater2",
////                    clim.path("heater2Active").asText());
////
////            saveSeatDataUpdate(userId, "seat/fan",
////                    clim.path("fanOn").asText());
////        }
////    }
//
//    // -------------------------------------------------------------------------
//    // MARK PERSONALIZATION AS LOADED FOR THE CURRENT SESSION
//    // -------------------------------------------------------------------------
//    private void markPersonalizationLoaded(Long userId) {
//        if (userId == null) return;
//        SeatData latest = seatDataRepo.findTop1ByUserIdOrderByTimestampDesc(userId);
//        if (latest != null) {
//            latest.setPersonalizationLoaded(true);
//            seatDataRepo.save(latest);
//        }
//    }
//
//    // -------------------------------------------------------------------------
//    // AUTO-RECALCULATE COMFORT AFTER DATA/PERSONALIZATION CHANGE
//    // -------------------------------------------------------------------------
//    private void recalculateComfort(Long userId) {
//        try {
//            if (userId == null) return;
//
//            // Delegate to the single source of truth: it fetches the latest
//            // telemetry + latest personalization, applies the gated state
//            // machine, and persists score + status (so new users correctly get
//            // a PERSONALIZE_SEAT record instead of no record at all).
//            ComfortDto result = comfortUsageService.persistComfort(userId);
//
//            System.out.println("✅ Comfort recalculated → score=" + result.getComfortScore()
//                    + ", status=" + result.getStatus() + " (userId=" + userId + ")");
//
//        } catch (Exception e) {
//            System.err.println("⚠ Comfort recalculation failed for userId=" + userId);
//            e.printStackTrace();
//        }
//    }
//}









package com.example.demo.service;

import com.example.demo.model.SeatData;
import com.example.demo.model.SeatPersonalization;
import com.example.demo.model.ComfortUsage;
import com.example.demo.dto.ComfortDto;
import com.example.demo.repo.SeatDataRepository;
import com.example.demo.repo.SeatPersonalizationRepository;
import com.example.demo.repo.ComfortUsageRepository;
import com.example.demo.service.ComfortUsageService;
import com.example.demo.security.AesDecrypt;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import jakarta.annotation.PostConstruct;
import jakarta.annotation.PreDestroy;
import org.eclipse.paho.client.mqttv3.*;
import org.eclipse.paho.client.mqttv3.persist.MemoryPersistence;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.util.UUID;

@Service
public class MqttClientService implements MqttCallback {

    @Value("${mqtt.broker}")
    private String brokerUrl;

    @Value("${mqtt.username}")
    private String username;

    @Value("${mqtt.password}")
    private String password;

    @Value("${mqtt.client-id-prefix}")
    private String clientIdPrefix;

    @Value("${mqtt.topic}")
    private String rootTopic;

    // Default user if raw HW messages have no userId
    @Value("${seat.default-user-id:6}")
    private Long defaultUserId;

    private MqttClient client;
    private final ObjectMapper objectMapper = new ObjectMapper();

    private final SeatPersonalizationRepository seatPersonalizationRepo;
    private final SeatDataRepository seatDataRepo;
    private final ComfortUsageService comfortUsageService;
    private final ComfortUsageRepository comfortUsageRepo;

    // Cached height + occupancy (always latest)
    private Double latestHeight = null;
    private Boolean latestOccupied = null;

    public MqttClientService(
            SeatPersonalizationRepository seatPersonalizationRepo,
            SeatDataRepository seatDataRepo,
            ComfortUsageService comfortUsageService,
            ComfortUsageRepository comfortUsageRepo
    ) {
        this.seatPersonalizationRepo = seatPersonalizationRepo;
        this.seatDataRepo = seatDataRepo;
        this.comfortUsageService = comfortUsageService;
        this.comfortUsageRepo = comfortUsageRepo;
    }

    // -------------------------------------------------------------------------
    // MQTT CONNECTION
    // -------------------------------------------------------------------------
    @PostConstruct
    public void connect() {
        try {
            client = new MqttClient(
                    brokerUrl,
                    clientIdPrefix + UUID.randomUUID(),
                    new MemoryPersistence()
            );

            MqttConnectOptions opt = new MqttConnectOptions();
            opt.setUserName(username);
            opt.setPassword(password.toCharArray());
            opt.setCleanSession(true);

            client.setCallback(this);
            client.connect(opt);

            client.subscribe(rootTopic);

            System.out.println("✔ Connected to broker");
            System.out.println("✔ Subscribed to " + rootTopic);

        } catch (Exception e) {
            System.err.println("❌ MQTT Connect Error");
            e.printStackTrace();
        }
    }

    @PreDestroy
    public void shutdown() {
        try {
            if (client.isConnected()) {
                client.disconnect();
                client.close();
            }
        } catch (Exception ignored) {}
    }

    // -------------------------------------------------------------------------
    // MQTT MESSAGE HANDLER
    // -------------------------------------------------------------------------
    @Override
//    public void messageArrived(String topic, MqttMessage message) {
////        String payload = new String(message.getPayload(), StandardCharsets.UTF_8);
////    	String rawMessage = new String(message.getPayload(), StandardCharsets.UTF_8);
////    	String payload = rawMessage;
////
////    	try {
////    	    // Attempt AES decrypt — ignore if fails
////    	    payload = AesDecrypt.decrypt(payload);
////
////    	    System.out.println("🔓 AES decrypted payload = " + payload);
////    	} catch (Exception e) {
////    	    // Not encrypted — continue normal processing
////    	    System.out.println("⚠ Payload not encrypted or invalid AES, using raw = " + rawMessage);
////    	}
//    	String payload = new String(message.getPayload(), StandardCharsets.UTF_8);
//        System.out.println("📩 [" + topic + "] " + payload);
//
//        try {
//
//            if (topic.equals("seat/personalize")) {
//                handleSeatPersonalization(payload);
//                return;
//            }
//
//            if (topic.equals("seat/Height")) {
//                handleHeightPayload(payload);
//                return;
//            }
//
//            if (topic.startsWith("seat/")) {
//                handleSeatDataPayload(topic, payload);
//                return;
//            }
//
//            System.out.println("⚠ Unhandled topic: " + topic);
//
//        } catch (Exception e) {
//            System.err.println("❌ MQTT Handling Error");
//            e.printStackTrace();
//        }
//    }
    public void messageArrived(String topic, MqttMessage message) {

        String payload = new String(message.getPayload(), StandardCharsets.UTF_8);
        System.out.println("📩 [" + topic + "] " + payload);

        try {

            // ✅ FIRST handle HW signals (HW1/HW2)
            if (!payload.trim().startsWith("{") && payload.contains("HW")) {
                handleSeatDataPayload(topic, payload);
                return;
            }

            if (topic.equals("seat/personalize")) {
                handleSeatPersonalization(payload);
                return;
            }

            if (topic.equals("seat/Height")) {
                handleHeightPayload(payload);
                return;
            }

            if (topic.startsWith("seat/")) {
                handleSeatDataPayload(topic, payload);
                return;
            }

            System.out.println("⚠ Unhandled topic: " + topic);

        } catch (Exception e) {
            System.err.println("❌ MQTT Handling Error");
            e.printStackTrace();
        }
    }
    @Override
    public void connectionLost(Throwable t) {
        System.err.println("⚠ MQTT Lost – reconnecting");
        connect();
    }

    @Override public void deliveryComplete(IMqttDeliveryToken t) {}

    // -------------------------------------------------------------------------
    // 1) HANDLE SEAT PERSONALIZATION
    // -------------------------------------------------------------------------
    private void handleSeatPersonalization(String payload) {

        try {
            JsonNode json = objectMapper.readTree(payload);

            SeatPersonalization sp = new SeatPersonalization();

            if (json.has("userId")) sp.setUserId(json.get("userId").asLong());

            JsonNode susp = json.get("suspension");
            if (susp != null) {
                sp.setSuspensionCompressorActive(susp.path("compressorActive").asInt());
                sp.setSuspensionCompressorLevel(susp.path("compressorLevel").asInt());
                sp.setSuspensionValveActive(susp.path("valveActive").asInt());
            }

            JsonNode lum = json.get("lumbar");
            if (lum != null) {
                sp.setLumbarCompressorActive(lum.path("compressorActive").asInt());
                sp.setLumbarValve1Active(lum.path("valve1Active").asInt());
                sp.setLumbarValve2Active(lum.path("valve2Active").asInt());
                sp.setLumbarCompressorLevel(lum.path("compressorLevel").asInt());
            }

            JsonNode clim = json.get("climate");
            if (clim != null) {
                sp.setClimateHeater1Active(clim.path("heater1Active").asInt());
                sp.setClimateHeater2Active(clim.path("heater2Active").asInt());
                sp.setClimateFanOn(clim.path("fanOn").asInt());
            }

            sp.setTimestamp(Instant.now());
            seatPersonalizationRepo.save(sp);

            System.out.println("💾 Saved SeatPersonalization");

            // Saving a profile makes it the active/loaded profile for the
            // session → mark loaded so comfort can reach IDEAL_COMFORT. Must
            // run BEFORE recalculateComfort so the recalc sees the flag.
            markPersonalizationLoaded(sp.getUserId());

            // ✅ Auto-recalculate comfort after personalization change
            recalculateComfort(sp.getUserId());

        } catch (Exception e) {
            System.err.println("❌ Error in seat/personalize");
            e.printStackTrace();
        }
    }

    // -------------------------------------------------------------------------
    // 2) HANDLE HEIGHT + OCCUPANCY
    // -------------------------------------------------------------------------
    private void handleHeightPayload(String payload) {

        try {
            String p = payload.trim();

            if (p.startsWith("D:")) {
                latestHeight = Double.valueOf(p.substring(2));
                System.out.println("📏 Height = " + latestHeight);
                return;
            }

            if (p.startsWith("O:")) {
                latestOccupied = p.endsWith("1");
                System.out.println("🪑 Occupied = " + latestOccupied);
                return;
            }

            // JSON format support: {"height":12.3, "occupied":true}
            if (p.startsWith("{")) {
                JsonNode json = objectMapper.readTree(p);
                if (json.has("height"))      latestHeight = json.get("height").asDouble();
                if (json.has("occupied"))    latestOccupied = json.get("occupied").asBoolean();
            }

        } catch (Exception e) {
            System.err.println("⚠ Invalid Height Payload: " + payload);
        }
    }

    // -------------------------------------------------------------------------
    // 3) HANDLE SEAT/xxx → SAVE INTO SEATDATA TABLE
    // -------------------------------------------------------------------------
    private void handleSeatDataPayload(String topic, String payload) {

        try {

            String trimmed = payload.trim();

            // ------------------------------------------------------
            // RAW HW FORMAT → "HW1:1"
            // ------------------------------------------------------
            if (!trimmed.startsWith("{") && trimmed.contains(":")) {
                String[] parts = trimmed.split(":");
                if (parts.length == 2) {
                    mapHardwareValue(
                            defaultUserId,
                            topic,
                            parts[0].trim(),
                            parts[1].trim()
                    );
                }
                return;
            }

            // ------------------------------------------------------
            // JSON PAYLOAD
            // ------------------------------------------------------
            JsonNode json = objectMapper.readTree(trimmed);

            if (!json.has("userId")) {
                System.out.println("⚠ Missing userId → Ignored");
                return;
            }

            Long userId = json.get("userId").asLong();
            int newValue = json.has("value") ? json.get("value").asInt() : 0;

            saveSeatDataUpdate(userId, topic, String.valueOf(newValue));

        } catch (Exception e) {
            System.err.println("❌ Error saving seat data " + topic);
            e.printStackTrace();
        }
    }
    private String to01(String v) {
        if (v == null) return "0";
        try {
            int num = Integer.parseInt(v.trim());
            return num > 0 ? "1" : "0";
        } catch (Exception e) {
            return "0";
        }
    }

    private long nz(Long v) {
        return v == null ? 0L : v;
    }


    // -------------------------------------------------------------------------
    // SAVE A NEW ROW WITH MERGED FIELDS
    // -------------------------------------------------------------------------
    private void saveSeatDataUpdate(Long userId, String topic, String value) {

        SeatData prev = seatDataRepo.findTop1ByUserIdOrderByTimestampDesc(userId);

        SeatData d = new SeatData();
        d.setUserId(userId);

        // 1) Copy previous values (state + counts)
        if (prev != null) {
            // state fields
            d.setSuspensionCompressor1(prev.getSuspensionCompressor1());
            d.setSuspensionValve1(prev.getSuspensionValve1());
            d.setSuspensionCompressor1Adjustment(prev.getSuspensionCompressor1Adjustment());

            d.setLumbarCompressor2(prev.getLumbarCompressor2());
            d.setLumbarValve2(prev.getLumbarValve2());
            d.setLumbarValve3(prev.getLumbarValve3());

            d.setHeater1(prev.getHeater1());
            d.setHeater2(prev.getHeater2());
            d.setFan(prev.getFan());

            d.setSeatHeight(prev.getSeatHeight());
            d.setOccupied(prev.getOccupied());

            // Carry the session's "profile loaded" flag forward so ongoing
            // telemetry does not silently reset the comfort status.
            d.setPersonalizationLoaded(prev.getPersonalizationLoaded());

            // counters
            d.setSuspCompressorOnCount(prev.getSuspCompressorOnCount());
            d.setSuspCompressorOffCount(prev.getSuspCompressorOffCount());
            d.setSuspValveOnCount(prev.getSuspValveOnCount());
            d.setSuspValveOffCount(prev.getSuspValveOffCount());
            d.setSuspAdjustOnCount(prev.getSuspAdjustOnCount());
            d.setSuspAdjustOffCount(prev.getSuspAdjustOffCount());

            d.setLumbarCompressorOnCount(prev.getLumbarCompressorOnCount());
            d.setLumbarCompressorOffCount(prev.getLumbarCompressorOffCount());
            d.setLumbarValve2OnCount(prev.getLumbarValve2OnCount());
            d.setLumbarValve2OffCount(prev.getLumbarValve2OffCount());
            d.setLumbarValve3OnCount(prev.getLumbarValve3OnCount());
            d.setLumbarValve3OffCount(prev.getLumbarValve3OffCount());

            d.setFanOnCount(prev.getFanOnCount());
            d.setFanOffCount(prev.getFanOffCount());

            d.setHeaterLowOnCount(prev.getHeaterLowOnCount());
            d.setHeaterHighOnCount(prev.getHeaterHighOnCount());
            d.setHeaterOffCount(prev.getHeaterOffCount());
        }

        // 2) Get previous binary states BEFORE applying new value
        String prevSuspCompBin   = to01(prev != null ? prev.getSuspensionCompressor1() : null);
        String prevSuspValveBin  = to01(prev != null ? prev.getSuspensionValve1() : null);
        String prevSuspAdjBin    = to01(prev != null ? prev.getSuspensionCompressor1Adjustment() : null);

        String prevLumCompBin    = to01(prev != null ? prev.getLumbarCompressor2() : null);
        String prevLumV2Bin      = to01(prev != null ? prev.getLumbarValve2() : null);
        String prevLumV3Bin      = to01(prev != null ? prev.getLumbarValve3() : null);

        String prevFanBin        = to01(prev != null ? prev.getFan() : null);
        String prevLowBin        = to01(prev != null ? prev.getHeater1() : null);
        String prevHighBin       = to01(prev != null ? prev.getHeater2() : null);

        // 3) Apply update from this topic to NEW row
        switch (topic) {
            case "seat/suspension/compressor1" ->
                    d.setSuspensionCompressor1(value);
            case "seat/suspension/valve1" ->
                    d.setSuspensionValve1(value);
            case "seat/suspension/compressor1/adjustment" ->
                    d.setSuspensionCompressor1Adjustment(value);

            case "seat/lumbar/compressor2" ->
                    d.setLumbarCompressor2(value);
            case "seat/lumbar/valve2" ->
                    d.setLumbarValve2(value);
            case "seat/lumbar/valve3" ->
                    d.setLumbarValve3(value);

            case "seat/heater1" ->
                    d.setHeater1(value);
            case "seat/heater2" ->
                    d.setHeater2(value);
            case "seat/fan" ->
                    d.setFan(value);
        }

        // 4) Compute NEW binary states after update
        String newSuspCompBin   = to01(d.getSuspensionCompressor1());
        String newSuspValveBin  = to01(d.getSuspensionValve1());
        String newSuspAdjBin    = to01(d.getSuspensionCompressor1Adjustment());

        String newLumCompBin    = to01(d.getLumbarCompressor2());
        String newLumV2Bin      = to01(d.getLumbarValve2());
        String newLumV3Bin      = to01(d.getLumbarValve3());

        String newFanBin        = to01(d.getFan());
        String newLowBin        = to01(d.getHeater1());
        String newHighBin       = to01(d.getHeater2());

        // 5) Count transitions per component

        // --- Suspension compressor ---
        if (prev != null && prevSuspCompBin.equals("0") && newSuspCompBin.equals("1")) {
            d.setSuspCompressorOnCount(nz(d.getSuspCompressorOnCount()) + 1);
        }
        if (prev != null && prevSuspCompBin.equals("1") && newSuspCompBin.equals("0")) {
            d.setSuspCompressorOffCount(nz(d.getSuspCompressorOffCount()) + 1);
        }

        // --- Suspension valve ---
        if (prev != null && prevSuspValveBin.equals("0") && newSuspValveBin.equals("1")) {
            d.setSuspValveOnCount(nz(d.getSuspValveOnCount()) + 1);
        }
        if (prev != null && prevSuspValveBin.equals("1") && newSuspValveBin.equals("0")) {
            d.setSuspValveOffCount(nz(d.getSuspValveOffCount()) + 1);
        }

        // --- Suspension adjustment (level → ON if >0) ---
        if (prev != null && prevSuspAdjBin.equals("0") && newSuspAdjBin.equals("1")) {
            d.setSuspAdjustOnCount(nz(d.getSuspAdjustOnCount()) + 1);
        }
        if (prev != null && prevSuspAdjBin.equals("1") && newSuspAdjBin.equals("0")) {
            d.setSuspAdjustOffCount(nz(d.getSuspAdjustOffCount()) + 1);
        }

        // --- Lumbar compressor ---
        if (prev != null && prevLumCompBin.equals("0") && newLumCompBin.equals("1")) {
            d.setLumbarCompressorOnCount(nz(d.getLumbarCompressorOnCount()) + 1);
        }
        if (prev != null && prevLumCompBin.equals("1") && newLumCompBin.equals("0")) {
            d.setLumbarCompressorOffCount(nz(d.getLumbarCompressorOffCount()) + 1);
        }

        // --- Lumbar valve2 ---
        if (prev != null && prevLumV2Bin.equals("0") && newLumV2Bin.equals("1")) {
            d.setLumbarValve2OnCount(nz(d.getLumbarValve2OnCount()) + 1);
        }
        if (prev != null && prevLumV2Bin.equals("1") && newLumV2Bin.equals("0")) {
            d.setLumbarValve2OffCount(nz(d.getLumbarValve2OffCount()) + 1);
        }

        // --- Lumbar valve3 ---
        if (prev != null && prevLumV3Bin.equals("0") && newLumV3Bin.equals("1")) {
            d.setLumbarValve3OnCount(nz(d.getLumbarValve3OnCount()) + 1);
        }
        if (prev != null && prevLumV3Bin.equals("1") && newLumV3Bin.equals("0")) {
            d.setLumbarValve3OffCount(nz(d.getLumbarValve3OffCount()) + 1);
        }

        // --- Fan ---
        if (prev != null && prevFanBin.equals("0") && newFanBin.equals("1")) {
            d.setFanOnCount(nz(d.getFanOnCount()) + 1);
        }
        if (prev != null && prevFanBin.equals("1") && newFanBin.equals("0")) {
            d.setFanOffCount(nz(d.getFanOffCount()) + 1);
        }

        // --- Heater low/high ON events ---
        if (prev != null && prevLowBin.equals("0") && newLowBin.equals("1")) {
            d.setHeaterLowOnCount(nz(d.getHeaterLowOnCount()) + 1);
        }
        if (prev != null && prevHighBin.equals("0") && newHighBin.equals("1")) {
            d.setHeaterHighOnCount(nz(d.getHeaterHighOnCount()) + 1);
        }

        // --- Heater OFF events: previously any ON, now both OFF ---
        boolean prevHeaterOn  = prev != null && ("1".equals(prevLowBin) || "1".equals(prevHighBin));
        boolean nowHeaterOff  = "0".equals(newLowBin) && "0".equals(newHighBin);
        if (prev != null && prevHeaterOn && nowHeaterOff) {
            d.setHeaterOffCount(nz(d.getHeaterOffCount()) + 1);
        }

        // 6) Apply latest height + occupied
        if (latestHeight != null) d.setSeatHeight(latestHeight);
        if (latestOccupied != null) d.setOccupied(latestOccupied);

        // ✅ Set userLoggedIn = true when userId is present
        d.setUserLoggedIn(true);

        d.setTimestamp(Instant.now());

        seatDataRepo.save(d);
        System.out.println("💾 SeatData saved with updated counters (" + topic + ")");

        // ✅ Auto-recalculate comfort after seat data change
        recalculateComfort(userId);
    }


    // -------------------------------------------------------------------------
    // MAP RAW HARDWARE MESSAGES (HW1, HW2)
    // -------------------------------------------------------------------------
    private void mapHardwareValue(Long userId, String topic, String hw, String val) {

        // ✅ Get latest row for this user
        SeatData latest = seatDataRepo.findTop1ByUserIdOrderByTimestampDesc(userId);

        if (latest == null) {
            latest = new SeatData();
            latest.setUserId(userId);
        }

        // ✅ Update only changed field
        if ("HW1".equals(hw)) {
            latest.setHw1Status(val);
        }

        if ("HW2".equals(hw)) {
            latest.setHw2Status(val);
        }

        // ✅ Always update timestamp
        latest.setTimestamp(Instant.now());

        seatDataRepo.save(latest);

        System.out.println("✅ HW Updated → " + hw + " = " + val);
    }
//    public void handleBlePayload(String payload) {
//        try {
//            JsonNode root = objectMapper.readTree(payload);
//
//            if (!root.has("logs")) return;
//
//            for (JsonNode log : root.get("logs")) {
//
//                JsonNode command = log.get("commandSent");
//                if (command == null) continue;
//
//                Long userId = command.has("userId")
//                        ? command.get("userId").asLong()
//                        : defaultUserId;
//
//                // -------------------------------
//                // CASE 1: topic-based (same as MQTT)
//                // -------------------------------
//                if (command.has("topic")) {
//                    String topic = command.get("topic").asText();
//                    String value = command.get("value").asText();
//
//                    saveSeatDataUpdate(userId, topic, value);
//                }
//
//                // -------------------------------
//                // CASE 2: FULL STATE OBJECT (IMPORTANT)
//                // -------------------------------
//                else {
//                    handleBleStateObject(userId, command);
//                }
//            }
//
//        } catch (Exception e) {
//            System.err.println("❌ BLE parse error");
//            e.printStackTrace();
//        }
//    }
//    private void handleBleStateObject(Long userId, JsonNode command) {
//
//        // Suspension
//        JsonNode susp = command.get("suspension");
//        if (susp != null) {
//            saveSeatDataUpdate(userId, "seat/suspension/compressor1",
//                    susp.path("compressorActive").asText());
//
//            saveSeatDataUpdate(userId, "seat/suspension/valve1",
//                    susp.path("valveActive").asText());
//        }
//
//        // Lumbar
//        JsonNode lum = command.get("lumbar");
//        if (lum != null) {
//            saveSeatDataUpdate(userId, "seat/lumbar/compressor2",
//                    lum.path("compressorActive").asText());
//
//            saveSeatDataUpdate(userId, "seat/lumbar/valve2",
//                    lum.path("valve1Active").asText());
//
//            saveSeatDataUpdate(userId, "seat/lumbar/valve3",
//                    lum.path("valve2Active").asText());
//        }
//
//        // Climate
//        JsonNode clim = command.get("climate");
//        if (clim != null) {
//            saveSeatDataUpdate(userId, "seat/heater1",
//                    clim.path("heater1Active").asText());
//
//            saveSeatDataUpdate(userId, "seat/heater2",
//                    clim.path("heater2Active").asText());
//
//            saveSeatDataUpdate(userId, "seat/fan",
//                    clim.path("fanOn").asText());
//        }
//    }

    // -------------------------------------------------------------------------
    // MARK PERSONALIZATION AS LOADED FOR THE CURRENT SESSION
    // -------------------------------------------------------------------------
    private void markPersonalizationLoaded(Long userId) {
        if (userId == null) return;
        SeatData latest = seatDataRepo.findTop1ByUserIdOrderByTimestampDesc(userId);
        if (latest != null) {
            latest.setPersonalizationLoaded(true);
            seatDataRepo.save(latest);
        }
    }

    // -------------------------------------------------------------------------
    // AUTO-RECALCULATE COMFORT AFTER DATA/PERSONALIZATION CHANGE
    // -------------------------------------------------------------------------
    private void recalculateComfort(Long userId) {
        try {
            if (userId == null) return;

            // Delegate to the single source of truth: it fetches the latest
            // telemetry + latest personalization, applies the gated state
            // machine, and persists score + status (so new users correctly get
            // a PERSONALIZE_SEAT record instead of no record at all).
            ComfortDto result = comfortUsageService.persistComfort(userId);

            System.out.println("✅ Comfort recalculated → score=" + result.getComfortScore()
                    + ", status=" + result.getStatus() + " (userId=" + userId + ")");

        } catch (Exception e) {
            System.err.println("⚠ Comfort recalculation failed for userId=" + userId);
            e.printStackTrace();
        }
    }
}