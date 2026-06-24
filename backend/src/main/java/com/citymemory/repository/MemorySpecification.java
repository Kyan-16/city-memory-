package com.citymemory.repository;

import com.citymemory.entity.Memory;
import jakarta.persistence.criteria.Predicate;
import org.springframework.data.jpa.domain.Specification;

import java.util.ArrayList;
import java.util.List;

/**
 * JPA Specification 动态查询构建器
 * 用于替代内存过滤，将筛选条件下推到数据库层执行
 */
public class MemorySpecification {

    /**
     * 构建公开记忆的筛选条件（关键词 + 城市 + 年代）
     * 所有条件均为可选，且用 AND 连接
     */
    public static Specification<Memory> withFilters(String keyword, String city, Integer decade) {
        return (root, query, criteriaBuilder) -> {
            List<Predicate> predicates = new ArrayList<>();

            // 只查公开的记忆
            predicates.add(criteriaBuilder.isTrue(root.get("isPublic")));

            // 关键词过滤（标题、内容、地点名任一匹配即可，用 OR 连接）
            if (keyword != null && !keyword.trim().isEmpty()) {
                String pattern = "%" + keyword.trim().toLowerCase() + "%";
                Predicate titleLike = criteriaBuilder.like(
                        criteriaBuilder.lower(root.get("title")), pattern);
                Predicate contentLike = criteriaBuilder.like(
                        criteriaBuilder.lower(root.get("content")), pattern);
                Predicate locationLike = criteriaBuilder.like(
                        criteriaBuilder.lower(root.get("locationName")), pattern);
                predicates.add(criteriaBuilder.or(titleLike, contentLike, locationLike));
            }

            // 城市过滤（地点名模糊匹配）
            if (city != null && !city.trim().isEmpty()) {
                predicates.add(criteriaBuilder.like(
                        root.get("locationName"), "%" + city.trim() + "%"));
            }

            // 年代过滤（yearTag BETWEEN decade AND decade + 9）
            if (decade != null) {
                predicates.add(criteriaBuilder.between(
                        root.get("yearTag"), decade, decade + 9));
            }

            return criteriaBuilder.and(predicates.toArray(new Predicate[0]));
        };
    }
}
