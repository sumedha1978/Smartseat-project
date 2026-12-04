package com.example.demo.repo;

import com.example.demo.model.SeatPersonalization;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface SeatPersonalizationRepository extends JpaRepository<SeatPersonalization, Long> {
	Optional<SeatPersonalization>
	findTopByUserIdOrderByTimestampDesc(Long userId);

	// Latest personalization by insertion order (id auto-increment). More
	// robust than timestamp ordering because it does not depend on a
	// timestamp being set on every record.
	Optional<SeatPersonalization>
	findTopByUserIdOrderByIdDesc(Long userId);


    // 🔥 Get latest record for each userId
    @Query("""
        SELECT s FROM SeatPersonalization s
        WHERE s.id IN (
            SELECT MAX(sp.id)
            FROM SeatPersonalization sp
            GROUP BY sp.userId
        )
    """)
    List<SeatPersonalization> findAllLatestByUser();
    void deleteByUserId(Long userId);
}
