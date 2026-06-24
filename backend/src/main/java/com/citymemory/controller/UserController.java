package com.citymemory.controller;

import com.citymemory.dto.request.UpdateProfileRequest;
import com.citymemory.dto.response.ApiResponse;
import com.citymemory.dto.response.CommentResponse;
import com.citymemory.dto.response.PageResponse;
import com.citymemory.dto.response.UserResponse;
import com.citymemory.entity.Memory;
import com.citymemory.entity.User;
import com.citymemory.security.JwtTokenProvider;
import com.citymemory.service.CommentService;
import com.citymemory.service.LikeService;
import com.citymemory.service.UserService;
import lombok.RequiredArgsConstructor;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

import java.io.File;
import java.io.IOException;
import java.util.Arrays;
import java.util.HashSet;
import java.util.Set;
import java.util.UUID;

@RestController
@RequestMapping("/api/user")
@RequiredArgsConstructor
public class UserController {

    private static final Logger logger = LoggerFactory.getLogger(UserController.class);

    // 允许的图片类型
    private static final Set<String> ALLOWED_IMAGE_TYPES = new HashSet<>(Arrays.asList(
            "image/jpeg", "image/jpg", "image/png", "image/gif", "image/webp"
    ));

    // 允许的文件扩展名
    private static final Set<String> ALLOWED_EXTENSIONS = new HashSet<>(Arrays.asList(
            ".jpg", ".jpeg", ".png", ".gif", ".webp"
    ));

    @Value("${app.upload.avatar-path}")
    private String avatarUploadPath;

    private final UserService userService;
    private final LikeService likeService;
    private final CommentService commentService;
    private final JwtTokenProvider jwtTokenProvider;

    @GetMapping("/profile")
    public ResponseEntity<ApiResponse<UserResponse>> getProfile(@RequestHeader(value = "Authorization", required = false) String authorization) {
        Long userId = getCurrentUserId(authorization);
        UserResponse response = userService.getUserProfile(userId);
        return ResponseEntity.ok(ApiResponse.success(response));
    }

