package com.citymemory.dto.response;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;
import java.util.List;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class MemoryResponse {
    
    private Long id;
    private UserResponse user;
    private String title;
    private String content;
    private String summary;
    private String locationName;
    private Double latitude;
    private Double longitude;
    private List<String> images;
    private Integer yearTag;
    private Boolean isPublic;
    private Integer viewCount;
    private Integer likeCount;
    private Integer commentCount;
    private Boolean isLiked;
    private LocalDateTime createdAt;
}
