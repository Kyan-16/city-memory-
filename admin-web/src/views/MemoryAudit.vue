<template>
  <div class="memory-audit">
    <h2 class="page-title">记忆审核</h2>
    
    <!-- 筛选栏 -->
    <el-card class="filter-card">
      <div class="filter-bar">
        <span class="filter-label">审核状态：</span>
        <el-radio-group v-model="currentFilter">
          <el-radio-button label="">全部</el-radio-button>
          <el-radio-button label="PENDING">待审核</el-radio-button>
          <el-radio-button label="APPROVED">已通过</el-radio-button>
          <el-radio-button label="REJECTED">已驳回</el-radio-button>
        </el-radio-group>
      </div>
    </el-card>
    
    <!-- 记忆列表 -->
    <el-card class="table-card">
      <div class="table-toolbar">
        <el-button
          type="success"
          :disabled="selectedRows.length === 0"
          @click="handleBatchApprove"
        >
          批量通过
        </el-button>
        <el-button
          type="warning"
          :disabled="selectedRows.length === 0"
          @click="handleBatchReject"
        >
          批量驳回
        </el-button>
      </div>
      <el-table
        v-loading="loading"
        :data="memoryList"
        :key="tableKey"
        border
        stripe
        @selection-change="handleSelectionChange"
      >
        <el-table-column type="selection" width="55" />
        <el-table-column prop="id" label="ID" width="80" />
        <el-table-column prop="title" label="标题" min-width="200">
          <template #default="{ row }">
            <el-link type="primary" @click="showDetail(row)">{{ row.title }}</el-link>
          </template>
        </el-table-column>
        <el-table-column label="作者" width="120">
          <template #default="{ row }">
            {{ row.user?.username || '-' }}
          </template>
        </el-table-column>
        <el-table-column prop="createdAt" label="发布时间" width="180" />
        <el-table-column label="审核状态" width="100">
          <template #default="{ row }">
            <el-tag :type="getStatusType(row.auditStatus)">
              {{ getStatusText(row.auditStatus) || '未设置' }}
            </el-tag>
          </template>
        </el-table-column>
        <el-table-column label="操作" fixed="right" width="280">
          <template #default="{ row }">
            <el-button
              v-if="!row.auditStatus || row.auditStatus === 'PENDING'"
              type="success"
              size="small"
              @click="handleApprove(row)"
            >
              通过
            </el-button>
            <el-button
              v-if="!row.auditStatus || row.auditStatus === 'PENDING'"
              type="warning"
              size="small"
              @click="handleReject(row)"
            >
              驳回
            </el-button>
            <el-button
              type="danger"
              size="small"
              @click="handleDelete(row)"
            >
              删除
            </el-button>
          </template>
        </el-table-column>
      </el-table>
      
      <!-- 分页 -->
      <div class="pagination">
        <el-pagination
          v-model:current-page="pagination.page"
          v-model:page-size="pagination.size"
          :total="pagination.total"
          :page-sizes="[10, 20, 50, 100]"
          layout="total, sizes, prev, pager, next, jumper"
          @size-change="handleSizeChange"
          @current-change="handlePageChange"
        />
      </div>
    </el-card>
    
    <!-- 详情对话框 -->
    <el-dialog
      v-model="detailVisible"
      title="记忆详情"
      width="800px"
    >
      <div v-if="currentMemory" class="memory-detail">
        <h3>{{ currentMemory.title }}</h3>
        <div class="detail-meta">
          <span>作者：{{ currentMemory.user?.username || '-' }}</span>
          <span>发布时间：{{ currentMemory.createdAt }}</span>
          <span>
            状态：
            <el-tag :type="getStatusType(currentMemory.auditStatus)">
              {{ getStatusText(currentMemory.auditStatus) }}
            </el-tag>
          </span>
        </div>
        <div class="detail-location" v-if="currentMemory.locationName">
          <el-icon><Location /></el-icon>
          {{ currentMemory.locationName }}
        </div>
        <div class="detail-content">
          <h4>内容</h4>
          <p>{{ currentMemory.content || '暂无内容' }}</p>
        </div>
        <div class="detail-images" v-if="currentMemory.images && currentMemory.images.length > 0">
          <h4>图片</h4>
          <div class="image-list">
            <el-image
              v-for="(img, index) in currentMemory.images"
              :key="index"
              :src="img"
              :preview-src-list="currentMemory.images"
              fit="cover"
              class="memory-image"
            />
          </div>
        </div>
        <div class="detail-video" v-if="currentMemory.videoUrl">
          <h4>视频</h4>
          <video :src="currentMemory.videoUrl" controls class="memory-video"></video>
        </div>
        <div class="detail-stats">
          <el-tag>浏览 {{ currentMemory.viewCount || 0 }}</el-tag>
          <el-tag>点赞 {{ currentMemory.likeCount || 0 }}</el-tag>
          <el-tag>评论 {{ currentMemory.commentCount || 0 }}</el-tag>
        </div>
      </div>
      <template #footer>
        <el-button @click="detailVisible = false">关闭</el-button>
        <el-button
          v-if="currentMemory?.auditStatus === 'PENDING'"
          type="success"
          @click="handleApprove(currentMemory)"
        >
          通过
        </el-button>
        <el-button
          v-if="currentMemory?.auditStatus === 'PENDING'"
          type="warning"
          @click="handleReject(currentMemory)"
        >
          驳回
        </el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { ref, reactive, onMounted, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { ElMessage, ElMessageBox } from 'element-plus'
import { Search, Location } from '@element-plus/icons-vue'
import { adminApi } from '../api/admin'

const route = useRoute()
const router = useRouter()

const loading = ref(false)
const memoryList = ref([])
const detailVisible = ref(false)
const currentMemory = ref(null)
const selectedRows = ref([])
const tableKey = ref(0) // 用于强制刷新表格

// 当前筛选状态：空字符串表示全部，PENDING/APPROVED/REJECTED 表示对应状态
const currentFilter = ref('')

const pagination = reactive({
  page: 1,
  size: 10,
  total: 0
})

// 从 URL 参数中读取筛选条件
const initFilterFromQuery = () => {
  const { status } = route.query
  if (status) {
    currentFilter.value = status
    console.log('从 URL 参数初始化筛选状态:', currentFilter.value)
  }
}

// 监听 currentFilter 变化，触发数据重新加载
watch(currentFilter, (newVal, oldVal) => {
  console.log('currentFilter 变化:', oldVal, '->', newVal)
  pagination.page = 1
  fetchMemoryList()
})

// 监听路由参数变化，当从其他页面跳转回来时更新筛选
watch(() => route.query, (newQuery) => {
  if (newQuery.status) {
    currentFilter.value = newQuery.status
  } else {
    currentFilter.value = ''
  }
}, { immediate: false })

const getStatusType = (status) => {
  const types = {
    'PENDING': 'warning',
    'APPROVED': 'success',
    'REJECTED': 'danger'
  }
  return types[status] || 'info'
}

const getStatusText = (status) => {
  const texts = {
    'PENDING': '待审核',
    'APPROVED': '已通过',
    'REJECTED': '已驳回'
  }
  return texts[status] || status
}

const fetchMemoryList = async () => {
  loading.value = true
  try {
    const params = {
      page: pagination.page - 1, // 后端从0开始
      size: pagination.size
    }
    if (currentFilter.value) {
      params.status = currentFilter.value
    }
    
    console.log('[fetchMemoryList] 请求参数:', params)
    
    const res = await adminApi.getMemories(params)
    
    console.log('[fetchMemoryList] API 原始响应:', res)
    console.log('[fetchMemoryList] res.data:', res.data)
    
    // 响应拦截器返回的是 { code, message, data } 对象
    // res.data 就是 PageResponse { content, totalElements, ... }
    if (res && res.code === 200 && res.data) {
      const pageData = res.data
      const newList = pageData.content || []
      const newTotal = pageData.totalElements || 0
      
      console.log('[fetchMemoryList] 提取的 content:', newList)
      console.log('[fetchMemoryList] totalElements:', newTotal)
      console.log('[fetchMemoryList] content 中每条记录的 auditStatus:',
        newList.map(m => ({ id: m.id, auditStatus: m.auditStatus })))
      
      // 直接赋值（不要用函数包装，避免丢失响应式）
      memoryList.value = newList
      pagination.total = newTotal
      tableKey.value++
    } else {
      console.error('[fetchMemoryList] 响应格式异常:', res)
      ElMessage.error('获取数据失败')
    }
  } catch (error) {
    console.error('[fetchMemoryList] 请求失败:', error)
    ElMessage.error('获取记忆列表失败')
  } finally {
    loading.value = false
  }
}

const handleSizeChange = (size) => {
  pagination.size = size
  fetchMemoryList()
}

const handlePageChange = (page) => {
  pagination.page = page
  fetchMemoryList()
}

const showDetail = (row) => {
  currentMemory.value = row
  detailVisible.value = true
}

const handleApprove = (row) => {
  ElMessageBox.confirm(`确定要通过记忆 "${row.title}" 吗？`, '提示', {
    confirmButtonText: '确定',
    cancelButtonText: '取消',
    type: 'success'
  }).then(async () => {
    try {
      const res = await adminApi.auditMemory(row.id, 'APPROVED')
      if (res.code === 200) {
        ElMessage.success('审核通过')
        detailVisible.value = false
        fetchMemoryList()
      }
    } catch (error) {
      console.error('审核失败:', error)
    }
  }).catch(() => {})
}

const handleReject = (row) => {
  ElMessageBox.confirm(`确定要驳回记忆 "${row.title}" 吗？`, '提示', {
    confirmButtonText: '确定',
    cancelButtonText: '取消',
    type: 'warning'
  }).then(async () => {
    try {
      const res = await adminApi.auditMemory(row.id, 'REJECTED')
      if (res.code === 200) {
        ElMessage.success('已驳回')
        detailVisible.value = false
        fetchMemoryList()
      }
    } catch (error) {
      console.error('驳回失败:', error)
    }
  }).catch(() => {})
}

const handleDelete = (row) => {
  ElMessageBox.confirm(`确定要删除记忆 "${row.title}" 吗？此操作不可恢复！`, '警告', {
    confirmButtonText: '确定',
    cancelButtonText: '取消',
    type: 'error'
  }).then(async () => {
    try {
      const res = await adminApi.deleteMemory(row.id)
      if (res.code === 200) {
        ElMessage.success('删除成功')
        fetchMemoryList()
      }
    } catch (error) {
      console.error('删除失败:', error)
    }
  }).catch(() => {})
}

const handleSelectionChange = (selection) => {
  selectedRows.value = selection
}

const handleBatchApprove = () => {
  const pendingRows = selectedRows.value.filter(row => row.auditStatus === 'PENDING')
  if (pendingRows.length === 0) {
    ElMessage.warning('请选择待审核的记忆')
    return
  }
  
  ElMessageBox.confirm(
    `确定要通过选中的 ${pendingRows.length} 条记忆吗？`,
    '批量通过',
    { confirmButtonText: '确定', cancelButtonText: '取消', type: 'success' }
  ).then(async () => {
    loading.value = true
    try {
      for (const row of pendingRows) {
        await adminApi.auditMemory(row.id, 'APPROVED')
      }
      ElMessage.success(`已通过 ${pendingRows.length} 条记忆`)
      selectedRows.value = []
      fetchMemoryList()
    } catch (error) {
      console.error('批量审核失败:', error)
      ElMessage.error('批量审核失败')
    } finally {
      loading.value = false
    }
  }).catch(() => {})
}

const handleBatchReject = () => {
  const pendingRows = selectedRows.value.filter(row => row.auditStatus === 'PENDING')
  if (pendingRows.length === 0) {
    ElMessage.warning('请选择待审核的记忆')
    return
  }
  
  ElMessageBox.confirm(
    `确定要驳回选中的 ${pendingRows.length} 条记忆吗？`,
    '批量驳回',
    { confirmButtonText: '确定', cancelButtonText: '取消', type: 'warning' }
  ).then(async () => {
    loading.value = true
    try {
      for (const row of pendingRows) {
        await adminApi.auditMemory(row.id, 'REJECTED')
      }
      ElMessage.success(`已驳回 ${pendingRows.length} 条记忆`)
      selectedRows.value = []
      fetchMemoryList()
    } catch (error) {
      console.error('批量驳回失败:', error)
      ElMessage.error('批量驳回失败')
    } finally {
      loading.value = false
    }
  }).catch(() => {})
}

onMounted(() => {
  initFilterFromQuery()
  fetchMemoryList()
})
</script>

<style scoped>
.page-title {
  margin: 0 0 20px;
  font-size: 24px;
  color: #303133;
}

.filter-card {
  margin-bottom: 20px;
}

.filter-bar {
  display: flex;
  align-items: center;
  gap: 12px;
}

.filter-label {
  font-weight: 500;
  color: #606266;
}

.table-card {
  margin-bottom: 20px;
}

.table-toolbar {
  margin-bottom: 16px;
  display: flex;
  gap: 10px;
}

.pagination {
  margin-top: 20px;
  display: flex;
  justify-content: flex-end;
}

.memory-detail h3 {
  margin: 0 0 16px;
  font-size: 20px;
  color: #303133;
}

.detail-meta {
  display: flex;
  gap: 20px;
  margin-bottom: 16px;
  color: #909399;
  font-size: 14px;
}

.detail-content {
  margin-bottom: 20px;
}

.detail-content h4 {
  margin: 0 0 10px;
  font-size: 16px;
  color: #303133;
}

.detail-content p {
  line-height: 1.8;
  color: #606266;
  white-space: pre-wrap;
}

.detail-location {
  display: flex;
  align-items: center;
  gap: 5px;
  margin-bottom: 16px;
  color: #909399;
  font-size: 14px;
}

.detail-images {
  margin-bottom: 20px;
}

.detail-images h4,
.detail-video h4 {
  margin: 0 0 10px;
  font-size: 16px;
  color: #303133;
}

.image-list {
  display: flex;
  flex-wrap: wrap;
  gap: 10px;
}

.memory-image {
  width: 150px;
  height: 150px;
  border-radius: 8px;
  cursor: pointer;
}

.memory-video {
  width: 100%;
  max-width: 500px;
  border-radius: 8px;
}

.detail-stats {
  display: flex;
  gap: 10px;
  margin-top: 20px;
  padding-top: 20px;
  border-top: 1px solid #e4e7ed;
}
</style>
