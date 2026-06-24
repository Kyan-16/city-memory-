package com.citymemory.controller;

import com.citymemory.dto.response.ApiResponse;
import com.citymemory.dto.response.CityCountResponse;
import com.citymemory.service.MemoryService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

/**
 * 分类浏览控制器
 * 提供城市和年代分类接口
 */
@RestController
@RequestMapping("/api/categories")
@RequiredArgsConstructor
public class CategoryController {

    private final MemoryService memoryService;

    /**
     * 获取所有城市列表
     * 返回所有记忆中出现过的城市名称及对应记忆数量
     */
    @GetMapping("/cities")
    public ResponseEntity<ApiResponse<List<CityCountResponse>>> getAllCities() {
        List<CityCountResponse> cities = memoryService.getAllCities();
        return ResponseEntity.ok(ApiResponse.success(cities));
    }

    /**
     * 获取所有年代列表
     * 返回所有记忆中包含的年代分类（去重排序）
     */
    @GetMapping("/decades")
    public ResponseEntity<ApiResponse<List<Integer>>> getAllDecades() {
        List<Integer> decades = memoryService.getAllDecades();
        return ResponseEntity.ok(ApiResponse.success(decades));
    }
}
