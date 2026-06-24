package com.citymemory.controller;

import com.citymemory.dto.request.CreateCommentRequest;
import com.citymemory.dto.response.ApiResponse;
import com.citymemory.dto.response.CommentResponse;
import com.citymemory.dto.response.PageResponse;
import com.citymemory.security.JwtTokenProvider;
import com.citymemory.service.CommentService;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/comments")
@RequiredArgsConstructor
public class CommentController {

    private final CommentService commentService;
    private final JwtTokenProvider jwtTokenProvider;

    @PostMapping("/memory/{memoryId}")
    public ResponseEntity<ApiResponse<CommentResponse>> createComment(
            @PathVariable Long memoryId,
            @Valid @RequestBody CreateCommentRequest request,
            HttpServletRequest httpRequest) {
        Long userId = getCurrentUserIdFromToken(httpRequest);
        if (userId == null) {
            return ResponseEntity.status(401).body(ApiResponse.error(401, "请先登录"));
        }
        CommentResponse response = commentService.createComment(userId, memoryId, request);
        return ResponseEntity.ok(ApiResponse.success(response));
    }

    @GetMapping("/memory/{memoryId}")
    public ResponseEntity<ApiResponse<PageResponse<CommentResponse>>> getComments(
            @PathVariable Long memoryId,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "10") int size) {
        PageResponse<CommentResponse> response = commentService.getComments(memoryId, page, size);
        return ResponseEntity.ok(ApiResponse.success(response));
    }

    @GetMapping("/{commentId}/replies")
    public ResponseEntity<ApiResponse<PageResponse<CommentResponse>>> getReplies(
            @PathVariable Long commentId,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "10") int size) {
        PageResponse<CommentResponse> response = commentService.getReplies(commentId, page, size);
        return ResponseEntity.ok(ApiResponse.success(response));
    }

    @DeleteMapping("/{commentId}")
    public ResponseEntity<ApiResponse<Void>> deleteComment(
            @PathVariable Long commentId,
            HttpServletRequest request) {
        Long userId = getCurrentUserIdFromToken(request);
        if (userId == null) {
            return ResponseEntity.status(401).body(ApiResponse.error(401, "请先登录"));
        }
        commentService.deleteComment(commentId, userId);
        return ResponseEntity.ok(ApiResponse.success("删除成功", null));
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
