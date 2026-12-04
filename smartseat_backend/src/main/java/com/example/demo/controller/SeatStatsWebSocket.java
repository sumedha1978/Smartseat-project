package com.example.demo.controller;

import com.example.demo.dto.ComfortDto;
import com.example.demo.model.SeatData;
import com.example.demo.model.SeatPersonalization;
import com.example.demo.repo.SeatDataRepository;
import com.example.demo.repo.SeatPersonalizationRepository;
import com.example.demo.service.ComfortUsageService;
import com.example.demo.service.SeatStatsService;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.web.socket.CloseStatus;
import org.springframework.web.socket.TextMessage;
import org.springframework.web.socket.WebSocketSession;
import org.springframework.web.socket.handler.TextWebSocketHandler;

import java.util.Map;
import java.util.Optional;
import java.util.concurrent.ConcurrentHashMap;

@Component
public class SeatStatsWebSocket extends TextWebSocketHandler {

    private final SeatStatsService seatStatsService;
    private final ObjectMapper objectMapper;
    private final ComfortUsageService comfortUsageService;
    private final SeatDataRepository seatDataRepo;
    private final SeatPersonalizationRepository seatPersonalizationRepo;

    private static class SessionInfo {
        String type;
        Long userId;

        SessionInfo(String type, Long userId) {
            this.type = type;
            this.userId = userId;
        }
    }

    private final Map<WebSocketSession, SessionInfo> sessions = new ConcurrentHashMap<>();

    @Autowired
    public SeatStatsWebSocket(
            SeatStatsService seatStatsService,
            ObjectMapper objectMapper,
            ComfortUsageService comfortUsageService,
            SeatDataRepository seatDataRepo,
            SeatPersonalizationRepository seatPersonalizationRepo) {
        this.seatStatsService = seatStatsService;
        this.objectMapper = objectMapper;
        this.comfortUsageService = comfortUsageService;
        this.seatDataRepo = seatDataRepo;
        this.seatPersonalizationRepo = seatPersonalizationRepo;
    }

    @Override
    public void afterConnectionEstablished(WebSocketSession session) throws Exception {
        // URI format: /ws/seatstats/{type}/{userId}
        String path = session.getUri().getPath();
        String[] parts = path.split("/");
        
        if (parts.length >= 2) {
            String userIdStr = parts[parts.length - 1];
            String type = parts[parts.length - 2];
            try {
                Long userId = Long.parseLong(userIdStr);
                sessions.put(session, new SessionInfo(type, userId));
                sendUpdate(session, type, userId);
            } catch (NumberFormatException e) {
                System.err.println("Invalid userId in WebSocket URI: " + path);
            }
        }
    }

    @Override
    public void afterConnectionClosed(WebSocketSession session, CloseStatus status) {
        sessions.remove(session);
    }

    @Override
    public void handleTransportError(WebSocketSession session, Throwable exception) {
        sessions.remove(session);
    }

    @Scheduled(fixedRate = 5000)
    public void broadcastUpdates() {
        for (Map.Entry<WebSocketSession, SessionInfo> entry : sessions.entrySet()) {
            WebSocketSession session = entry.getKey();
            SessionInfo info = entry.getValue();
            if (session.isOpen()) {
                sendUpdate(session, info.type, info.userId);
            }
        }
    }

    private void sendUpdate(WebSocketSession session, String type, Long userId) {
        try {
            if ("stats".equals(type)) {
                Object stats = seatStatsService.calculateSeatStats(userId);
                session.sendMessage(new TextMessage(objectMapper.writeValueAsString(stats)));
            } else if ("maintenance".equals(type)) {
                Object alerts = seatStatsService.getAllMaintenanceAlerts(userId);
                session.sendMessage(new TextMessage(objectMapper.writeValueAsString(alerts)));
            } else if ("comfort".equals(type)) {
                Optional<SeatData> dataOpt = seatDataRepo.findTopByUserIdOrderByTimestampDesc(userId);
                Optional<SeatPersonalization> prefOpt = seatPersonalizationRepo.findTopByUserIdOrderByTimestampDesc(userId);
                ComfortDto comfort;
                if (dataOpt.isPresent() && prefOpt.isPresent()) {
                    comfort = comfortUsageService.calculateComfort(dataOpt.get(), prefOpt.get());
                } else {
                    comfort = ComfortDto.inactive();
                }
                session.sendMessage(new TextMessage(objectMapper.writeValueAsString(comfort)));
            }
        } catch (Exception e) {
            System.err.println("Failed to send SeatStats WebSocket update: " + e.getMessage());
        }
    }
}
