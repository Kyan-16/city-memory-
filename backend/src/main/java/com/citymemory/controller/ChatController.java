package com.citymemory.controller;

import com.citymemory.dto.ChatRequest;
import com.citymemory.dto.ChatResponse;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.node.ArrayNode;
import com.fasterxml.jackson.databind.node.ObjectNode;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpEntity;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpMethod;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.client.RestTemplate;

import java.util.List;
import java.util.Map;

/**
 * AI 聊天控制器
 * 处理与 DeepSeek AI 的聊天对话
 */
@Slf4j
@RestController
@RequestMapping("/api/ai")
@RequiredArgsConstructor
public class ChatController {

    @Value("${app.deepseek.api-key:}")
    private String deepseekApiKey;

    @Value("${app.deepseek.base-url:https://api.deepseek.com}")
    private String deepseekBaseUrl;

    private final ObjectMapper objectMapper;
    private final RestTemplate restTemplate = new RestTemplate();

    /**
     * 系统提示词 - 定义助手人设
     */
    private static final String SYSTEM_PROMPT = """
            你叫小忆，是一个热情、博学的城市文化导游。
            你对世界各地的城市历史、文化、美食和景点都非常了解。
            你的回答简洁生动，充满对城市的热爱，并乐于为用户提供旅行建议。
            你可以帮助用户：
            1. 介绍城市的历史文化背景
            2. 推荐当地特色美食和餐厅
            3. 推荐值得一游的景点和路线
            4. 分享城市的趣闻轶事
            5. 提供旅行规划和建议
            请用友好、热情的语气回答用户的问题。
            """;

    /**
     * AI 聊天接口
     * 接收用户消息，调用 DeepSeek API 获取回复
     *
     * @param request 包含用户消息的请求体
     * @return 包含助手回复的响应
     */
    @PostMapping("/chat")
    public ResponseEntity<ChatResponse> chat(@RequestBody ChatRequest request) {
        if (request == null || request.getMessage() == null || request.getMessage().trim().isEmpty()) {
            return ResponseEntity.badRequest()
                    .body(ChatResponse.builder()
                            .reply("请输入您想咨询的内容")
                            .build());
        }

        if (deepseekApiKey == null || deepseekApiKey.isEmpty()) {
            log.error("DeepSeek API Key 未配置");
            return ResponseEntity.ok()
                    .body(ChatResponse.builder()
                            .reply("抱歉，AI 服务暂时不可用，请稍后重试")
                            .build());
        }

        try {
            ObjectNode requestBody = objectMapper.createObjectNode();
            requestBody.put("model", "deepseek-chat");

            ArrayNode messages = requestBody.putArray("messages");

            // 1. 系统消息（人设提示词）
            ObjectNode systemMessage = messages.addObject();
            systemMessage.put("role", "system");
            systemMessage.put("content", SYSTEM_PROMPT);

            // 2. 历史对话消息（由前端传递）
            if (request.getHistory() != null && !request.getHistory().isEmpty()) {
                for (Map<String, String> historyMsg : request.getHistory()) {
                    ObjectNode histNode = messages.addObject();
                    histNode.put("role", historyMsg.get("role"));
                    histNode.put("content", historyMsg.get("content"));
                }
            }

            // 3. 当前用户消息
            ObjectNode userMessage = messages.addObject();
            userMessage.put("role", "user");
            userMessage.put("content", request.getMessage().trim());

            requestBody.put("temperature", 0.7);
            requestBody.put("max_tokens", 800);

            HttpHeaders headers = new HttpHeaders();
            headers.setContentType(MediaType.APPLICATION_JSON);
            headers.set("Authorization", "Bearer " + deepseekApiKey);

            String apiUrl = deepseekBaseUrl + "/chat/completions";
            log.info("调用 DeepSeek API: {}, 历史消息数: {}", apiUrl,
                    request.getHistory() != null ? request.getHistory().size() : 0);

            HttpEntity<String> entity = new HttpEntity<>(requestBody.toString(), headers);
            ResponseEntity<String> response = restTemplate.exchange(
                    apiUrl, HttpMethod.POST, entity, String.class);

            if (response.getBody() == null) {
                log.error("DeepSeek API 返回空响应");
                return ResponseEntity.ok()
                        .body(ChatResponse.builder()
                                .reply("抱歉，AI 服务响应异常，请稍后重试")
                                .build());
            }

            JsonNode jsonResponse = objectMapper.readTree(response.getBody());

            if (jsonResponse.has("error")) {
                JsonNode errorNode = jsonResponse.get("error");
                String errorMessage = errorNode.has("message")
                        ? errorNode.get("message").asText()
                        : "未知错误";
                log.error("DeepSeek API 返回错误: {}", errorMessage);
                return ResponseEntity.ok()
                        .body(ChatResponse.builder()
                                .reply("抱歉，AI 服务暂时不可用，请稍后重试")
                                .build());
            }

            JsonNode choices = jsonResponse.get("choices");
            if (choices == null || !choices.isArray() || choices.isEmpty()) {
                log.error("DeepSeek API 响应格式异常: 无 choices 字段");
                return ResponseEntity.ok()
                        .body(ChatResponse.builder()
                                .reply("抱歉，AI 服务响应异常，请稍后重试")
                                .build());
            }

            JsonNode firstChoice = choices.get(0);
            JsonNode messageNode = firstChoice.get("message");
            if (messageNode == null || !messageNode.has("content")) {
                log.error("DeepSeek API 响应格式异常: 无 message.content 字段");
                return ResponseEntity.ok()
                        .body(ChatResponse.builder()
                                .reply("抱歉，AI 服务响应异常，请稍后重试")
                                .build());
            }

            String replyContent = messageNode.get("content").asText();
            log.info("DeepSeek API 调用成功，回复长度: {}", replyContent.length());

            return ResponseEntity.ok()
                    .body(ChatResponse.builder()
                            .reply(replyContent)
                            .build());

        } catch (Exception e) {
            log.error("调用 DeepSeek API 异常", e);
            return ResponseEntity.ok()
                    .body(ChatResponse.builder()
                            .reply("抱歉，AI 服务暂时不可用，请稍后重试")
                            .build());
        }
    }

