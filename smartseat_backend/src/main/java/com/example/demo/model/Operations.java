package com.example.demo.model;

import jakarta.persistence.*;
import java.time.Instant;

@Entity
public class Operations {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    private Long userId;

    private String componentName;   // seat/fan, seat/heater1 etc
    private int oldValue;
    private int newValue;

    private Instant timestamp;

    public Long getId() { return id; }
    public Long getUserId() { return userId; }
    public void setUserId(Long userId) { this.userId = userId; }

    public String getComponentName() { return componentName; }
    public void setComponentName(String componentName) { this.componentName = componentName; }

    public int getOldValue() { return oldValue; }
    public void setOldValue(int oldValue) { this.oldValue = oldValue; }

    public int getNewValue() { return newValue; }
    public void setNewValue(int newValue) { this.newValue = newValue; }

    public Instant getTimestamp() { return timestamp; }
    public void setTimestamp(Instant timestamp) { this.timestamp = timestamp; }
}
