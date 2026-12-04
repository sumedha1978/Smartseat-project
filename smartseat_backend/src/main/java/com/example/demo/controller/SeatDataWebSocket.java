package com.example.demo.controller;

import com.example.demo.model.SeatData;
import com.example.demo.repo.SeatDataRepository;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.web.socket.CloseStatus;
import org.springframework.web.socket.TextMessage;
import org.springframework.web.socket.WebSocketSession;
import org.springframework.web.socket.handler.TextWebSocketHandler;

import java.util.List;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

@Component
public class SeatDataWebSocket extends TextWebSocketHandler {

    private final SeatDataRepository repo;
    private final ObjectMapper objectMapper;

    // Map to keep track of sessions and their requested type
    private final Map<WebSocketSession, String> sessions = new ConcurrentHashMap<>();

    @Autowired
    public SeatDataWebSocket(SeatDataRepository repo, ObjectMapper objectMapper) {
        this.repo = repo;
        this.objectMapper = objectMapper;
    }

    @Override
    public void afterConnectionEstablished(WebSocketSession session) throws Exception {
        // Extract type from URI: /ws/seatdata/all-latest or /ws/seatdata/connectivity
        String uri = session.getUri().getPath();
        String type = uri.substring(uri.lastIndexOf('/') + 1);
        sessions.put(session, type);
        sendUpdate(session, type);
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
        for (Map.Entry<WebSocketSession, String> entry : sessions.entrySet()) {
            WebSocketSession session = entry.getKey();
            String type = entry.getValue();
            if (session.isOpen()) {
                sendUpdate(session, type);
            }
        }
    }

    private void sendUpdate(WebSocketSession session, String type) {
        try {
            if ("all-latest".equals(type)) {
                List<SeatData> data = repo.findAllLatestByUser();
                session.sendMessage(new TextMessage(objectMapper.writeValueAsString(data)));
            } else if ("connectivity".equals(type)) {
                SeatData latest = repo.findTop1ByOrderByTimestampDesc();
                Map<String, String> summary = latest == null 
                    ? Map.of("hw1Status", "0", "hw2Status", "0")
                    : Map.of(
                        "hw1Status", "1".equals(latest.getHw1Status()) ? "1" : "0",
                        "hw2Status", "1".equals(latest.getHw2Status()) ? "1" : "0"
                    );
                session.sendMessage(new TextMessage(objectMapper.writeValueAsString(summary)));
            }
        } catch (Exception e) {
            System.err.println("Failed to send WebSocket update: " + e.getMessage());
        }
    }
}