    /**
     * 获取当前用户点赞过的记忆列表
     */
    @GetMapping("/likes")
    public ResponseEntity<ApiResponse<PageResponse<Memory>>> getUserLikes(
            @RequestHeader("Authorization") String authorization,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "10") int size) {
        Long userId = getCurrentUserId(authorization);
        PageResponse<Memory> response = likeService.getUserLikes(userId, page, size);
        return ResponseEntity.ok(ApiResponse.success(response));
    }

    /**
     * 获取当前用户发表的评论列表
     */
    @GetMapping("/comments")
    public ResponseEntity<ApiResponse<PageResponse<CommentResponse>>> getUserComments(
            @RequestHeader("Authorization") String authorization,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "10") int size) {
        Long userId = getCurrentUserId(authorization);
        PageResponse<CommentResponse> response = commentService.getUserComments(userId, page, size);
        return ResponseEntity.ok(ApiResponse.success(response));
    }

    /**
     * 从 Authorization 头中获取当前用户ID
     */
    private Long getCurrentUserId(String authorization) {
        if (authorization == null || !authorization.startsWith("Bearer ")) {
            throw new com.citymemory.exception.BusinessException("请先登录", org.springframework.http.HttpStatus.UNAUTHORIZED, 401);
        }
        String token = authorization.substring(7);
        if (!jwtTokenProvider.validateToken(token)) {
            throw new com.citymemory.exception.BusinessException("登录已过期", org.springframework.http.HttpStatus.UNAUTHORIZED, 401);
        }
        String username = jwtTokenProvider.getUsernameFromToken(token);
        User user = userService.findByUsername(username);
        return user.getId();
    }

    @PutMapping("/profile")
    public ResponseEntity<ApiResponse<UserResponse>> updateProfile(
            @RequestHeader(value = "Authorization", required = false) String authorization,
            @RequestBody UpdateProfileRequest request) {
        Long userId = getCurrentUserId(authorization);
        UserResponse response = userService.updateProfile(userId, request);
        return ResponseEntity.ok(ApiResponse.success(response));
    }

    /**
     * 上传用户头像
     *
     * @param file 头像图片文件
     * @param authorization Authorization 请求头
     * @return 头像访问URL
     */
    @PostMapping("/avatar")
    public ResponseEntity<ApiResponse<String>> uploadAvatar(
            @RequestParam("file") MultipartFile file,
            @RequestHeader("Authorization") String authorization) {
        // 从 Authorization 头中提取 token
        if (authorization == null || !authorization.startsWith("Bearer ")) {
            return ResponseEntity.status(401)
                    .body(ApiResponse.error(401, "请先登录"));
        }

        String token = authorization.substring(7);
        
        // 验证 token 并获取用户名
        if (!jwtTokenProvider.validateToken(token)) {
            return ResponseEntity.status(401)
                    .body(ApiResponse.error(401, "登录已过期，请重新登录"));
        }

        String username = jwtTokenProvider.getUsernameFromToken(token);
        
        // 通过 UserService 获取完整的自定义 User 实体
        User currentUser = userService.findByUsername(username);
        Long userId = currentUser.getId();

        // 检查文件是否为空
        if (file.isEmpty()) {
            logger.warn("用户 {} 上传头像失败：文件为空", userId);
            return ResponseEntity.badRequest()
                    .body(ApiResponse.error(400, "文件不能为空"));
        }

        // 检查文件类型
        String contentType = file.getContentType();
        if (contentType == null || !ALLOWED_IMAGE_TYPES.contains(contentType.toLowerCase())) {
            logger.warn("用户 {} 上传头像失败：不支持的文件类型: {}", userId, contentType);
            return ResponseEntity.badRequest()
                    .body(ApiResponse.error(400, "仅支持 JPG、PNG、GIF、WEBP 格式的图片"));
        }

        // 检查文件大小（头像限制为 2MB）
        if (file.getSize() > 2 * 1024 * 1024) {
            logger.warn("用户 {} 上传头像失败：文件过大 {} bytes", userId, file.getSize());
            return ResponseEntity.badRequest()
                    .body(ApiResponse.error(400, "头像图片大小不能超过 2MB"));
        }

        try {
            // 确保上传目录存在
            File uploadDir = new File(avatarUploadPath);
            if (!uploadDir.exists()) {
                boolean created = uploadDir.mkdirs();
                if (!created) {
                    logger.error("创建头像上传目录失败: {}", avatarUploadPath);
                    return ResponseEntity.status(500)
                            .body(ApiResponse.error(500, "服务器内部错误：无法创建上传目录"));
                }
            }

            // 获取原始文件名并提取扩展名
            String originalFilename = file.getOriginalFilename();
            if (originalFilename == null || originalFilename.isEmpty()) {
                originalFilename = "avatar.jpg";
            }

            String extension = getFileExtension(originalFilename);
            if (!ALLOWED_EXTENSIONS.contains(extension.toLowerCase())) {
                logger.warn("用户 {} 上传头像失败：不支持的文件扩展名: {}", userId, extension);
                return ResponseEntity.badRequest()
                        .body(ApiResponse.error(400, "仅支持 .jpg、.jpeg、.png、.gif、.webp 格式的图片"));
            }

            // 生成唯一文件名（使用用户ID前缀便于识别）
            String fileName = "user_" + userId + "_" + UUID.randomUUID().toString().replace("-", "") + extension;
            String filePath = avatarUploadPath + fileName;

            // 保存文件
            File destFile = new File(filePath);
            file.transferTo(destFile);

            // 获取旧头像URL
            String oldAvatarUrl = currentUser.getAvatarUrl();

            // 更新用户头像URL
            String avatarUrl = "/avatars/" + fileName;
            userService.updateAvatar(userId, avatarUrl);

            // 删除旧头像文件（如果不是默认头像）
            if (oldAvatarUrl != null && !oldAvatarUrl.isEmpty() && !oldAvatarUrl.contains("default")) {
                deleteOldAvatar(oldAvatarUrl);
            }

            logger.info("用户 {} 头像上传成功: {}", userId, fileName);
            return ResponseEntity.ok(ApiResponse.success(avatarUrl, "头像上传成功"));

        } catch (IOException e) {
            logger.error("用户 {} 头像上传失败: {}", userId, e.getMessage(), e);
            return ResponseEntity.status(500)
                    .body(ApiResponse.error(500, "文件上传失败: " + e.getMessage()));
        } catch (Exception e) {
            logger.error("用户 {} 头像上传发生未知错误: {}", userId, e.getMessage(), e);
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

    /**
     * 删除旧头像文件
     *
     * @param oldAvatarUrl 旧头像URL
     */
    private void deleteOldAvatar(String oldAvatarUrl) {
        try {
            // 从URL中提取文件名
            String fileName = oldAvatarUrl.substring(oldAvatarUrl.lastIndexOf("/") + 1);
            String oldFilePath = avatarUploadPath + fileName;
            File oldFile = new File(oldFilePath);
            if (oldFile.exists()) {
                boolean deleted = oldFile.delete();
                if (deleted) {
                    logger.info("旧头像已删除: {}", oldFilePath);
                } else {
                    logger.warn("无法删除旧头像: {}", oldFilePath);
                }
            }
        } catch (Exception e) {
            logger.warn("删除旧头像时出错: {}", e.getMessage());
        }
    }
}
