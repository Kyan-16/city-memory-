package com.citymemory.dto.response;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class UserResponse {
    
    private Long id;
    private String username;
    private String email;
    private String avatarUrl;
    private String bio;
    
    // 统计数据
    private Long totalLikesReceived;  // 获赞总数
    private Long totalComments;       // 评论总数
}
