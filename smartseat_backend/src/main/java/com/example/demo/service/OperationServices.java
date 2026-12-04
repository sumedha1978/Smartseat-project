package com.example.demo.service;

import com.example.demo.dto.OperationDto;
import com.example.demo.repo.OperationsRepository;
import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.List;

@Service
public class OperationServices {

    private final OperationsRepository repo;

    public OperationServices(OperationsRepository repo) {
        this.repo = repo;
    }

    private int calculateStrokes(List<String> values) {
        int count = 0;
        String prev = null;

        for (String cur : values) {
            if (prev != null && !prev.equals(cur)) {
                count++;  // value changed → stroke event
            }
            prev = cur;
        }

        return count;
    }

    public List<OperationDto> calculateAllStrokes(Long userId) {

        List<OperationDto> list = new ArrayList<>();

        list.add(new OperationDto(userId, "suspensionCompressor1",
                calculateStrokes(repo.findSuspensionCompressor1Values(userId))));

        list.add(new OperationDto(userId, "suspensionValve1",
                calculateStrokes(repo.findSuspensionValve1Values(userId))));

        list.add(new OperationDto(userId, "suspensionCompressor1Adjustment",
                calculateStrokes(repo.findSuspensionCompressor1AdjustmentValues(userId))));

        list.add(new OperationDto(userId, "lumbarCompressor2",
                calculateStrokes(repo.findLumbarCompressor2Values(userId))));

        list.add(new OperationDto(userId, "lumbarValve2",
                calculateStrokes(repo.findLumbarValve2Values(userId))));

        list.add(new OperationDto(userId, "lumbarValve3",
                calculateStrokes(repo.findLumbarValve3Values(userId))));

        list.add(new OperationDto(userId, "heater1",
                calculateStrokes(repo.findHeater1Values(userId))));

        list.add(new OperationDto(userId, "heater2",
                calculateStrokes(repo.findHeater2Values(userId))));

        list.add(new OperationDto(userId, "fan",
                calculateStrokes(repo.findFanValues(userId))));

        return list;
    }
}
