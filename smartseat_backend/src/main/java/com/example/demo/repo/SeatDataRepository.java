package com.example.demo.repo;




import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

import com.example.demo.model.SeatData;

import java.time.Instant;
import java.time.ZonedDateTime;
import java.util.List;
import java.util.Optional;

public interface SeatDataRepository extends JpaRepository<SeatData, Long> {
	Optional<SeatData>
	findTopByUserIdOrderByTimestampDesc(Long userId);

    List<SeatData> findByUserIdOrderByTimestampAsc(Long userId);
    List<SeatData> findByUserId(Long userId);
//     Fetch the latest telemetry row for a given userId
    SeatData findTop1ByUserIdOrderByTimestampDesc(Long userId);
    @Query("""
    	    SELECT sd FROM SeatData sd
    	    WHERE sd.timestamp IN (
    	        SELECT MAX(s2.timestamp)
    	        FROM SeatData s2
    	        GROUP BY s2.userId
    	    )
    	    ORDER BY sd.userId
    	""")
    	List<SeatData> findAllLatestByUser();
    List<SeatData> findByTimestampBetweenOrderByTimestamp(
            ZonedDateTime start,
            ZonedDateTime end);
    List<SeatData> findByTimestampBetweenOrderByTimestamp(
            Instant start,
            Instant end);
    @Query("""
    		SELECT s FROM SeatData s
    		WHERE s.timestamp = (
    		    SELECT MAX(sd.timestamp)
    		    FROM SeatData sd
    		    WHERE sd.userId = s.userId
    		)
    		""")
    		List<SeatData> findLatestSeatDataForAllUsers();
    boolean existsByHw1Status(String hw1Status);
    boolean existsByHw2Status(String hw2Status);
    SeatData findTop1ByOrderByTimestampDesc();
    SeatData findTop1ByOrderByTimestampAsc();
    List<SeatData> findByUserIdAndTimestampBetweenOrderByTimestamp(
    	    Long userId, Instant start, Instant end
    	);
    
}
