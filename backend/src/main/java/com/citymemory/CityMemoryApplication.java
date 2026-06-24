package com.citymemory;

import com.citymemory.entity.User;
import com.citymemory.repository.UserRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.boot.CommandLineRunner;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.context.annotation.Bean;
import org.springframework.scheduling.annotation.EnableAsync;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.web.client.RestTemplate;

@SpringBootApplication
@EnableAsync
@Slf4j
public class CityMemoryApplication {

    public static void main(String[] args) {
        SpringApplication.run(CityMemoryApplication.class, args);
    }

    /**
     * RestTemplate Bean，用于调用外部 API
     */
    @Bean
    public RestTemplate restTemplate() {
        return new RestTemplate();
    }

    @Bean
    public CommandLineRunner initTestUser(UserRepository userRepository, PasswordEncoder passwordEncoder) {
        return args -> {
            String testUsername = "testuser";
            String testPassword = "123456";

            // 检查测试账号是否已存在
            if (userRepository.existsByUsername(testUsername)) {
                log.info("测试账号 '{}' 已存在，跳过创建", testUsername);
                return;
            }

            // 创建测试账号，密码使用明文（PasswordEncoder 现在不做加密）
            User testUser = User.builder()
                    .username(testUsername)
                    .email("testuser@example.com")
                    .password(passwordEncoder.encode(testPassword))
                    .bio("我是测试用户，欢迎使用城市记忆！")
                    .build();

            userRepository.save(testUser);
            log.info("✅ 测试账号创建成功: {} / {}", testUsername, testPassword);
        };
    }
}
