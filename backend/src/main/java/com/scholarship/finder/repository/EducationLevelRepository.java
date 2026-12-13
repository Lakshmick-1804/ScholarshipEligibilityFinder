package com.scholarship.finder.repository;

import com.scholarship.finder.model.EducationLevel;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

/**
 * REPOSITORY = "the librarian".
 *
 * We do NOT write SQL here. Spring Data JPA reads the method NAME and
 * generates the query for us. This is the magic of Spring Data.
 *
 * JpaRepository<EducationLevel, Integer>
 *          ^ the entity class   ^ the type of its primary key (id)
 *
 * Because it extends JpaRepository, this interface already has:
 *   findAll()      -> SELECT * FROM education_levels
 *   findById(10)   -> SELECT * WHERE id = 10
 *   save(level)    -> INSERT or UPDATE
 *   deleteById(3)  -> DELETE
 *   count()        -> SELECT COUNT(*)
 */
@Repository
public interface EducationLevelRepository extends JpaRepository<EducationLevel, Integer> {

    /**
     * The method name is turned into SQL automatically:
     *
     *   findBy      -> SELECT ... FROM education_levels
     *   ActiveTrue  -> WHERE active = true
     *   OrderBy     -> ORDER BY
     *   SortOrderAsc->   sort_order ASC
     *
     * So this returns only ACTIVE levels, in the exact order the
     * cards should appear on Screen 1.
     */
    List<EducationLevel> findByActiveTrueOrderBySortOrderAsc();
}
