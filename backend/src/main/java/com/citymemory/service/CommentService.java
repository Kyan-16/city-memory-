package com.citymemory.service;

import com.citymemory.dto.request.CreateCommentRequest;
import com.citymemory.dto.response.CommentResponse;
import com.citymemory.dto.response.PageResponse;

public interface CommentService {
    
    CommentResponse createComment(Long userId, Long memoryId, CreateCommentRequest request);
    
    PageResponse<CommentResponse> getComments(Long memoryId, int page, int size);
    
    PageResponse<CommentResponse> getReplies(Long commentId, int page, int size);
    
    void deleteComment(Long commentId, Long userId);
    
    PageResponse<CommentResponse> getUserComments(Long userId, int page, int size);
    
    long countUserComments(Long userId);
}
