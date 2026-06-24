package com.citymemory.repository;

import com.citymemory.entity.Like;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.Optional;

@Repository
public interface LikeRepository extends JpaRepository<Like, Long> {
    
    Optional<Like> findByUserIdAndMemoryId(Long userId, Long memoryId);
    
    boolean existsByUserIdAndMemoryId(Long userId, Long memoryId);
    
    void deleteByUserIdAndMemoryId(Long userId, Long memoryId);
    
    long countByMemoryId(Long memoryId);
    
    Page<Like> findByUserIdOrderByCreatedAtDesc(Long userId, Pageable pageable);
    
    long countByUserId(Long userId);
}
