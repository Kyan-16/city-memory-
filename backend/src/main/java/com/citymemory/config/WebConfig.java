package com.citymemory.config;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.servlet.config.annotation.ResourceHandlerRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

import java.io.File;

/**
 * Web 配置类
 * 配置静态资源映射，使上传的图片和头像可以通过 URL 访问
 */
@Configuration
public class WebConfig implements WebMvcConfigurer {

    private static final Logger logger = LoggerFactory.getLogger(WebConfig.class);

    @Value("${app.upload.path}")
    private String uploadPath;

    @Value("${app.upload.avatar-path}")
    private String avatarUploadPath;

    /**
     * 配置静态资源处理器
     * 将 /images/** 和 /avatars/** 的 URL 映射到本地文件系统的上传目录
     *
     * @param registry 资源处理器注册表
     */
    @Override
    public void addResourceHandlers(ResourceHandlerRegistry registry) {
        // 配置图片上传目录映射
        String imagesLocation = formatResourceLocation(uploadPath);
        String imagesUrl = "file:" + imagesLocation;
        logger.info("配置静态资源映射: /images/** -> {}", imagesUrl);
        registry.addResourceHandler("/images/**")
                .addResourceLocations(imagesUrl)
                .setCachePeriod(3600); // 缓存1小时

        // 配置头像上传目录映射
        String avatarsLocation = formatResourceLocation(avatarUploadPath);
        String avatarsUrl = "file:" + avatarsLocation;
        logger.info("配置静态资源映射: /avatars/** -> {}", avatarsUrl);
        registry.addResourceHandler("/avatars/**")
                .addResourceLocations(avatarsUrl)
                .setCachePeriod(3600); // 缓存1小时

        // 确保上传目录存在
        ensureDirectoryExists(uploadPath, "图片");
        ensureDirectoryExists(avatarUploadPath, "头像");
    }

    /**
     * 格式化资源路径，确保以斜杠结尾
     *
     * @param location 原始路径
     * @return 格式化后的路径
     */
    private String formatResourceLocation(String location) {
        if (location == null || location.isEmpty()) {
            return "";
        }
        if (!location.endsWith("/") && !location.endsWith("\\")) {
            return location + "/";
        }
        return location;
    }

    /**
     * 确保目录存在，如果不存在则创建
     *
     * @param path 目录路径
     * @param name 目录名称（用于日志）
     */
    private void ensureDirectoryExists(String path, String name) {
        if (path == null || path.isEmpty()) {
            return;
        }
        File dir = new File(path);
        if (!dir.exists()) {
            boolean created = dir.mkdirs();
            if (created) {
                logger.info("创建{}上传目录: {}", name, path);
            } else {
                logger.warn("无法创建{}上传目录: {}", name, path);
            }
        }
    }
}
