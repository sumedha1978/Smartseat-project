package com.example.demo.config;

import com.example.demo.controller.SeatDataWebSocket;
import com.example.demo.controller.SeatStatsWebSocket;
import org.springframework.context.annotation.Configuration;
import org.springframework.scheduling.annotation.EnableScheduling;
import org.springframework.web.socket.config.annotation.EnableWebSocket;
import org.springframework.web.socket.config.annotation.WebSocketConfigurer;
import org.springframework.web.socket.config.annotation.WebSocketHandlerRegistry;

@Configuration
@EnableWebSocket
@EnableScheduling
public class WebSocketConfig implements WebSocketConfigurer {

    private final SeatDataWebSocket seatDataWebSocket;
    private final SeatStatsWebSocket seatStatsWebSocket;

    public WebSocketConfig(SeatDataWebSocket seatDataWebSocket, SeatStatsWebSocket seatStatsWebSocket) {
        this.seatDataWebSocket = seatDataWebSocket;
        this.seatStatsWebSocket = seatStatsWebSocket;
    }

    @Override
    public void registerWebSocketHandlers(WebSocketHandlerRegistry registry) {
        registry.addHandler(seatDataWebSocket, "/ws/seatdata/*").setAllowedOrigins("*");
        registry.addHandler(seatStatsWebSocket, "/ws/seatstats/*/*").setAllowedOrigins("*");
        
        // 🔥 Also explicitly map the exact paths just in case they have trailing slashes or varying depths
        registry.addHandler(seatDataWebSocket, "/ws/seatdata/all-latest").setAllowedOrigins("*");
        registry.addHandler(seatDataWebSocket, "/ws/seatdata/connectivity").setAllowedOrigins("*");
    }
}
