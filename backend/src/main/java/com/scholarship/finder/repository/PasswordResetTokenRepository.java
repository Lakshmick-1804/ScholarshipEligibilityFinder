package com.scholarship.finder.repository;

import com.scholarship.finder.model.PasswordResetToken;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.time.LocalDateTime;
import java.util.Optional;

@Repository
public interface PasswordResetTokenRepository extends JpaRepository<PasswordResetToken, Long> {
    Optional<PasswordResetToken> findByTokenHash(String tokenHash);

    Optional<PasswordResetToken> findTopByUserIdOrderByCreatedAtDesc(Integer userId);

    void deleteByUserId(Integer userId);

    @Modifying
    @Query("delete from PasswordResetToken t where t.expiresAt < :cutoff")
    int deleteExpiredBefore(@Param("cutoff") LocalDateTime cutoff);

    @Modifying
    @Query("""
            update PasswordResetToken t
               set t.usedAt = :usedAt
             where t.userId = :userId
               and t.usedAt is null
            """)
    int markAllUsedForUser(@Param("userId") Integer userId,
                           @Param("usedAt") LocalDateTime usedAt);
}
