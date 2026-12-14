package com.scholarship.finder.controller;

import com.scholarship.finder.model.EducationLevel;
import com.scholarship.finder.model.State;
import com.scholarship.finder.repository.EducationLevelRepository;
import com.scholarship.finder.repository.StateRepository;
import org.springframework.cache.annotation.Cacheable;
import org.springframework.web.bind.annotation.CrossOrigin;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

/**
 * CONTROLLER = "the receptionist at the door".
 *
 * It receives HTTP requests from the browser, asks a repository for
 * data, and sends the answer back as JSON.
 *
 * @RestController        -> every method returns JSON (not an HTML page)
 * @RequestMapping("/api")-> every URL here starts with /api
 * @CrossOrigin           -> lets our frontend call this API during
 *                           development. (Frontend runs on a different
 *                           origin, and browsers block that by default.)
 */
@RestController
@RequestMapping("/api")
@CrossOrigin(origins = "*")
public class LevelController {

    private final EducationLevelRepository educationLevelRepository;
    private final StateRepository stateRepository;

    /**
     * CONSTRUCTOR INJECTION
     * Spring sees this constructor and automatically passes in the two
     * repository objects. We never write "new EducationLevelRepository()"
     * - Spring manages those objects for us. This is called
     * "dependency injection" and it is the heart of Spring.
     */
    public LevelController(EducationLevelRepository educationLevelRepository,
                           StateRepository stateRepository) {
        this.educationLevelRepository = educationLevelRepository;
        this.stateRepository = stateRepository;
    }

    /**
     * GET http://localhost:8080/api/education-levels
     *
     * Returns the 16 cards for Screen 1, ordered by sort_order.
     * Example response:
     *   [ { "id": 1, "code": "CLASS_1", "displayName": "Class 1",
     *       "category": "SCHOOL", "sortOrder": 1, "active": true }, ... ]
     */
    @Cacheable("educationLevels")
    @GetMapping("/education-levels")
    public List<EducationLevel> getEducationLevels() {
        return educationLevelRepository.findByActiveTrueOrderBySortOrderAsc();
    }

    /**
     * GET http://localhost:8080/api/states
     *
     * Returns all 37 rows (28 states + 8 UTs + All India) for the
     * dropdown on Screen 2.
     */
    @Cacheable("states")
    @GetMapping("/states")
    public List<State> getStates() {
        return stateRepository.findAllByOrderByNameAsc();
    }
}
