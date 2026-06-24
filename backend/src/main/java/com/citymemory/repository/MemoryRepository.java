package com.citymemory.repository;

import com.citymemory.entity.Memory;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface MemoryRepository extends JpaRepository<Memory, Long> {
    
    Page<Memory> findByIsPublicTrue(Pageable pageable);
    
    Page<Memory> findByUserId(Long userId, Pageable pageable);
    
    Page<Memory> findByYearTag(Integer yearTag, Pageable pageable);
    
    /**
     * 查询附近的记忆（使用Haversine公式计算距离）
     * @param lat 纬度
     * @param lng 经度
     * @param radius 半径（米）
     * @return 附近的记忆列表
     */
    @Query(value = "SELECT * FROM memories m WHERE m.latitude IS NOT NULL AND m.longitude IS NOT NULL AND " +
            "(6371000 * acos(cos(radians(:lat)) * cos(radians(m.latitude)) * " +
            "cos(radians(m.longitude) - radians(:lng)) + sin(radians(:lat)) * sin(radians(m.latitude)))) <= :radius " +
            "ORDER BY (6371000 * acos(cos(radians(:lat)) * cos(radians(m.latitude)) * " +
            "cos(radians(m.longitude) - radians(:lng)) + sin(radians(:lat)) * sin(radians(m.latitude))))",
            nativeQuery = true)
    List<Memory> findNearbyMemories(@Param("lat") Double lat, @Param("lng") Double lng, @Param("radius") Double radius);
    
    @Modifying
    @Query("UPDATE Memory m SET m.viewCount = m.viewCount + 1 WHERE m.id = :id")
    void incrementViewCount(@Param("id") Long id);
    
    @Modifying
    @Query("UPDATE Memory m SET m.likeCount = m.likeCount + 1 WHERE m.id = :id")
    void incrementLikeCount(@Param("id") Long id);
    
    @Modifying
    @Query("UPDATE Memory m SET m.likeCount = m.likeCount - 1 WHERE m.id = :id AND m.likeCount > 0")
    void decrementLikeCount(@Param("id") Long id);
    
    @Modifying
    @Query("UPDATE Memory m SET m.commentCount = m.commentCount + 1 WHERE m.id = :id")
    void incrementCommentCount(@Param("id") Long id);
    
    @Modifying
    @Query("UPDATE Memory m SET m.commentCount = m.commentCount - 1 WHERE m.id = :id AND m.commentCount > 0")
    void decrementCommentCount(@Param("id") Long id);
    
    /**
     * 查询指定视野范围内的记忆（使用 WGS-84 坐标）
     * 优化：只加载当前视野内的记忆点，减少坐标转换 API 调用
     * 
     * @param minLat 最小纬度（西南角）
     * @param minLng 最小经度（西南角）
     * @param maxLat 最大纬度（东北角）
     * @param maxLng 最大经度（东北角）
     * @return 视野范围内的记忆列表
     */
    @Query("SELECT m FROM Memory m WHERE m.latitude IS NOT NULL AND m.longitude IS NOT NULL " +
           "AND m.latitude BETWEEN :minLat AND :maxLat " +
           "AND m.longitude BETWEEN :minLng AND :maxLng " +
           "ORDER BY m.createdAt DESC")
    List<Memory> findWithinBounds(
            @Param("minLat") Double minLat,
            @Param("minLng") Double minLng,
            @Param("maxLat") Double maxLat,
            @Param("maxLng") Double maxLng);
}
