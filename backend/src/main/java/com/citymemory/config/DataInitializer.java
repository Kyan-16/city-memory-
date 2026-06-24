package com.citymemory.config;

import com.citymemory.entity.User;
import com.citymemory.repository.UserRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.boot.CommandLineRunner;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Component;

@Slf4j
@Component
@RequiredArgsConstructor
public class DataInitializer implements CommandLineRunner {

    private final UserRepository userRepository;
    private final PasswordEncoder passwordEncoder;

    @Override
    public void run(String... args) {
        initTestUser();
    }

    private void initTestUser() {
        String testUsername = "testuser";
        String testEmail = "test@example.com";

        if (userRepository.existsByUsername(testUsername)) {
            log.info("测试账号 '{}' 已存在，跳过创建", testUsername);
            return;
        }

        User testUser = User.builder()
                .username(testUsername)
                .email(testEmail)
                .password(passwordEncoder.encode("123456"))
                .bio("这是一个测试账号，用于前端调试")
                .build();

        userRepository.save(testUser);
        log.info("测试账号创建成功: username={}, password=123456", testUsername);
    }
}
