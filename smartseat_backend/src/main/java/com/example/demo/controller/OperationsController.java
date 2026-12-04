package com.example.demo.controller;

import com.example.demo.dto.OperationDto;
import com.example.demo.service.OperationServices;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/strokes")
@CrossOrigin
public class OperationsController {

    private final OperationServices service;

    public OperationsController(OperationServices service) {
        this.service = service;
    }

    @GetMapping("/{userId}")
    public List<OperationDto> getStrokesByUser(@PathVariable Long userId) {
        return service.calculateAllStrokes(userId);
    }
}
