package com.citymemory.repository;

import com.citymemory.entity.Comment;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

@Repository
public interface CommentRepository extends JpaRepository<Comment, Long> {
    
    Page<Comment> findByMemoryIdAndParentIdIsNull(Long memoryId, Pageable pageable);
    
    Page<Comment> findByMemoryId(Long memoryId, Pageable pageable);
    
    Page<Comment> findByParentId(Long parentId, Pageable pageable);
    
    long countByMemoryId(Long memoryId);
    
    Page<Comment> findByUserIdOrderByCreatedAtDesc(Long userId, Pageable pageable);
    
    long countByUserId(Long userId);
}
