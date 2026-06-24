package com.citymemory.dto.request;

import jakarta.validation.constraints.NotBlank;
import lombok.Data;

/**
 * AI生成记忆正文请求
 * 前端发布记忆页使用，根据标题生成内容
 */
@Data
public class AiGenerateContentRequest {
    
    /**
     * 记忆标题
     */
    @NotBlank(message = "标题不能为空")
    private String title;
    
    /**
     * 地点名称（可选）
     */
    private String location;
    
    /**
     * 年代标签（可选）
     */
    private String yearTag;
}
