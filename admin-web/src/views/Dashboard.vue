<template>
  <div class="dashboard">
    <h2 class="page-title">仪表盘</h2>
    
    <!-- 统计卡片 -->
    <el-row :gutter="20">
      <el-col :span="6">
        <el-card class="stat-card clickable" @click="goToUserManage">
          <div class="stat-item">
            <div class="stat-icon" style="background: #409EFF;">
              <el-icon :size="32"><User /></el-icon>
            </div>
            <div class="stat-info">
              <div class="stat-value">{{ stats.userCount }}</div>
              <div class="stat-label">用户总数</div>
            </div>
          </div>
        </el-card>
      </el-col>
      
      <el-col :span="6">
        <el-card class="stat-card clickable" @click="goToMemoryAudit">
          <div class="stat-item">
            <div class="stat-icon" style="background: #67C23A;">
              <el-icon :size="32"><Document /></el-icon>
            </div>
            <div class="stat-info">
              <div class="stat-value">{{ stats.memoryCount }}</div>
              <div class="stat-label">记忆总数</div>
            </div>
          </div>
        </el-card>
      </el-col>
      
      <el-col :span="6">
        <el-card class="stat-card clickable" @click="goToPendingMemories">
          <div class="stat-item">
            <div class="stat-icon" style="background: #E6A23C;">
              <el-icon :size="32"><Warning /></el-icon>
            </div>
            <div class="stat-info">
              <div class="stat-value">{{ stats.pendingMemoryCount }}</div>
              <div class="stat-label">待审核记忆</div>
            </div>
          </div>
        </el-card>
      </el-col>
      
      <el-col :span="6">
        <el-card class="stat-card clickable" @click="goToCommentManage">
          <div class="stat-item">
            <div class="stat-icon" style="background: #F56C6C;">
              <el-icon :size="32"><ChatDotRound /></el-icon>
            </div>
            <div class="stat-info">
              <div class="stat-value">{{ stats.commentCount }}</div>
              <div class="stat-label">评论总数</div>
            </div>
          </div>
        </el-card>
      </el-col>
    </el-row>
    
    <!-- 今日数据 -->
    <el-row :gutter="20" style="margin-top: 20px;">
      <el-col :span="12">
        <el-card>
          <template #header>
            <div class="card-header">
              <span>今日新增</span>
            </div>
          </template>
          <div class="today-stats">
            <div class="today-item">
              <div class="today-value">{{ stats.todayUserCount }}</div>
              <div class="today-label">新增用户</div>
            </div>
            <div class="today-item">
              <div class="today-value">{{ stats.todayMemoryCount }}</div>
              <div class="today-label">新增记忆</div>
            </div>
          </div>
        </el-card>
      </el-col>
      
      <el-col :span="12">
        <el-card>
          <template #header>
            <div class="card-header">
              <span>系统公告</span>
            </div>
          </template>
          <div class="notice-list">
            <div class="notice-item">
              <el-tag size="small" type="success">新功能</el-tag>
              <span class="notice-text">视频上传功能已上线</span>
            </div>
            <div class="notice-item">
              <el-tag size="small" type="warning">提醒</el-tag>
              <span class="notice-text">请及时审核待处理的记忆</span>
            </div>
            <div class="notice-item">
              <el-tag size="small">公告</el-tag>
              <span class="notice-text">系统将于今晚进行维护升级</span>
            </div>
          </div>
        </el-card>
      </el-col>
    </el-row>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { User, Document, Warning, ChatDotRound } from '@element-plus/icons-vue'
import { adminApi } from '../api/admin'

const router = useRouter()

const stats = ref({
  userCount: 0,
  memoryCount: 0,
  pendingMemoryCount: 0,
  commentCount: 0,
  todayUserCount: 0,
  todayMemoryCount: 0
})

const fetchStats = async () => {
  try {
    const res = await adminApi.getStats()
    if (res.code === 200) {
      stats.value = res.data
    }
  } catch (error) {
    console.error('获取统计数据失败:', error)
  }
}

// 跳转到用户管理页面
const goToUserManage = () => {
  router.push('/users')
}

// 跳转到记忆审核页面
const goToMemoryAudit = () => {
  router.push('/memories')
}

// 跳转到记忆审核页面，并自动筛选待审核状态
const goToPendingMemories = () => {
  router.push({
    path: '/memories',
    query: { status: 'PENDING' }
  })
}

// 跳转到评论管理页面
const goToCommentManage = () => {
  router.push('/comments')
}

onMounted(() => {
  fetchStats()
})
</script>

<style scoped>
.page-title {
  margin: 0 0 20px;
  font-size: 24px;
  color: #303133;
}

.stat-card {
  transition: all 0.3s ease;
}

.stat-card:hover {
  transform: translateY(-5px);
}

/* 可点击卡片样式 */
.stat-card.clickable {
  cursor: pointer;
}

.stat-card.clickable:hover {
  box-shadow: 0 8px 24px rgba(0, 0, 0, 0.15);
}

.stat-item {
  display: flex;
  align-items: center;
  gap: 16px;
}

.stat-icon {
  width: 64px;
  height: 64px;
  border-radius: 8px;
  display: flex;
  align-items: center;
  justify-content: center;
  color: #fff;
}

.stat-info {
  flex: 1;
}

.stat-value {
  font-size: 28px;
  font-weight: bold;
  color: #303133;
  line-height: 1;
}

.stat-label {
  font-size: 14px;
  color: #909399;
  margin-top: 8px;
}

.card-header {
  font-weight: bold;
}

.today-stats {
  display: flex;
  gap: 40px;
}

.today-item {
  text-align: center;
}

.today-value {
  font-size: 32px;
  font-weight: bold;
  color: #409EFF;
}

.today-label {
  font-size: 14px;
  color: #909399;
  margin-top: 8px;
}

.notice-list {
  display: flex;
  flex-direction: column;
  gap: 12px;
}

.notice-item {
  display: flex;
  align-items: center;
  gap: 12px;
}

.notice-text {
  font-size: 14px;
  color: #606266;
}
</style>
