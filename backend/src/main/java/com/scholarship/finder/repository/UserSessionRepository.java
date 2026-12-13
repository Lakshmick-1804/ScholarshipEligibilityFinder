package com.scholarship.finder.repository;

import com.scholarship.finder.model.UserSession;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

@Repository
public interface UserSessionRepository extends JpaRepository<UserSession, Long> {
    Optional<UserSession> findByTokenHash(String tokenHash);

    List<UserSession> findByUserIdAndRevokedAtIsNullOrderByCreatedAtDesc(Integer userId);

    long countByUserIdAndRevokedAtIsNull(Integer userId);

    void deleteByExpiresAtBefore(LocalDateTime cutoff);

    @Modifying
    @Query("""
            update UserSession s
               set s.revokedAt = :now
             where s.userId = :userId
               and s.revokedAt is null
            """)
    int revokeAllForUser(@Param("userId") Integer userId, @Param("now") LocalDateTime now);

    @Modifying
    @Query("""
            update UserSession s
               set s.revokedAt = :now
             where s.userId = :userId
               and s.revokedAt is null
               and s.tokenHash <> :keepTokenHash
            """)
    int revokeAllExcept(@Param("userId") Integer userId,
                        @Param("keepTokenHash") String keepTokenHash,
                        @Param("now") LocalDateTime now);
}
