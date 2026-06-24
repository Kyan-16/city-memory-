package com.citymemory.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.List;

@Data
@NoArgsConstructor
@AllArgsConstructor
public class CreateMemoryRequest {
    
    @NotBlank(message = "标题不能为空")
    @Size(max = 200, message = "标题不能超过200个字符")
    private String title;
    
    @NotBlank(message = "内容不能为空")
    private String content;
    
    @Size(max = 200, message = "地点名称不能超过200个字符")
    private String locationName;
    
    private Double latitude;
    
    private Double longitude;
    
    private List<String> images;
    
    private Integer yearTag;
    
    private Boolean isPublic = true;
}
