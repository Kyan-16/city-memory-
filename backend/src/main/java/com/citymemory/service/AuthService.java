package com.citymemory.service;

import com.citymemory.dto.request.LoginRequest;
import com.citymemory.dto.request.RegisterRequest;
import com.citymemory.dto.response.LoginResponse;
import com.citymemory.dto.response.UserResponse;

public interface AuthService {
    
    LoginResponse login(LoginRequest request);
    
    LoginResponse register(RegisterRequest request);
    
    UserResponse getCurrentUser(Long userId);
}
