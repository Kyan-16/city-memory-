# 🏙️ 城市记忆 (City Memory)

> **基于地理位置的数字记忆社区** — 用地图标记你的城市故事

一个全栈地理记忆分享平台，包含 **Spring Boot 后端**、**Vue 3 管理后台** 和 **Flutter 移动端**。用户可以通过地图浏览、分享和探索城市记忆，支持图文、视频、位置标签、年代分类等多种形式。

---

## 📱 项目结构

```
city_memory/
├── backend/              # Spring Boot 3.2 + JPA 后端
│   ├── src/main/java/    # Java 源码
│   └── src/main/resources/  # 配置文件和数据库脚本
├── admin-web/            # Vue 3 + Element Plus 管理后台
│   └── src/views/        # 仪表盘、用户管理、记忆审核、评论管理
├── frontend/             # Flutter 跨平台移动端
│   └── lib/
│       ├── screens/      # 首页、地图、创建记忆、个人中心等
│       ├── providers/    # Riverpod 状态管理
│       └── api/          # API 请求封装
└── docs/                 # 文档资源
```

## ✨ 功能特性

### 用户端 (Flutter App)
- 📍 **地图浏览** — 基于百度地图，在地图上查看附近的记忆
- 📝 **创建记忆** — 支持图文、视频、地理位置、年代标签
- 🔍 **探索发现** — 按城市、年代、关键词筛选
- ❤️ **互动系统** — 点赞、评论（支持楼中楼回复）
- 👤 **个人中心** — 个人资料、我的记忆、我的点赞、我的评论
- 🤖 **AI 聊天** — 集成 DeepSeek AI 对话（预留）

### 管理后台 (Vue 3)
- 📊 **仪表盘** — 全站数据统计概览
- 👥 **用户管理** — 用户状态管理
- 📋 **记忆审核** — 内容审核工作流
- 💬 **评论管理** — 评论内容管理

### 技术亮点
- 🗺️ **坐标转换** — 纯本地算法实现 WGS-84 ↔ GCJ-02 ↔ BD-09 转换，零外部 API 依赖
- 💾 **Redis 缓存** — 坐标转换结果缓存，提升性能
- 🛡️ **JWT 认证** — 无状态 Token 认证 + 角色授权
- 📄 **Swagger 文档** — 自动生成 API 接口文档

## 🛠️ 技术栈

| 层级 | 技术 | 版本 |
|------|------|------|
| **后端** | Spring Boot | 3.2 |
| | Spring Data JPA | 3.2 |
| | Spring Security | 3.2 |
| | MySQL | 8.0+ |
| | Redis | 7.x |
| **管理后台** | Vue 3 | 3.4 |
| | Element Plus | 2.6 |
| | Pinia | 2.1 |
| **移动端** | Flutter | 3.29 |
| | Riverpod | 2.3 |
| | Baidu Maps | 3.9 |

## 🚀 快速开始

### 前置条件
- JDK 17+
- Maven 3.6+
- MySQL 8.0+
- Redis 7.x
- Node.js 18+
- Flutter 3.29+（运行移动端时需要）

### 1. 数据库初始化

```bash
# 方式一：使用初始化脚本
mysql -u root -p < backend/src/main/resources/db/init/init_database.sql

# 方式二：JPA 自动建表（ddl-auto=update），首次启动会自动创建
```

### 2. 启动后端

```bash
cd backend

# 配置 application.properties 中的数据库连接信息
# 关键环境变量：
#   SPRING_DATASOURCE_URL=jdbc:mysql://localhost:3306/city_memory
#   SPRING_DATASOURCE_USERNAME=root
#   SPRING_DATASOURCE_PASSWORD=your_password
#   APP_JWT_SECRET=your-256-bit-secret-key

mvn spring-boot:run
```

启动后访问：
- API: http://localhost:8080
- Swagger 文档: http://localhost:8080/swagger-ui.html
- 管理后台: http://localhost:5173

### 3. 启动管理后台

```bash
cd admin-web
npm install
npm run dev
```

### 4. 启动移动端

```bash
cd frontend

# 需要传入百度地图 AK（从百度地图开放平台获取）
flutter run --dart-define=BAIDU_MAP_AK=your_baidu_map_ak_here
```

### 默认账号

| 角色 | 用户名 | 密码 |
|------|--------|------|
| 管理员 | admin | admin123 |
| 测试用户 | testuser | 123456 |

## ⚙️ 环境变量参考

| 变量名 | 说明 | 默认值 |
|--------|------|--------|
| `SPRING_DATASOURCE_URL` | 数据库 JDBC URL | `jdbc:mysql://localhost:3306/city_memory` |
| `SPRING_DATASOURCE_USERNAME` | 数据库用户名 | `root` |
| `SPRING_DATASOURCE_PASSWORD` | 数据库密码 | `change_me_in_production` |
| `APP_JWT_SECRET` | JWT 签名密钥（至少 256 位） | 开发用默认值 |
| `APP_JWT_EXPIRATION_MS` | JWT 过期时间（毫秒） | `86400000`（1 天） |
| `DEEPSEEK_API_KEY` | DeepSeek AI API Key | （可选） |
| `BAIDU_MAP_AK` | 百度地图 API Key | （后端坐标转换不依赖此值） |
| `UPLOAD_MAX_FILE_SIZE` | 上传文件大小限制 | `200MB` |
| `LOGGING_LEVEL_COM_CITYMEMORY` | 日志级别 | `DEBUG` |

Flutter 端通过 `--dart-define=BAIDU_MAP_AK=xxx` 传入百度地图 AK。

## 🗺️ 坐标系统说明

本项目使用百度地图 SDK，前端传递的坐标为 **BD-09**（百度坐标系），数据库中统一存储 **WGS-84**（国际标准 GPS 坐标）。

```
前端 (BD-09) → 后端 (BD-09 → GCJ-02 → WGS-84) → 数据库
数据库 (WGS-84) → 后端 (WGS-84 → GCJ-02 → BD-09) → 前端
```

坐标转换完全在本地完成，使用公开的数学算法，不依赖第三方 API。

---

## 📄 开源协议

MIT License
