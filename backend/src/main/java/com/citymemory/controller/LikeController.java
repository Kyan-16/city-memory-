package com.citymemory.controller;

import com.citymemory.dto.response.ApiResponse;
import com.citymemory.security.JwtTokenProvider;
import com.citymemory.service.LikeService;
import jakarta.servlet.http.HttpServletRequest;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

@RestController
@RequestMapping("/api/likes")
@RequiredArgsConstructor
public class LikeController {

    private final LikeService likeService;
    private final JwtTokenProvider jwtTokenProvider;

    @PostMapping("/memory/{memoryId}")
    public ResponseEntity<ApiResponse<Void>> likeMemory(
            @PathVariable Long memoryId,
            HttpServletRequest request) {
        Long userId = getCurrentUserIdFromToken(request);
        if (userId == null) {
            return ResponseEntity.status(401).body(ApiResponse.error(401, "请先登录"));
        }
        likeService.likeMemory(userId, memoryId);
        return ResponseEntity.ok(ApiResponse.success("点赞成功", null));
    }

    @DeleteMapping("/memory/{memoryId}")
    public ResponseEntity<ApiResponse<Void>> unlikeMemory(
            @PathVariable Long memoryId,
            HttpServletRequest request) {
        Long userId = getCurrentUserIdFromToken(request);
        if (userId == null) {
            return ResponseEntity.status(401).body(ApiResponse.error(401, "请先登录"));
        }
        likeService.unlikeMemory(userId, memoryId);
        return ResponseEntity.ok(ApiResponse.success("取消点赞成功", null));
    }

    @GetMapping("/memory/{memoryId}/check")
    public ResponseEntity<ApiResponse<Map<String, Boolean>>> checkLiked(
            @PathVariable Long memoryId,
            HttpServletRequest request) {
        Long userId = getCurrentUserIdFromToken(request);
        boolean liked = false;
        if (userId != null) {
            liked = likeService.checkLiked(userId, memoryId);
        }
        return ResponseEntity.ok(ApiResponse.success(Map.of("liked", liked)));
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
