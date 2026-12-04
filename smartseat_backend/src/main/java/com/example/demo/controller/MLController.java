package com.example.demo.controller;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;

import com.example.demo.service.MLService;

@RestController
@RequestMapping("/actuator")
public class MLController {

    @Autowired
    private MLService mlService;

    @GetMapping("/maintenance/{stroke}")
    public String maintenanceAlert(@PathVariable int stroke) {
        return mlService.getPrediction(stroke);
    }
}
