package com.citymemory.controller.admin;

import com.citymemory.dto.response.ApiResponse;
import com.citymemory.dto.response.MemoryResponse;
import com.citymemory.dto.response.PageResponse;
import com.citymemory.dto.response.UserResponse;
import com.citymemory.entity.Memory;
import com.citymemory.entity.User;
import com.citymemory.repository.MemoryRepository;
import com.citymemory.util.CoordinateConverter;
import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.math.BigDecimal;
import java.time.format.DateTimeFormatter;
import java.util.Collections;
import java.util.List;
import java.util.stream.Collectors;

/**
 * 管理后台记忆控制器
 */
@RestController
@RequestMapping("/api/admin/memories")
@RequiredArgsConstructor
@PreAuthorize("hasRole('ADMIN')")
public class AdminMemoryController {

    private final MemoryRepository memoryRepository;
    private final ObjectMapper objectMapper;
    private final CoordinateConverter coordinateConverter;

    /**
     * 获取记忆列表（分页，支持按审核状态筛选）
     */
    @GetMapping
    public ResponseEntity<ApiResponse<PageResponse<MemoryResponse>>> getMemories(
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "10") int size,
            @RequestParam(required = false) String status) {
        try {
            Pageable pageable = PageRequest.of(page, size, Sort.by(Sort.Direction.DESC, "createdAt"));
            Page<Memory> memoryPage;
            
            if (status != null && !status.isEmpty()) {
                memoryPage = memoryRepository.findByAuditStatus(status, pageable);
            } else {
                memoryPage = memoryRepository.findAll(pageable);
            }
            
            List<MemoryResponse> memoryList = memoryPage.getContent().stream()
                    .map(this::convertToResponse)
                    .collect(Collectors.toList());
            
            PageResponse<MemoryResponse> response = PageResponse.<MemoryResponse>builder()
                    .content(memoryList)
                    .totalElements(memoryPage.getTotalElements())
                    .totalPages(memoryPage.getTotalPages())
                    .size(memoryPage.getSize())
                    .pageNumber(memoryPage.getNumber())
                    .first(memoryPage.isFirst())
                    .last(memoryPage.isLast())
                    .build();
            
            return ResponseEntity.ok(ApiResponse.success("获取成功", response));
        } catch (Exception e) {
            return ResponseEntity.ok(ApiResponse.error(500, "获取记忆列表失败: " + e.getMessage()));
        }
    }

    /**
     * 审核记忆
     */
    @PutMapping("/{id}/audit")
    public ResponseEntity<ApiResponse<Void>> auditMemory(
            @PathVariable Long id,
            @RequestParam String status) {
        try {
            Memory memory = memoryRepository.findById(id)
                    .orElseThrow(() -> new RuntimeException("记忆不存在"));
            
            memory.setAuditStatus(status);
            memoryRepository.save(memory);
            
            String message = "APPROVED".equals(status) ? "审核通过" : "已驳回";
            return ResponseEntity.ok(ApiResponse.success(message, null));
        } catch (Exception e) {
            return ResponseEntity.ok(ApiResponse.error(500, "审核失败: " + e.getMessage()));
        }
    }

    /**
     * 删除记忆
     */
    @DeleteMapping("/{id}")
    public ResponseEntity<ApiResponse<Void>> deleteMemory(@PathVariable Long id) {
        try {
            if (!memoryRepository.existsById(id)) {
                return ResponseEntity.ok(ApiResponse.error(404, "记忆不存在"));
            }
            memoryRepository.deleteById(id);
            return ResponseEntity.ok(ApiResponse.success("删除成功", null));
        } catch (Exception e) {
            return ResponseEntity.ok(ApiResponse.error(500, "删除失败: " + e.getMessage()));
        }
    }

    private MemoryResponse convertToResponse(Memory memory) {
        DateTimeFormatter formatter = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");
        
        // 将 WGS-84 坐标转换为 BD-09 返回给前端
        Double bd09Lat = null;
        Double bd09Lng = null;
        if (memory.getLatitude() != null && memory.getLongitude() != null) {
            double[] bd09Coords = coordinateConverter.wgs84ToBd09(
                    memory.getLongitude().doubleValue(), memory.getLatitude().doubleValue());
            if (bd09Coords != null) {
                bd09Lng = bd09Coords[0];
                bd09Lat = bd09Coords[1];
            }
        }
        
        // 解析图片列表
        List<String> images = Collections.emptyList();
        if (memory.getImages() != null && !memory.getImages().isEmpty()) {
            try {
                images = objectMapper.readValue(memory.getImages(), new TypeReference<List<String>>() {});
            } catch (JsonProcessingException e) {
                images = Collections.emptyList();
            }
        }
        
        // 构建用户响应
        UserResponse userResponse = null;
        if (memory.getUser() != null) {
            User user = memory.getUser();
            userResponse = UserResponse.builder()
                    .id(user.getId())
                    .username(user.getUsername())
                    .avatarUrl(user.getAvatarUrl())
                    .build();
        }
        
        return MemoryResponse.builder()
                .id(memory.getId())
                .user(userResponse)
                .title(memory.getTitle())
                .content(memory.getContent())
                .summary(memory.getSummary())
                .locationName(memory.getLocationName())
                .latitude(bd09Lat)
                .longitude(bd09Lng)
                .images(images)
                .videoUrl(memory.getVideoUrl())
                .yearTag(memory.getYearTag())
                .isPublic(memory.getIsPublic())
                .auditStatus(memory.getAuditStatus())
                .viewCount(memory.getViewCount())
                .likeCount(memory.getLikeCount())
                .commentCount(memory.getCommentCount())
                .createdAt(memory.getCreatedAt() != null ? memory.getCreatedAt().format(formatter) : null)
                .build();
    }
}
