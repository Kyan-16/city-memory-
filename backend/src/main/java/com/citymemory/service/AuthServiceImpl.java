package com.citymemory.service;

import com.citymemory.dto.request.LoginRequest;
import com.citymemory.dto.request.RegisterRequest;
import com.citymemory.dto.response.LoginResponse;
import com.citymemory.dto.response.UserResponse;
import com.citymemory.entity.User;
import com.citymemory.exception.BusinessException;
import com.citymemory.repository.UserRepository;
import com.citymemory.security.JwtTokenProvider;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.regex.Pattern;

@Service
@RequiredArgsConstructor
public class AuthServiceImpl implements AuthService {

    private final UserRepository userRepository;
    private final PasswordEncoder passwordEncoder;
    private final JwtTokenProvider jwtTokenProvider;

    // 密码格式：6-10位，只能包含数字和字母
    private static final Pattern PASSWORD_PATTERN = Pattern.compile("^[a-zA-Z0-9]{6,10}$");

    /**
     * 验证密码格式
     */
    private void validatePassword(String password) {
        if (password == null || password.isEmpty()) {
            throw new BusinessException("密码不能为空", HttpStatus.BAD_REQUEST);
        }
        if (!PASSWORD_PATTERN.matcher(password).matches()) {
            throw new BusinessException("密码必须为6-10位数字和字母", HttpStatus.BAD_REQUEST);
        }
    }

    @Override
    public LoginResponse login(LoginRequest request) {
        User user = userRepository.findByUsername(request.getUsername())
                .orElseThrow(() -> new BusinessException("用户名或密码错误", HttpStatus.UNAUTHORIZED));

        if (!passwordEncoder.matches(request.getPassword(), user.getPassword())) {
            throw new BusinessException("用户名或密码错误", HttpStatus.UNAUTHORIZED);
        }

        String token = jwtTokenProvider.generateToken(user.getId(), user.getUsername());

        return LoginResponse.builder()
                .token(token)
                .user(toUserResponse(user))
                .build();
    }

    @Override
    @Transactional
    public LoginResponse register(RegisterRequest request) {
        // 密码格式校验
        validatePassword(request.getPassword());

        if (userRepository.existsByUsername(request.getUsername())) {
            throw new BusinessException("用户名已存在", HttpStatus.CONFLICT);
        }

        if (userRepository.existsByEmail(request.getEmail())) {
            throw new BusinessException("邮箱已被注册", HttpStatus.CONFLICT);
        }

        User user = User.builder()
                .username(request.getUsername())
                .email(request.getEmail())
                .password(passwordEncoder.encode(request.getPassword()))
                .build();

        user = userRepository.save(user);
        String token = jwtTokenProvider.generateToken(user.getId(), user.getUsername());

        return LoginResponse.builder()
                .token(token)
                .user(toUserResponse(user))
                .build();
    }

    @Override
    public UserResponse getCurrentUser(Long userId) {
        User user = userRepository.findById(userId)
                .orElseThrow(() -> new BusinessException("用户不存在", HttpStatus.NOT_FOUND));
        return toUserResponse(user);
    }

    private UserResponse toUserResponse(User user) {
        return UserResponse.builder()
                .id(user.getId())
                .username(user.getUsername())
                .email(user.getEmail())
                .avatarUrl(user.getAvatarUrl())
                .bio(user.getBio())
                .build();
    }
}
