package com.scholarship.finder.repository;

import com.scholarship.finder.model.State;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

/**
 * Reads the `states` table.
 *
 * Screen 2 will call GET /api/states to fill the
 * "State or union territory" dropdown, so the student can never
 * type a misspelled state name.
 *
 * Method name decoded by Spring Data:
 *   findAllBy...  -> SELECT * FROM states
 *   OrderByNameAsc-> ORDER BY name ASC  (alphabetical)
 */
@Repository
public interface StateRepository extends JpaRepository<State, Integer> {

    List<State> findAllByOrderByNameAsc();
}
