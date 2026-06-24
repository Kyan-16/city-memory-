package com.citymemory.controller;

import com.citymemory.dto.request.CreateMemoryRequest;
import com.citymemory.dto.request.UpdateMemoryRequest;
import com.citymemory.dto.response.ApiResponse;
import com.citymemory.dto.response.MemoryResponse;
import com.citymemory.dto.response.PageResponse;
import com.citymemory.security.JwtTokenProvider;
import com.citymemory.service.MemoryService;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/memories")
@RequiredArgsConstructor
public class MemoryController {

    private final MemoryService memoryService;
    private final JwtTokenProvider jwtTokenProvider;

    @GetMapping
    public ResponseEntity<ApiResponse<PageResponse<MemoryResponse>>> getMemories(
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "10") int size,
            HttpServletRequest request) {
        Long currentUserId = getCurrentUserIdFromToken(request);
        PageResponse<MemoryResponse> response = memoryService.getMemories(currentUserId, page, size);
        return ResponseEntity.ok(ApiResponse.success(response));
    }

    @GetMapping("/{id}")
    public ResponseEntity<ApiResponse<MemoryResponse>> getMemoryById(
            @PathVariable Long id,
            HttpServletRequest request) {
        Long currentUserId = getCurrentUserIdFromToken(request);
        MemoryResponse response = memoryService.getMemoryById(id, currentUserId);
        return ResponseEntity.ok(ApiResponse.success(response));
    }

    @PostMapping
    public ResponseEntity<ApiResponse<MemoryResponse>> createMemory(
            @Valid @RequestBody CreateMemoryRequest request,
            HttpServletRequest httpRequest) {
        Long userId = getCurrentUserIdFromToken(httpRequest);
        if (userId == null) {
            return ResponseEntity.status(401).body(ApiResponse.error(401, "请先登录"));
        }
        MemoryResponse response = memoryService.createMemory(userId, request);
        return ResponseEntity.ok(ApiResponse.success(response));
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<ApiResponse<Void>> deleteMemory(
            @PathVariable Long id,
            HttpServletRequest request) {
        Long userId = getCurrentUserIdFromToken(request);
        if (userId == null) {
            return ResponseEntity.status(401).body(ApiResponse.error(401, "请先登录"));
        }
        memoryService.deleteMemory(id, userId);
        return ResponseEntity.ok(ApiResponse.success("删除成功", null));
    }

    @GetMapping("/year/{year}")
    public ResponseEntity<ApiResponse<PageResponse<MemoryResponse>>> getMemoriesByYear(
            @PathVariable Integer year,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "10") int size,
            HttpServletRequest request) {
        Long currentUserId = getCurrentUserIdFromToken(request);
        PageResponse<MemoryResponse> response = memoryService.getMemoriesByYear(currentUserId, year, page, size);
        return ResponseEntity.ok(ApiResponse.success(response));
    }

    @GetMapping("/user/{userId}")
    public ResponseEntity<ApiResponse<PageResponse<MemoryResponse>>> getMemoriesByUserId(
            @PathVariable Long userId,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "10") int size,
            HttpServletRequest request) {
        Long currentUserId = getCurrentUserIdFromToken(request);
        PageResponse<MemoryResponse> response = memoryService.getMemoriesByUserId(userId, page, size);
        return ResponseEntity.ok(ApiResponse.success(response));
    }

    @PutMapping("/{id}")
    public ResponseEntity<ApiResponse<MemoryResponse>> updateMemory(
            @PathVariable Long id,
            @Valid @RequestBody UpdateMemoryRequest request,
            HttpServletRequest httpRequest) {
        Long userId = getCurrentUserIdFromToken(httpRequest);
        if (userId == null) {
            return ResponseEntity.status(401).body(ApiResponse.error(401, "请先登录"));
        }
        MemoryResponse response = memoryService.updateMemory(id, userId, request);
        return ResponseEntity.ok(ApiResponse.success("更新成功", response));
    }

    @GetMapping("/nearby")
    public ResponseEntity<ApiResponse<List<MemoryResponse>>> getNearbyMemories(
            @RequestParam Double lat,
            @RequestParam Double lng,
            @RequestParam(defaultValue = "5000") Double radius,
            HttpServletRequest request) {
        Long currentUserId = getCurrentUserIdFromToken(request);
        List<MemoryResponse> response = memoryService.getNearbyMemories(lat, lng, radius, currentUserId);
        return ResponseEntity.ok(ApiResponse.success(response));
    }

    /**
     * 获取视野范围内的记忆列表
     * 优化：只加载当前视野内的记忆点，减少坐标转换 API 调用
     * 
     * @param minLat 最小纬度（西南角）
     * @param minLng 最小经度（西南角）
     * @param maxLat 最大纬度（东北角）
     * @param maxLng 最大经度（东北角）
     */
    @GetMapping("/bounds")
    public ResponseEntity<ApiResponse<List<MemoryResponse>>> getMemoriesInBounds(
            @RequestParam Double minLat,
            @RequestParam Double minLng,
            @RequestParam Double maxLat,
            @RequestParam Double maxLng,
            HttpServletRequest request) {
        Long currentUserId = getCurrentUserIdFromToken(request);
        List<MemoryResponse> response = memoryService.getMemoriesInBounds(
                minLat, minLng, maxLat, maxLng, currentUserId);
        return ResponseEntity.ok(ApiResponse.success(response));
    }

    private Long getCurrentUserIdFromToken(HttpServletRequest request) {
        String bearerToken = request.getHeader("Authorization");
        if (bearerToken != null && bearerToken.startsWith("Bearer ")) {
            String token = bearerToken.substring(7);
            if (jwtTokenProvider.validateToken(token)) {
                return jwtTokenProvider.getUserIdFromToken(token);
            }
        }
        return null;
    }
}
