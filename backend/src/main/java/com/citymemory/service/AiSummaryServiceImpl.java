package com.citymemory.service;

import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

@Slf4j
@Service
public class AiSummaryServiceImpl implements AiSummaryService {

    @Value("${app.deepseek.api-key:}")
    private String apiKey;

    @Value("${app.deepseek.base-url:https://api.deepseek.com}")
    private String baseUrl;

    @Override
    public String generateSummary(String content) {
        if (content == null || content.trim().isEmpty()) {
            return "";
        }

        // TODO: call AI - 调用 DeepSeek API 生成摘要
        // 1. 构建请求体，包含 content
        // 2. 发送 HTTP POST 请求到 DeepSeek API
        // 3. 解析响应，提取生成的摘要
        // 4. 返回摘要内容

        log.info("调用 AI 生成摘要，内容长度: {}", content.length());
        
        // 临时返回内容的前100个字符作为摘要（后续替换为真实AI调用）
        int maxLength = Math.min(content.length(), 100);
        String tempSummary = content.substring(0, maxLength);
        if (content.length() > 100) {
            tempSummary += "...";
        }
        
        log.info("临时摘要: {}", tempSummary);
        return tempSummary;
    }
}
