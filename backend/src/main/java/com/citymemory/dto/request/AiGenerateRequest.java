package com.citymemory.dto.request;

import jakarta.validation.constraints.NotBlank;
import lombok.Data;

@Data
public class AiGenerateRequest {
    
    @NotBlank(message = "提示词不能为空")
    private String prompt;
    
    private String model = "deepseek-chat";
    
    private Integer maxTokens = 800;
    
    private Double temperature = 0.7;
}
