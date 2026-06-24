import api from './index'

export const adminApi = {
  // 获取统计数据
  getStats() {
    return api.get('/admin/stats')
  },

  // 获取用户列表
  getUsers(params) {
    return api.get('/admin/users', { params })
  },

  // 禁用/解禁用户
  banUser(userId, banned) {
    return api.put(`/admin/users/${userId}/ban?banned=${banned}`)
  },

  // 警告用户
  warnUser(userId) {
    return api.put(`/admin/users/${userId}/warn`)
  },

  // 删除用户
  deleteUser(userId) {
    return api.delete(`/admin/users/${userId}`)
  },

  // 获取记忆列表
  getMemories(params) {
    return api.get('/admin/memories', { params })
  },

  // 审核记忆
  auditMemory(memoryId, status) {
    return api.put(`/admin/memories/${memoryId}/audit?status=${status}`)
  },

  // 删除记忆
  deleteMemory(memoryId) {
    return api.delete(`/admin/memories/${memoryId}`)
  },

  // 获取评论列表
  getComments(params) {
    return api.get('/admin/comments', { params })
  },

  // 删除评论
  deleteComment(commentId) {
    return api.delete(`/admin/comments/${commentId}`)
  }
}
