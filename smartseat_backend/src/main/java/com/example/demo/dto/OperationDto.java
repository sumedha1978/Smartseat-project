package com.example.demo.dto;

public class OperationDto {
    private Long userId;
    private String component;
    private int strokes;

    public OperationDto(Long userId, String component, int strokes) {
        this.userId = userId;
        this.component = component;
        this.strokes = strokes;
    }

    public Long getUserId() { return userId; }
    public String getComponent() { return component; }
    public int getStrokes() { return strokes; }
}
