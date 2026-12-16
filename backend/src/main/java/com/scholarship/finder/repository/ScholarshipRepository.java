package com.scholarship.finder.repository;

import com.scholarship.finder.model.Scholarship;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.List;

/**
 * Reads the `scholarships` table.
 */
@Repository
public interface ScholarshipRepository extends JpaRepository<Scholarship, Integer> {

    /**
     * Find every active scholarship covering the selected education level,
     * eagerly fetching eligibility rules in a single query to avoid N+1 queries.
     */
    @EntityGraph(attributePaths = "rules")
    @Query("""
            select distinct s
            from Scholarship s
            join s.levels l
            where l.id = :levelId
              and s.status = :status
            """)
    List<Scholarship> findByLevelAndStatus(@Param("levelId") Integer levelId,
                                           @Param("status") String status);
}
