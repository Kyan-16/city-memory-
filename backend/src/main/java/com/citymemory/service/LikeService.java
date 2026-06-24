package com.citymemory.service;

import com.citymemory.dto.response.PageResponse;
import com.citymemory.entity.Memory;

public interface LikeService {
    
    void likeMemory(Long userId, Long memoryId);
    
    void unlikeMemory(Long userId, Long memoryId);
    
    boolean checkLiked(Long userId, Long memoryId);
    
    PageResponse<Memory> getUserLikes(Long userId, int page, int size);
    
    long countUserLikes(Long userId);
}
