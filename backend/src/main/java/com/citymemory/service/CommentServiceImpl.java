package com.citymemory.service;

import com.citymemory.dto.request.CreateCommentRequest;
import com.citymemory.dto.response.CommentResponse;
import com.citymemory.dto.response.PageResponse;
import com.citymemory.dto.response.UserResponse;
import com.citymemory.entity.Comment;
import com.citymemory.entity.Memory;
import com.citymemory.entity.User;
import com.citymemory.exception.BusinessException;
import com.citymemory.repository.CommentRepository;
import com.citymemory.repository.MemoryRepository;
import com.citymemory.repository.UserRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Sort;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
@RequiredArgsConstructor
public class CommentServiceImpl implements CommentService {

    private final CommentRepository commentRepository;
    private final MemoryRepository memoryRepository;
    private final UserRepository userRepository;

    @Override
    @Transactional
    public CommentResponse createComment(Long userId, Long memoryId, CreateCommentRequest request) {
        User user = userRepository.findById(userId)
                .orElseThrow(() -> new BusinessException("用户不存在", HttpStatus.NOT_FOUND));
        
        Memory memory = memoryRepository.findById(memoryId)
                .orElseThrow(() -> new BusinessException("记忆不存在", HttpStatus.NOT_FOUND));

        Comment.CommentBuilder commentBuilder = Comment.builder()
                .user(user)
                .memory(memory)
                .content(request.getContent());

        // 支持回复功能：如果提供了 parentId，则设置为父评论
        if (request.getParentId() != null) {
            Comment parent = commentRepository.findById(request.getParentId())
                    .orElseThrow(() -> new BusinessException("父评论不存在", HttpStatus.NOT_FOUND));
            // 确保父评论属于同一个记忆
            if (!parent.getMemory().getId().equals(memoryId)) {
                throw new BusinessException("父评论不属于该记忆", HttpStatus.BAD_REQUEST);
            }
            commentBuilder.parent(parent);
        }

        Comment comment = commentBuilder.build();
        comment = commentRepository.save(comment);
        
        // 同步更新 Memory 表的 comment_count 字段
        memoryRepository.incrementCommentCount(memoryId);

        return toCommentResponse(comment);
    }

    @Override
    public PageResponse<CommentResponse> getComments(Long memoryId, int page, int size) {
        // 查询该记忆的所有评论（包括顶级评论和回复）
        Page<Comment> commentPage = commentRepository.findByMemoryId(
                memoryId, PageRequest.of(page, size, Sort.by(Sort.Direction.DESC, "createdAt")));

        List<CommentResponse> content = commentPage.getContent().stream()
                .map(this::toCommentResponse)
                .toList();

        return PageResponse.<CommentResponse>builder()
                .content(content)
                .page(commentPage.getNumber())
                .size(commentPage.getSize())
                .totalElements(commentPage.getTotalElements())
                .totalPages(commentPage.getTotalPages())
                .first(commentPage.isFirst())
                .last(commentPage.isLast())
                .build();
    }

    @Override
    public PageResponse<CommentResponse> getReplies(Long commentId, int page, int size) {
        // 验证父评论是否存在
        if (!commentRepository.existsById(commentId)) {
            throw new BusinessException("评论不存在", HttpStatus.NOT_FOUND);
        }
        
        // 查询该评论的所有回复
        Page<Comment> replyPage = commentRepository.findByParentId(
                commentId, PageRequest.of(page, size, Sort.by(Sort.Direction.ASC, "createdAt")));

        List<CommentResponse> content = replyPage.getContent().stream()
                .map(this::toCommentResponse)
                .toList();

        return PageResponse.<CommentResponse>builder()
                .content(content)
                .page(replyPage.getNumber())
                .size(replyPage.getSize())
                .totalElements(replyPage.getTotalElements())
                .totalPages(replyPage.getTotalPages())
                .first(replyPage.isFirst())
                .last(replyPage.isLast())
                .build();
    }

    @Override
    @Transactional
    public void deleteComment(Long commentId, Long userId) {
        Comment comment = commentRepository.findById(commentId)
                .orElseThrow(() -> new BusinessException("评论不存在", HttpStatus.NOT_FOUND));

        if (!comment.getUser().getId().equals(userId)) {
            throw new BusinessException("无权删除此评论", HttpStatus.FORBIDDEN);
        }

        // 同步更新 Memory 表的 comment_count 字段
        memoryRepository.decrementCommentCount(comment.getMemory().getId());
        commentRepository.delete(comment);
    }

    @Override
    public PageResponse<CommentResponse> getUserComments(Long userId, int page, int size) {
        Page<Comment> commentPage = commentRepository.findByUserIdOrderByCreatedAtDesc(
                userId, PageRequest.of(page, size));

        List<CommentResponse> content = commentPage.getContent().stream()
                .map(this::toCommentResponse)
                .toList();

        return PageResponse.<CommentResponse>builder()
                .content(content)
                .page(commentPage.getNumber())
                .size(commentPage.getSize())
                .totalElements(commentPage.getTotalElements())
                .totalPages(commentPage.getTotalPages())
                .first(commentPage.isFirst())
                .last(commentPage.isLast())
                .build();
    }

    @Override
    public long countUserComments(Long userId) {
        return commentRepository.countByUserId(userId);
    }

    private CommentResponse toCommentResponse(Comment comment) {
        User user = comment.getUser();
        UserResponse userResponse = null;
        if (user != null) {
            userResponse = UserResponse.builder()
                    .id(user.getId())
                    .username(user.getUsername())
                    .avatarUrl(user.getAvatarUrl())
                    .build();
        }

        Long parentId = comment.getParent() != null ? comment.getParent().getId() : null;
        
        // 获取记忆标题
        String memoryTitle = comment.getMemory() != null ? comment.getMemory().getTitle() : null;

        return CommentResponse.builder()
                .id(comment.getId())
                .user(userResponse)
                .memoryId(comment.getMemory().getId())
                .memoryTitle(memoryTitle)
                .parentId(parentId)
                .content(comment.getContent())
                .createdAt(comment.getCreatedAt())
                .build();
    }
}
