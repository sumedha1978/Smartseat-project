package com.example.demo.service;

import com.example.demo.dto.SeatDto;
import com.example.demo.model.Seat;
import com.example.demo.repo.SeatRepository;
import org.springframework.stereotype.Service;

import java.util.List;
import java.util.stream.Collectors;

@Service
public class SeatService {

    private final SeatRepository seatRepository;

    public SeatService(SeatRepository seatRepository) {
        this.seatRepository = seatRepository;
    }

    // ➕ Add new seat
    public SeatDto addSeat(SeatDto seatDto) {
        Seat seat = new Seat();
        seat.setUserId(seatDto.getUserId());
        seat.setSeatvariant(seatDto.getSeatvariant()); // ✅ FIXED
        
        seat = seatRepository.save(seat);

        return new SeatDto(
            seat.getId(),
            seat.getUserId(),
            seat.getSeatvariant()
        );
    }

    // 📋 Get all seats
    public List<SeatDto> getAllSeats() {
        return seatRepository.findAll().stream()
                .map(seat -> new SeatDto(seat.getId(), seat.getUserId(), seat.getSeatvariant()))
                .collect(Collectors.toList());
    }

    // ❌ Delete seat
    public void deleteSeat(Long id) {
        seatRepository.deleteById(id);
    }
}
