package com.citymemory.service;

import com.citymemory.dto.request.CreateMemoryRequest;
import com.citymemory.dto.request.UpdateMemoryRequest;
import com.citymemory.dto.response.MemoryResponse;
import com.citymemory.dto.response.PageResponse;

import java.util.List;

public interface MemoryService {
    
    PageResponse<MemoryResponse> getMemories(Long currentUserId, int page, int size);
    
    MemoryResponse getMemoryById(Long memoryId, Long currentUserId);
    
    MemoryResponse createMemory(Long userId, CreateMemoryRequest request);
    
    MemoryResponse updateMemory(Long memoryId, Long userId, UpdateMemoryRequest request);
    
    void deleteMemory(Long memoryId, Long userId);
    
    PageResponse<MemoryResponse> getMemoriesByYear(Long userId, Integer yearTag, int page, int size);
    
    PageResponse<MemoryResponse> getMemoriesByUserId(Long userId, int page, int size);
    
    List<MemoryResponse> getNearbyMemories(Double latitude, Double longitude, Double radius, Long currentUserId);
    
    /**
     * 获取视野范围内的记忆列表
     * 优化：只加载当前视野内的记忆点，减少坐标转换 API 调用
     * 
     * @param minLat 最小纬度（西南角）
     * @param minLng 最小经度（西南角）
     * @param maxLat 最大纬度（东北角）
     * @param maxLng 最大经度（东北角）
     * @param currentUserId 当前用户ID
     * @return 视野范围内的记忆列表
     */
    List<MemoryResponse> getMemoriesInBounds(
            Double minLat, Double minLng, Double maxLat, Double maxLng, Long currentUserId);
}
