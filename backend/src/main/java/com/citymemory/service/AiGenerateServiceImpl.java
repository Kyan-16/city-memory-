package com.citymemory.service;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpEntity;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestTemplate;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

@Slf4j
@Service
public class AiGenerateServiceImpl implements AiGenerateService {

    @Value("${app.deepseek.api-key:}")
    private String apiKey;

    @Value("${app.deepseek.base-url:https://api.deepseek.com}")
    private String baseUrl;

    private final RestTemplate restTemplate = new RestTemplate();
    private final ObjectMapper objectMapper = new ObjectMapper();

    @Override
    public String generateContent(String prompt, String model, Integer maxTokens, Double temperature) {
        if (apiKey == null || apiKey.trim().isEmpty()) {
            log.warn("DeepSeek API Key 未配置，返回模拟数据");
            return generateMockContent(prompt);
        }

        try {
            // 构建请求头
            HttpHeaders headers = new HttpHeaders();
            headers.setContentType(MediaType.APPLICATION_JSON);
            headers.set("Authorization", "Bearer " + apiKey);

            // 构建请求体
            Map<String, Object> requestBody = new HashMap<>();
            requestBody.put("model", model != null ? model : "deepseek-chat");
            requestBody.put("max_tokens", maxTokens != null ? maxTokens : 800);
            requestBody.put("temperature", temperature != null ? temperature : 0.7);

            // 构建消息列表
            List<Map<String, String>> messages = new ArrayList<>();
            Map<String, String> systemMessage = new HashMap<>();
            systemMessage.put("role", "system");
            systemMessage.put("content", "你是「城市记忆助手」，一个擅长根据用户描述生成城市记忆短文的AI助手。用户会输入一段描述或关键词，请据此生成一段生动、有情感、以第一人称叙述的城市记忆短文（200-500字）。要求包含具体的场景描写和细节，体现对这座城市的独特记忆和情感。语言优美，有文学性。不要用Markdown格式，只返回纯文本。");
            messages.add(systemMessage);

            Map<String, String> userMessage = new HashMap<>();
            userMessage.put("role", "user");
            userMessage.put("content", prompt);
            messages.add(userMessage);

            requestBody.put("messages", messages);

            // 发送请求
            HttpEntity<Map<String, Object>> request = new HttpEntity<>(requestBody, headers);
            String url = baseUrl + "/v1/chat/completions";

            log.info("调用 DeepSeek API: {}", url);
            ResponseEntity<String> response = restTemplate.postForEntity(url, request, String.class);

            // 解析响应
            if (response.getStatusCode().is2xxSuccessful() && response.getBody() != null) {
                JsonNode root = objectMapper.readTree(response.getBody());
                JsonNode choices = root.path("choices");
                if (choices.isArray() && choices.size() > 0) {
                    JsonNode message = choices.get(0).path("message");
                    String content = message.path("content").asText();
                    log.info("DeepSeek API 调用成功，生成长度: {}", content.length());
                    return content.trim();
                }
            }

            log.error("DeepSeek API 响应异常: {}", response.getBody());
            throw new RuntimeException("AI生成失败：API响应异常");

        } catch (Exception e) {
            log.error("调用 DeepSeek API 失败", e);
            // 如果 API 调用失败，返回模拟数据
            return generateMockContent(prompt);
        }
    }

    @Override
    public String generateSummary(String content) {
        if (content == null || content.trim().isEmpty()) {
            return "";
        }

        String prompt = "请为以下内容生成一段简短的摘要（50字以内）：\n\n" + content;
        return generateContent(prompt, "deepseek-chat", 100, 0.5);
    }

    /**
     * 生成模拟内容（当 API Key 未配置或调用失败时使用）
     */
    private String generateMockContent(String prompt) {
        log.info("生成模拟内容");
        
        // 从提示词中提取标题
        String title = "";
        if (prompt.contains("标题：")) {
            int start = prompt.indexOf("标题：") + 3;
            int end = prompt.indexOf("\n", start);
            if (end > start) {
                title = prompt.substring(start, end).trim();
            }
        }

        return String.format(
            "那是一个阳光明媚的午后，我来到了%s。\n\n" +
            "站在街头，看着来来往往的人群，我不禁想起了很多往事。" +
            "这里的每一条街道、每一栋建筑，都承载着无数人的故事和回忆。\n\n" +
            "我漫步在这座城市的街头巷尾，感受着它独特的韵味。" +
            "街边的老店铺、巷口的老树，都在诉说着岁月的故事。" +
            "这里的一砖一瓦，都让我感到无比的亲切和温暖。\n\n" +
            "时光荏苒，岁月如梭，但这座城市的美好记忆，将永远留存在我的心中。",
            title.isEmpty() ? "这座城市" : title
        );
    }
}
