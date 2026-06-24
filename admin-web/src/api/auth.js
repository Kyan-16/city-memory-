import api from './index'

export const authApi = {
  // 管理员登录
  login(data) {
    return api.post('/auth/login', data)
  },

  // 获取当前用户信息
  getCurrentUser() {
    return api.get('/auth/me')
  }
}
