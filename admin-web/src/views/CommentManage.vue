<template>
  <div class="comment-manage">
    <h2 class="page-title">评论管理</h2>
    
    <!-- 搜索栏 -->
    <el-card class="search-card">
      <el-form :inline="true" :model="searchForm">
        <el-form-item label="评论内容">
          <el-input
            v-model="searchForm.content"
            placeholder="请输入评论内容"
            clearable
            @keyup.enter="handleSearch"
          />
        </el-form-item>
        <el-form-item>
          <el-button type="primary" @click="handleSearch">
            <el-icon><Search /></el-icon>搜索
          </el-button>
          <el-button @click="resetSearch">重置</el-button>
        </el-form-item>
      </el-form>
    </el-card>
    
    <!-- 评论列表 -->
    <el-card class="table-card">
      <el-table
        v-loading="loading"
        :data="commentList"
        border
        stripe
      >
        <el-table-column prop="id" label="ID" width="80" />
        <el-table-column prop="content" label="评论内容" min-width="300">
          <template #default="{ row }">
            <div class="comment-content">{{ row.content }}</div>
          </template>
        </el-table-column>
        <el-table-column prop="memoryTitle" label="所属记忆" width="200">
          <template #default="{ row }">
            <el-link type="primary">{{ row.memoryTitle }}</el-link>
          </template>
        </el-table-column>
        <el-table-column prop="author" label="评论人" width="120" />
        <el-table-column prop="createdAt" label="发布时间" width="180" />
        <el-table-column label="操作" fixed="right" width="120">
          <template #default="{ row }">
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
  </div>
</template>

<script setup>
import { ref, reactive, onMounted } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { Search } from '@element-plus/icons-vue'
import { adminApi } from '../api/admin'

const loading = ref(false)
const commentList = ref([])

const searchForm = reactive({
  content: ''
})

const pagination = reactive({
  page: 1,
  size: 10,
  total: 0
})

const fetchCommentList = async () => {
  loading.value = true
  try {
    const res = await adminApi.getComments({
      page: pagination.page - 1, // 后端从0开始
      size: pagination.size,
      content: searchForm.content
    })
    if (res.code === 200) {
      commentList.value = res.data.content
      pagination.total = res.data.totalElements
    }
  } catch (error) {
    console.error('获取评论列表失败:', error)
  } finally {
    loading.value = false
  }
}

const handleSearch = () => {
  pagination.page = 1
  fetchCommentList()
}

const resetSearch = () => {
  searchForm.content = ''
  pagination.page = 1
  fetchCommentList()
}

const handleSizeChange = (size) => {
  pagination.size = size
  fetchCommentList()
}

const handlePageChange = (page) => {
  pagination.page = page
  fetchCommentList()
}

const handleDelete = (row) => {
  ElMessageBox.confirm('确定要删除这条评论吗？此操作不可恢复！', '警告', {
    confirmButtonText: '确定',
    cancelButtonText: '取消',
    type: 'error'
  }).then(async () => {
    try {
      const res = await adminApi.deleteComment(row.id)
      if (res.code === 200) {
        ElMessage.success('删除成功')
        fetchCommentList()
      }
    } catch (error) {
      console.error('删除评论失败:', error)
    }
  }).catch(() => {})
}

onMounted(() => {
  fetchCommentList()
})
</script>

<style scoped>
.page-title {
  margin: 0 0 20px;
  font-size: 24px;
  color: #303133;
}

.search-card {
  margin-bottom: 20px;
}

.table-card {
  margin-bottom: 20px;
}

.comment-content {
  display: -webkit-box;
  -webkit-line-clamp: 2;
  -webkit-box-orient: vertical;
  overflow: hidden;
  text-overflow: ellipsis;
  line-height: 1.5;
}

.pagination {
  margin-top: 20px;
  display: flex;
  justify-content: flex-end;
}
</style>