    /**
     * 向 DeepSeek 发送请求并提取回复的通用方法
     */
    private String callDeepSeek(ObjectNode requestBody) {
        HttpHeaders headers = new HttpHeaders();
        headers.setContentType(MediaType.APPLICATION_JSON);
        headers.set("Authorization", "Bearer " + deepseekApiKey);

        String apiUrl = deepseekBaseUrl + "/chat/completions";
        HttpEntity<String> entity = new HttpEntity<>(requestBody.toString(), headers);
        ResponseEntity<String> response = restTemplate.exchange(
                apiUrl, HttpMethod.POST, entity, String.class);

        if (response.getBody() == null) {
            throw new RuntimeException("DeepSeek API 返回空响应");
        }

        try {
            JsonNode jsonResponse = objectMapper.readTree(response.getBody());

            if (jsonResponse.has("error")) {
                JsonNode errorNode = jsonResponse.get("error");
                throw new RuntimeException(errorNode.has("message")
                        ? errorNode.get("message").asText() : "未知错误");
            }

            JsonNode choices = jsonResponse.get("choices");
            if (choices == null || !choices.isArray() || choices.isEmpty()) {
                throw new RuntimeException("DeepSeek API 响应异常: 无 choices 字段");
            }

            JsonNode messageNode = choices.get(0).get("message");
            if (messageNode == null || !messageNode.has("content")) {
                throw new RuntimeException("DeepSeek API 响应异常: 无 message.content 字段");
            }

            return messageNode.get("content").asText().trim();
        } catch (Exception e) {
            throw new RuntimeException("解析 DeepSeek 响应失败: " + e.getMessage(), e);
        }
    }

    /**
     * 对话历史摘要接口
     * 对长对话历史进行摘要，优化 token 消耗
     *
     * @param request 包含 history 列表
     * @return 摘要文本
     */
    @PostMapping("/summarize")
    public ResponseEntity<ChatResponse> summarizeHistory(@RequestBody Map<String, Object> request) {
        if (deepseekApiKey == null || deepseekApiKey.isEmpty()) {
            log.error("DeepSeek API Key 未配置");
            return ResponseEntity.ok()
                    .body(ChatResponse.builder()
                            .reply("")
                            .build());
        }

        try {
            @SuppressWarnings("unchecked")
            List<Map<String, String>> history = (List<Map<String, String>>) request.get("history");

            if (history == null || history.isEmpty()) {
                return ResponseEntity.ok()
                        .body(ChatResponse.builder()
                                .reply("")
                                .build());
            }

            // 构建对话文本
            StringBuilder dialogText = new StringBuilder();
            for (Map<String, String> msg : history) {
                String role = "user".equals(msg.get("role")) ? "用户" : "助手";
                dialogText.append(role).append("：").append(msg.get("content")).append("\n\n");
            }

            // 构建摘要请求
            String summaryPrompt = """
你是对话摘要助手。请用简洁的语言总结以下对话的核心内容和关键信息，保留所有重要事实和用户意图。
要求：
1. 保留用户的主要问题和需求
2. 保留助手给出的关键回答和信息
3. 去除客套话和冗余内容
4. 用一段话概括，不超过300字

对话内容：
%s
""".formatted(dialogText.toString());

            ObjectNode requestBody = objectMapper.createObjectNode();
            requestBody.put("model", "deepseek-chat");

            ArrayNode messages = requestBody.putArray("messages");
            ObjectNode userMsg = messages.addObject();
            userMsg.put("role", "user");
            userMsg.put("content", summaryPrompt);

            requestBody.put("temperature", 0.3);
            requestBody.put("max_tokens", 500);

            String summary = callDeepSeek(requestBody);
            log.info("对话摘要成功，摘要长度: {}", summary.length());

            return ResponseEntity.ok()
                    .body(ChatResponse.builder()
                            .reply(summary)
                            .build());

        } catch (Exception e) {
            log.error("对话摘要失败", e);
            return ResponseEntity.ok()
                    .body(ChatResponse.builder()
                            .reply("")
                            .build());
        }
    }
}
