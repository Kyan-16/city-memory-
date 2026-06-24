package com.citymemory.controller.admin;

import com.citymemory.dto.response.ApiResponse;
import com.citymemory.dto.response.PageResponse;
import com.citymemory.dto.response.UserResponse;
import com.citymemory.entity.User;
import com.citymemory.repository.UserRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.List;
import java.util.stream.Collectors;

/**
 * 管理后台用户控制器
 */
@RestController
@RequestMapping("/api/admin/users")
@RequiredArgsConstructor
@PreAuthorize("hasRole('ADMIN')")
public class AdminUserController {

    private final UserRepository userRepository;

    /**
     * 获取用户列表（分页）
     */
    @GetMapping
    public ResponseEntity<ApiResponse<PageResponse<UserResponse>>> getUsers(
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "10") int size,
            @RequestParam(required = false) String username) {
        try {
            Pageable pageable = PageRequest.of(page, size, Sort.by(Sort.Direction.DESC, "createdAt"));
            Page<User> userPage;
            
            if (username != null && !username.isEmpty()) {
                userPage = userRepository.findByUsernameContaining(username, pageable);
            } else {
                userPage = userRepository.findAll(pageable);
            }
            
            List<UserResponse> userList = userPage.getContent().stream()
                    .map(this::convertToResponse)
                    .collect(Collectors.toList());
            
            PageResponse<UserResponse> response = PageResponse.<UserResponse>builder()
                    .content(userList)
                    .totalElements(userPage.getTotalElements())
                    .totalPages(userPage.getTotalPages())
                    .size(userPage.getSize())
                    .pageNumber(userPage.getNumber())
                    .first(userPage.isFirst())
                    .last(userPage.isLast())
                    .build();
            
            return ResponseEntity.ok(ApiResponse.success("获取成功", response));
        } catch (Exception e) {
            return ResponseEntity.ok(ApiResponse.error(500, "获取用户列表失败: " + e.getMessage()));
        }
    }

    /**
     * 禁用/解禁用户
     */
    @PutMapping("/{id}/ban")
    public ResponseEntity<ApiResponse<Void>> banUser(
            @PathVariable Long id,
            @RequestParam boolean banned) {
        try {
            User user = userRepository.findById(id)
                    .orElseThrow(() -> new RuntimeException("用户不存在"));
            
            // 设置用户状态：banned=true 表示禁用，banned=false 表示解禁
            user.setStatus(banned ? "DISABLED" : "ACTIVE");
            userRepository.save(user);
            
            return ResponseEntity.ok(ApiResponse.success(banned ? "禁用成功" : "解禁成功", null));
        } catch (Exception e) {
            return ResponseEntity.ok(ApiResponse.error(500, "操作失败: " + e.getMessage()));
        }
    }

    /**
     * 警告用户（记录警告次数）
     */
    @PutMapping("/{id}/warn")
    public ResponseEntity<ApiResponse<Void>> warnUser(@PathVariable Long id) {
        try {
            User user = userRepository.findById(id)
                    .orElseThrow(() -> new RuntimeException("用户不存在"));
            
            // 增加警告次数
            Integer warnCount = user.getWarnCount();
            if (warnCount == null) {
                warnCount = 0;
            }
            user.setWarnCount(warnCount + 1);
            userRepository.save(user);
            
            return ResponseEntity.ok(ApiResponse.success("警告成功", null));
        } catch (Exception e) {
            return ResponseEntity.ok(ApiResponse.error(500, "警告失败: " + e.getMessage()));
        }
    }

    /**
     * 注销用户（删除）
     */
    @DeleteMapping("/{id}")
    public ResponseEntity<ApiResponse<Void>> deleteUser(@PathVariable Long id) {
        try {
            if (!userRepository.existsById(id)) {
                return ResponseEntity.ok(ApiResponse.error(404, "用户不存在"));
            }
            userRepository.deleteById(id);
            return ResponseEntity.ok(ApiResponse.success("注销成功", null));
        } catch (Exception e) {
            return ResponseEntity.ok(ApiResponse.error(500, "注销失败: " + e.getMessage()));
        }
    }

    private UserResponse convertToResponse(User user) {
        DateTimeFormatter formatter = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");
        return UserResponse.builder()
                .id(user.getId())
                .username(user.getUsername())
                .email(user.getEmail())
                .avatarUrl(user.getAvatarUrl())
                .role(user.getRole() != null ? user.getRole() : "USER")
                .status(user.getStatus() != null ? user.getStatus() : "ACTIVE")
                .createdAt(user.getCreatedAt() != null ? user.getCreatedAt().format(formatter) : null)
                .build();
    }
}
