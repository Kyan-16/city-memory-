package com.citymemory.controller.admin;

import com.citymemory.dto.response.ApiResponse;
import com.citymemory.dto.response.CommentResponse;
import com.citymemory.dto.response.PageResponse;
import com.citymemory.dto.response.UserResponse;
import com.citymemory.entity.Comment;
import com.citymemory.entity.Memory;
import com.citymemory.entity.User;
import com.citymemory.repository.CommentRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.time.format.DateTimeFormatter;
import java.util.List;
import java.util.stream.Collectors;

/**
 * 管理后台评论控制器
 */
@RestController
@RequestMapping("/api/admin/comments")
@RequiredArgsConstructor
@PreAuthorize("hasRole('ADMIN')")
public class AdminCommentController {

    private final CommentRepository commentRepository;

    /**
     * 获取评论列表（分页）
     */
    @GetMapping
    public ResponseEntity<ApiResponse<PageResponse<CommentResponse>>> getComments(
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "10") int size,
            @RequestParam(required = false) String content) {
        try {
            Pageable pageable = PageRequest.of(page, size, Sort.by(Sort.Direction.DESC, "createdAt"));
            Page<Comment> commentPage;
            
            if (content != null && !content.isEmpty()) {
                commentPage = commentRepository.findByContentContaining(content, pageable);
            } else {
                commentPage = commentRepository.findAll(pageable);
            }
            
            List<CommentResponse> commentList = commentPage.getContent().stream()
                    .map(this::convertToResponse)
                    .collect(Collectors.toList());
            
            PageResponse<CommentResponse> response = PageResponse.<CommentResponse>builder()
                    .content(commentList)
                    .totalElements(commentPage.getTotalElements())
                    .totalPages(commentPage.getTotalPages())
                    .size(commentPage.getSize())
                    .pageNumber(commentPage.getNumber())
                    .first(commentPage.isFirst())
                    .last(commentPage.isLast())
                    .build();
            
            return ResponseEntity.ok(ApiResponse.success("获取成功", response));
        } catch (Exception e) {
            return ResponseEntity.ok(ApiResponse.error(500, "获取评论列表失败: " + e.getMessage()));
        }
    }

    /**
     * 删除评论
     */
    @DeleteMapping("/{id}")
    public ResponseEntity<ApiResponse<Void>> deleteComment(@PathVariable Long id) {
        try {
            if (!commentRepository.existsById(id)) {
                return ResponseEntity.ok(ApiResponse.error(404, "评论不存在"));
            }
            commentRepository.deleteById(id);
            return ResponseEntity.ok(ApiResponse.success("删除成功", null));
        } catch (Exception e) {
            return ResponseEntity.ok(ApiResponse.error(500, "删除失败: " + e.getMessage()));
        }
    }

    private CommentResponse convertToResponse(Comment comment) {
        DateTimeFormatter formatter = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");
        
        // 构建用户响应
        UserResponse userResponse = null;
        if (comment.getUser() != null) {
            User user = comment.getUser();
            userResponse = UserResponse.builder()
                    .id(user.getId())
                    .username(user.getUsername())
                    .avatarUrl(user.getAvatarUrl())
                    .build();
        }
        
        // 获取记忆标题
        String memoryTitle = null;
        Long memoryId = null;
        if (comment.getMemory() != null) {
            Memory memory = comment.getMemory();
            memoryId = memory.getId();
            memoryTitle = memory.getTitle();
        }
        
        return CommentResponse.builder()
                .id(comment.getId())
                .content(comment.getContent())
                .user(userResponse)
                .memoryId(memoryId)
                .memoryTitle(memoryTitle)
                .createdAt(comment.getCreatedAt() != null ? comment.getCreatedAt().format(formatter) : null)
                .build();
    }
}
