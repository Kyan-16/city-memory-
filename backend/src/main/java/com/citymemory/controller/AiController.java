package com.citymemory.controller;

import com.citymemory.dto.request.AiGenerateContentRequest;
import com.citymemory.dto.request.AiGenerateRequest;
import com.citymemory.dto.response.ApiResponse;
import com.citymemory.service.AiGenerateService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.web.bind.annotation.*;

/**
 * AI 生成控制器
 * 提供 DeepSeek AI 内容生成服务
 * 所有接口需要登录才能访问（由 Spring Security 控制）
 */
@Slf4j
@RestController
@RequestMapping("/api/ai")
@RequiredArgsConstructor
public class AiController {

    private final AiGenerateService aiGenerateService;

    /**
     * 使用 DeepSeek AI 生成内容（通用接口）
     * 接收自定义 prompt，灵活生成各类内容
     *
     * @param request 包含 prompt、model、maxTokens、temperature
     * @return 生成的内容
     */
    @PostMapping("/generate")
    public ApiResponse<String> generateContent(@Valid @RequestBody AiGenerateRequest request) {
        log.info("AI生成请求，model: {}, prompt长度: {}", request.getModel(), request.getPrompt().length());
        
        try {
            String generatedContent = aiGenerateService.generateContent(
                    request.getPrompt(),
                    request.getModel(),
                    request.getMaxTokens(),
                    request.getTemperature()
            );
            
            log.info("AI生成成功，生成长度: {}", generatedContent.length());
            return ApiResponse.success(generatedContent);
        } catch (Exception e) {
            log.error("AI生成失败", e);
            return ApiResponse.error(500, "AI生成失败：" + e.getMessage());
        }
    }

    /**
     * 使用 DeepSeek AI 生成记忆正文（前端专用接口）
     * 根据标题、地点、年代等信息生成一段记忆故事
     *
     * @param request 包含 title、location、yearTag
     * @return 生成的记忆正文
     */
    @PostMapping("/generate-content")
    public ApiResponse<String> generateMemoryContent(@Valid @RequestBody AiGenerateContentRequest request) {
        log.info("AI生成记忆正文请求，标题: {}", request.getTitle());
        
        try {
            // 构建提示词
            StringBuilder promptBuilder = new StringBuilder();
            promptBuilder.append("请根据以下信息，生成一段生动、有情感的城市记忆故事（200-300字）：\n\n");
            promptBuilder.append("标题：").append(request.getTitle()).append("\n");
            
            if (request.getLocation() != null && !request.getLocation().isEmpty()) {
                promptBuilder.append("地点：").append(request.getLocation()).append("\n");
            }
            
            if (request.getYearTag() != null && !request.getYearTag().isEmpty()) {
                promptBuilder.append("年代：").append(request.getYearTag()).append("\n");
            }
            
            promptBuilder.append("\n要求：\n");
            promptBuilder.append("1. 以第一人称叙述，情感真挚\n");
            promptBuilder.append("2. 包含具体的场景描写和细节\n");
            promptBuilder.append("3. 体现对这座城市的独特记忆和情感\n");
            promptBuilder.append("4. 语言优美，有文学性\n");
            
            String prompt = promptBuilder.toString();
            
            String generatedContent = aiGenerateService.generateContent(
                    prompt,
                    "deepseek-chat",
                    800,
                    0.7
            );
            
            log.info("AI生成记忆正文成功，标题: {}, 生成长度: {}", request.getTitle(), generatedContent.length());
            return ApiResponse.success(generatedContent);
        } catch (Exception e) {
            log.error("AI生成记忆正文失败", e);
            return ApiResponse.error(500, "AI生成失败：" + e.getMessage());
        }
    }

    /**
     * 使用 DeepSeek AI 生成记忆摘要
     *
     * @param content 原始内容
     * @return 生成的摘要
     */
    @PostMapping("/summary")
    public ApiResponse<String> generateSummary(@RequestParam String content) {
        log.info("AI摘要请求，内容长度: {}", content != null ? content.length() : 0);
        
        try {
            String summary = aiGenerateService.generateSummary(content);
            return ApiResponse.success(summary);
        } catch (Exception e) {
            log.error("AI摘要生成失败", e);
            return ApiResponse.error(500, "AI摘要生成失败：" + e.getMessage());
        }
    }
}
