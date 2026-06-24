package com.citymemory.service;

import com.citymemory.dto.request.UpdateProfileRequest;
import com.citymemory.dto.response.UserResponse;
import com.citymemory.entity.User;

public interface UserService {

    UserResponse getUserProfile(Long userId);

    UserResponse updateProfile(Long userId, UpdateProfileRequest request);

    /**
     * 根据用户名查找用户
     *
     * @param username 用户名
     * @return 用户实体
     */
    User findByUsername(String username);

    /**
     * 更新用户头像
     *
     * @param userId 用户ID
     * @param avatarUrl 头像URL
     * @return 更新后的用户信息
     */
    UserResponse updateAvatar(Long userId, String avatarUrl);
}
