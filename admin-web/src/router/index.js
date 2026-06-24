import { createRouter, createWebHistory } from 'vue-router'
import { useAuthStore } from '../stores/auth'

const routes = [
  {
    path: '/login',
    name: 'Login',
    component: () => import('../views/Login.vue'),
    meta: { public: true }
  },
  {
    path: '/',
    name: 'Layout',
    component: () => import('../views/Layout.vue'),
    redirect: '/dashboard',
    children: [
      {
        path: 'dashboard',
        name: 'Dashboard',
        component: () => import('../views/Dashboard.vue'),
        meta: { title: '仪表盘' }
      },
      {
        path: 'users',
        name: 'UserManage',
        component: () => import('../views/UserManage.vue'),
        meta: { title: '用户管理' }
      },
      {
        path: 'memories',
        name: 'MemoryAudit',
        component: () => import('../views/MemoryAudit.vue'),
        meta: { title: '记忆审核' }
      },
      {
        path: 'comments',
        name: 'CommentManage',
        component: () => import('../views/CommentManage.vue'),
        meta: { title: '评论管理' }
      }
    ]
  }
]

const router = createRouter({
  history: createWebHistory(),
  routes
})

// 路由守卫
router.beforeEach((to, from, next) => {
  const authStore = useAuthStore()
  
  if (to.meta.public) {
    // 公开页面，直接访问
    next()
  } else if (authStore.token) {
    // 已登录，允许访问
    next()
  } else {
    // 未登录，跳转到登录页
    next('/login')
  }
})

export default router
