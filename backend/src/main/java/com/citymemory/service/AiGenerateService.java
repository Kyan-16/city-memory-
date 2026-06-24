package com.citymemory.service;

public interface AiGenerateService {
    
    /**
     * 使用 AI 生成内容
     * @param prompt 提示词
     * @param model 模型名称
     * @param maxTokens 最大token数
     * @param temperature 温度参数
     * @return 生成的内容
     */
    String generateContent(String prompt, String model, Integer maxTokens, Double temperature);
    
    /**
     * 生成摘要
     * @param content 原始内容
     * @return 摘要
     */
    String generateSummary(String content);
}
