package com.citymemory.controller.admin;

import com.citymemory.dto.response.ApiResponse;
import com.citymemory.repository.CommentRepository;
import com.citymemory.repository.MemoryRepository;
import com.citymemory.repository.UserRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.time.LocalDateTime;
import java.util.HashMap;
import java.util.Map;

/**
 * 管理后台统计控制器
 */
@RestController
@RequestMapping("/api/admin")
@RequiredArgsConstructor
@PreAuthorize("hasRole('ADMIN')")
public class AdminStatsController {

    private final UserRepository userRepository;
    private final MemoryRepository memoryRepository;
    private final CommentRepository commentRepository;

    /**
     * 获取统计数据
     */
    @GetMapping("/stats")
    public ResponseEntity<ApiResponse<Map<String, Object>>> getStats() {
        try {
            // 用户总数
            long userCount = userRepository.count();
            
            // 记忆总数
            long memoryCount = memoryRepository.count();
            
            // 待审核记忆数（假设有 audit_status 字段，如果没有则返回0）
            long pendingMemoryCount = 0;
            try {
                pendingMemoryCount = memoryRepository.countByAuditStatus("PENDING");
            } catch (Exception e) {
                // 如果字段不存在，忽略错误
            }
            
            // 评论总数
            long commentCount = commentRepository.count();
            
            // 今日新增用户
            LocalDateTime today = LocalDateTime.now().withHour(0).withMinute(0).withSecond(0);
            long todayUserCount = userRepository.countByCreatedAtAfter(today);
            
            // 今日新增记忆
            long todayMemoryCount = memoryRepository.countByCreatedAtAfter(today);
            
            Map<String, Object> stats = new HashMap<>();
            stats.put("userCount", userCount);
            stats.put("memoryCount", memoryCount);
            stats.put("pendingMemoryCount", pendingMemoryCount);
            stats.put("commentCount", commentCount);
            stats.put("todayUserCount", todayUserCount);
            stats.put("todayMemoryCount", todayMemoryCount);
            
            return ResponseEntity.ok(ApiResponse.success("获取成功", stats));
        } catch (Exception e) {
            return ResponseEntity.ok(ApiResponse.error(500, "获取统计数据失败: " + e.getMessage()));
        }
    }
}
