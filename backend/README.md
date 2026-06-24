# City Memory Backend

城市记忆后端服务 - 基于 Spring Boot 3.2 + MySQL 8.0 + Redis

## 技术栈

- **框架**: Spring Boot 3.2.0
- **语言**: Java 17
- **数据库**: MySQL 8.0
- **缓存**: Redis 6.0
- **安全**: Spring Security + JWT
- **API 文档**: SpringDoc OpenAPI

## 项目结构

```
src/main/java/com/citymemory/
├── CityMemoryApplication.java      # 主启动类
├── config/                         # 配置类
├── controller/                     # 控制器
├── service/                        # 服务层
├── repository/                     # 数据访问层
├── entity/                         # 实体类
├── dto/                            # 数据传输对象
├── security/                       # 安全组件
└── exception/                      # 异常处理
```

## 快速开始

### 1. 配置数据库

编辑 `src/main/resources/application.properties`：

```properties
spring.datasource.url=jdbc:mysql://localhost:3306/city_memory
spring.datasource.username=root
spring.datasource.password=你的MySQL密码
```

### 2. 创建数据库

```bash
mysql -u root -p
```

```sql
CREATE DATABASE IF NOT EXISTS city_memory CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
```

或者执行 `src/main/resources/schema.sql` 脚本。

### 3. 配置 Redis

确保 Redis 服务已启动，编辑配置：

```properties
spring.data.redis.host=localhost
spring.data.redis.port=6379
spring.data.redis.password=你的Redis密码（如果没有留空）
```

### 4. 配置 JWT

生成一个安全的 JWT 密钥：

```properties
app.jwt.secret=你的JWT密钥（至少32字符）
app.jwt.expiration-ms=86400000
```

### 5. 启动应用

```bash
cd backend
mvn spring-boot:run
```

或者打包后运行：

```bash
mvn clean package
java -jar target/city-memory-backend-1.0.0.jar
```

## API 文档

启动后访问：http://localhost:8080/swagger-ui.html

## 测试账号

| 用户名 | 密码 | 邮箱 |
|--------|------|------|
| testuser | 123456 | test@example.com |
| alice | 123456 | alice@example.com |
| bob | 123456 | bob@example.com |

## 主要 API

### 认证

- `POST /auth/login` - 登录
- `POST /auth/signup` - 注册
- `GET /auth/me` - 获取当前用户

### 记忆

- `GET /api/memories` - 获取记忆列表
- `GET /api/memories/{id}` - 获取记忆详情
- `POST /api/memories` - 创建记忆
- `DELETE /api/memories/{id}` - 删除记忆

### 点赞

- `POST /api/likes/memory/{id}` - 点赞
- `DELETE /api/likes/memory/{id}` - 取消点赞

### 评论

- `POST /api/comments/memory/{id}` - 创建评论
- `GET /api/comments/memory/{id}` - 获取评论列表
- `DELETE /api/comments/{id}` - 删除评论
