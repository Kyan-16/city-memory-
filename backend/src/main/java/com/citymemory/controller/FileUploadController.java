package com.citymemory.controller;

import com.citymemory.dto.response.ApiResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

import java.io.File;
import java.io.IOException;
import java.util.Arrays;
import java.util.HashSet;
import java.util.Set;
import java.util.UUID;

/**
 * 文件上传控制器
 */
@RestController
@RequestMapping("/api/upload")
public class FileUploadController {

    private static final Logger logger = LoggerFactory.getLogger(FileUploadController.class);

    // 允许的图片类型
    private static final Set<String> ALLOWED_IMAGE_TYPES = new HashSet<>(Arrays.asList(
            "image/jpeg", "image/jpg", "image/png", "image/gif", "image/webp"
    ));

    // 允许的文件扩展名
    private static final Set<String> ALLOWED_EXTENSIONS = new HashSet<>(Arrays.asList(
            ".jpg", ".jpeg", ".png", ".gif", ".webp"
    ));

    @Value("${app.upload.path}")
    private String uploadPath;

    /**
     * 上传图片接口
     *
     * @param file 图片文件
     * @return 图片访问URL
     */
    @PostMapping("/image")
    public ResponseEntity<ApiResponse<String>> uploadImage(@RequestParam("file") MultipartFile file) {
        // 检查文件是否为空
        if (file.isEmpty()) {
            logger.warn("上传失败：文件为空");
            return ResponseEntity.badRequest()
                    .body(ApiResponse.error(400, "文件不能为空"));
        }

        // 检查文件类型
        String contentType = file.getContentType();
        if (contentType == null || !ALLOWED_IMAGE_TYPES.contains(contentType.toLowerCase())) {
            logger.warn("上传失败：不支持的文件类型: {}", contentType);
            return ResponseEntity.badRequest()
                    .body(ApiResponse.error(400, "仅支持 JPG、PNG、GIF、WEBP 格式的图片"));
        }

        try {
            // 确保上传目录存在
            File uploadDir = new File(uploadPath);
            if (!uploadDir.exists()) {
                boolean created = uploadDir.mkdirs();
                if (!created) {
                    logger.error("创建上传目录失败: {}", uploadPath);
                    return ResponseEntity.status(500)
                            .body(ApiResponse.error(500, "服务器内部错误：无法创建上传目录"));
                }
            }

            // 获取原始文件名并提取扩展名
            String originalFilename = file.getOriginalFilename();
            if (originalFilename == null || originalFilename.isEmpty()) {
                originalFilename = "unknown.jpg";
            }

            String extension = getFileExtension(originalFilename);
            if (!ALLOWED_EXTENSIONS.contains(extension.toLowerCase())) {
                logger.warn("上传失败：不支持的文件扩展名: {}", extension);
                return ResponseEntity.badRequest()
                        .body(ApiResponse.error(400, "仅支持 .jpg、.jpeg、.png、.gif、.webp 格式的图片"));
            }

            // 生成唯一文件名
            String fileName = UUID.randomUUID().toString().replace("-", "") + extension;
            String filePath = uploadPath + fileName;

            // 保存文件
            File destFile = new File(filePath);
            file.transferTo(destFile);

            logger.info("图片上传成功: {} -> {}", originalFilename, fileName);

            // 返回访问URL
            String imageUrl = "/images/" + fileName;
            return ResponseEntity.ok(ApiResponse.success(imageUrl, "图片上传成功"));

        } catch (IOException e) {
            logger.error("图片上传失败: {}", e.getMessage(), e);
            return ResponseEntity.status(500)
                    .body(ApiResponse.error(500, "文件上传失败: " + e.getMessage()));
        } catch (Exception e) {
            logger.error("图片上传发生未知错误: {}", e.getMessage(), e);
            return ResponseEntity.status(500)
                    .body(ApiResponse.error(500, "服务器内部错误"));
        }
    }

    /**
     * 获取文件扩展名
     *
     * @param filename 文件名
     * @return 扩展名（包含点）
     */
    private String getFileExtension(String filename) {
        int lastDotIndex = filename.lastIndexOf('.');
        if (lastDotIndex == -1 || lastDotIndex == filename.length() - 1) {
            return ".jpg"; // 默认扩展名
        }
        return filename.substring(lastDotIndex);
    }
}
