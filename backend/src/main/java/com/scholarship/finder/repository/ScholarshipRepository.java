package com.scholarship.finder.repository;

import com.scholarship.finder.model.Scholarship;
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
     * Find every scholarship that:
     *   - covers the selected education level, and
     *   - has status ACTIVE (UNDER_REVIEW / CLOSED rows are skipped)
     *
     * @Query lets us write JPQL (Java-flavoured SQL). We use it here
     * because the relationship goes through the `scholarship_levels`
     * link table, which is easier to express explicitly.
     *
     * "join s.levels l" walks: scholarship -> its levels -> filter by id
     * "distinct" stops the same scholarship appearing twice.
     */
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
