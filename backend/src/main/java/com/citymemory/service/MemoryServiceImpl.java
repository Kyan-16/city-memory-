package com.citymemory.service;

import com.citymemory.dto.request.CreateMemoryRequest;
import com.citymemory.dto.request.UpdateMemoryRequest;
import com.citymemory.dto.response.MemoryResponse;
import com.citymemory.dto.response.PageResponse;
import com.citymemory.dto.response.UserResponse;
import com.citymemory.entity.Memory;
import com.citymemory.entity.User;
import com.citymemory.exception.BusinessException;
import com.citymemory.repository.MemoryRepository;
import com.citymemory.repository.UserRepository;
import com.citymemory.util.CoordinateConverter;
import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Sort;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.Collections;
import java.util.List;
import java.util.stream.Collectors;

@Slf4j
@Service
@RequiredArgsConstructor
public class MemoryServiceImpl implements MemoryService {

    private final MemoryRepository memoryRepository;
    private final UserRepository userRepository;
    private final ObjectMapper objectMapper;
    private final AiSummaryService aiSummaryService;
    private final CoordinateConverter coordinateConverter;

    @Override
    public PageResponse<MemoryResponse> getMemories(Long currentUserId, int page, int size) {
        Page<Memory> memoryPage = memoryRepository.findByIsPublicTrue(
                PageRequest.of(page, size, Sort.by(Sort.Direction.DESC, "createdAt")));
        return toPageResponse(memoryPage, currentUserId);
    }

    @Override
    @Transactional
    public MemoryResponse getMemoryById(Long memoryId, Long currentUserId) {
        memoryRepository.incrementViewCount(memoryId);
        Memory memory = memoryRepository.findById(memoryId)
                .orElseThrow(() -> new BusinessException("记忆不存在", HttpStatus.NOT_FOUND));
        return toMemoryResponse(memory, currentUserId);
    }

    @Override
    @Transactional
    public MemoryResponse createMemory(Long userId, CreateMemoryRequest request) {
        User user = userRepository.findById(userId)
                .orElseThrow(() -> new BusinessException("用户不存在", HttpStatus.NOT_FOUND));

        // 调用 AI 服务生成摘要
        String summary = aiSummaryService.generateSummary(request.getContent());

        Memory memory = Memory.builder()
                .user(user)
                .title(request.getTitle())
                .content(request.getContent())
                .summary(summary)
                .locationName(request.getLocationName())
                .yearTag(request.getYearTag())
                .isPublic(request.getIsPublic() != null ? request.getIsPublic() : true)
                .build();

        // 将前端传来的 BD-09 坐标转换为 WGS-84 存入数据库
        if (request.getLatitude() != null && request.getLongitude() != null) {
            BigDecimal[] wgs84Coords = coordinateConverter.bd09ToWgs84BigDecimal(
                    request.getLongitude(), request.getLatitude());
            if (wgs84Coords != null) {
                memory.setLongitude(wgs84Coords[0]);
                memory.setLatitude(wgs84Coords[1]);
                log.debug("坐标转换: BD09[{}, {}] -> WGS84[{}, {}]",
                        request.getLongitude(), request.getLatitude(),
                        wgs84Coords[0], wgs84Coords[1]);
            } else {
                // 转换失败时，直接存储原始坐标（兼容处理）
                memory.setLongitude(BigDecimal.valueOf(request.getLongitude()));
                memory.setLatitude(BigDecimal.valueOf(request.getLatitude()));
                log.warn("坐标转换失败，使用原始坐标: [{}, {}]", request.getLongitude(), request.getLatitude());
            }
        }

        if (request.getImages() != null && !request.getImages().isEmpty()) {
            try {
                memory.setImages(objectMapper.writeValueAsString(request.getImages()));
            } catch (JsonProcessingException e) {
                throw new BusinessException("图片数据处理失败");
            }
        }

        memory = memoryRepository.save(memory);
        return toMemoryResponse(memory, userId);
    }

    @Override
    @Transactional
    public MemoryResponse updateMemory(Long memoryId, Long userId, UpdateMemoryRequest request) {
        Memory memory = memoryRepository.findById(memoryId)
                .orElseThrow(() -> new BusinessException("记忆不存在", HttpStatus.NOT_FOUND));

        if (!memory.getUser().getId().equals(userId)) {
            throw new BusinessException("无权修改此记忆", HttpStatus.FORBIDDEN);
        }

        // 更新字段
        memory.setTitle(request.getTitle());
        memory.setContent(request.getContent());
        memory.setLocationName(request.getLocationName());
        memory.setYearTag(request.getYearTag());
        if (request.getIsPublic() != null) {
            memory.setIsPublic(request.getIsPublic());
        }

        // 将前端传来的 BD-09 坐标转换为 WGS-84 存入数据库
        if (request.getLatitude() != null && request.getLongitude() != null) {
            BigDecimal[] wgs84Coords = coordinateConverter.bd09ToWgs84BigDecimal(
                    request.getLongitude(), request.getLatitude());
            if (wgs84Coords != null) {
                memory.setLongitude(wgs84Coords[0]);
                memory.setLatitude(wgs84Coords[1]);
                log.debug("坐标转换: BD09[{}, {}] -> WGS84[{}, {}]",
                        request.getLongitude(), request.getLatitude(),
                        wgs84Coords[0], wgs84Coords[1]);
            } else {
                memory.setLongitude(BigDecimal.valueOf(request.getLongitude()));
                memory.setLatitude(BigDecimal.valueOf(request.getLatitude()));
                log.warn("坐标转换失败，使用原始坐标: [{}, {}]", request.getLongitude(), request.getLatitude());
            }
        }

        if (request.getImages() != null && !request.getImages().isEmpty()) {
            try {
                memory.setImages(objectMapper.writeValueAsString(request.getImages()));
            } catch (JsonProcessingException e) {
                throw new BusinessException("图片数据处理失败");
            }
        }

        memory = memoryRepository.save(memory);
        return toMemoryResponse(memory, userId);
    }

    @Override
    @Transactional
    public void deleteMemory(Long memoryId, Long userId) {
        Memory memory = memoryRepository.findById(memoryId)
                .orElseThrow(() -> new BusinessException("记忆不存在", HttpStatus.NOT_FOUND));

        if (!memory.getUser().getId().equals(userId)) {
            throw new BusinessException("无权删除此记忆", HttpStatus.FORBIDDEN);
        }

        memoryRepository.delete(memory);
    }

    @Override
    public PageResponse<MemoryResponse> getMemoriesByYear(Long userId, Integer yearTag, int page, int size) {
        Page<Memory> memoryPage = memoryRepository.findByYearTag(yearTag,
                PageRequest.of(page, size, Sort.by(Sort.Direction.DESC, "createdAt")));
        return toPageResponse(memoryPage, userId);
    }

    @Override
    public PageResponse<MemoryResponse> getMemoriesByUserId(Long userId, int page, int size) {
        Page<Memory> memoryPage = memoryRepository.findByUserId(userId,
                PageRequest.of(page, size, Sort.by(Sort.Direction.DESC, "createdAt")));
        return toPageResponse(memoryPage, userId);
    }

    @Override
    public List<MemoryResponse> getNearbyMemories(Double latitude, Double longitude, Double radius, Long currentUserId) {
        // 将前端传来的 BD-09 坐标转换为 WGS-84，用于数据库查询
        Double wgs84Lat = latitude;
        Double wgs84Lng = longitude;
        if (latitude != null && longitude != null) {
            double[] wgs84Coords = coordinateConverter.bd09ToWgs84(longitude, latitude);
            if (wgs84Coords != null) {
                wgs84Lng = wgs84Coords[0];
                wgs84Lat = wgs84Coords[1];
                log.debug("附近查询坐标转换: BD09[{}, {}] -> WGS84[{}, {}]",
                        longitude, latitude, wgs84Lng, wgs84Lat);
            }
        }

        List<Memory> memories = memoryRepository.findNearbyMemories(wgs84Lat, wgs84Lng, radius);
        return memories.stream()
                .filter(m -> m.getIsPublic() || (currentUserId != null && m.getUser().getId().equals(currentUserId)))
                .map(m -> toMemoryResponse(m, currentUserId))
                .collect(Collectors.toList());
    }

    @Override
    public List<MemoryResponse> getMemoriesInBounds(
            Double minLat, Double minLng, Double maxLat, Double maxLng, Long currentUserId) {
        
        // 将前端传来的 BD-09 坐标转换为 WGS-84，用于数据库查询
        Double wgs84MinLat = minLat;
        Double wgs84MinLng = minLng;
        Double wgs84MaxLat = maxLat;
        Double wgs84MaxLng = maxLng;
        
        // 转换西南角坐标
        if (minLat != null && minLng != null) {
            double[] wgs84Coords = coordinateConverter.bd09ToWgs84(minLng, minLat);
            if (wgs84Coords != null) {
                wgs84MinLng = wgs84Coords[0];
                wgs84MinLat = wgs84Coords[1];
            }
        }
        
        // 转换东北角坐标
        if (maxLat != null && maxLng != null) {
            double[] wgs84Coords = coordinateConverter.bd09ToWgs84(maxLng, maxLat);
            if (wgs84Coords != null) {
                wgs84MaxLng = wgs84Coords[0];
                wgs84MaxLat = wgs84Coords[1];
            }
        }
        
        log.debug("视野范围坐标转换: BD09[{}, {}, {}, {}] -> WGS84[{}, {}, {}, {}]",
                minLat, minLng, maxLat, maxLng, wgs84MinLat, wgs84MinLng, wgs84MaxLat, wgs84MaxLng);
        
        // 查询视野范围内的记忆（使用缓存后的坐标）
        List<Memory> memories = memoryRepository.findWithinBounds(
                wgs84MinLat, wgs84MinLng, wgs84MaxLat, wgs84MaxLng);
        
        return memories.stream()
                .filter(m -> m.getIsPublic() || (currentUserId != null && m.getUser().getId().equals(currentUserId)))
                .map(m -> toMemoryResponse(m, currentUserId))
                .collect(Collectors.toList());
    }

    private PageResponse<MemoryResponse> toPageResponse(Page<Memory> page, Long currentUserId) {
        List<MemoryResponse> content = page.getContent().stream()
                .map(m -> toMemoryResponse(m, currentUserId))
                .toList();

        return PageResponse.<MemoryResponse>builder()
                .content(content)
                .page(page.getNumber())
                .size(page.getSize())
                .totalElements(page.getTotalElements())
                .totalPages(page.getTotalPages())
                .first(page.isFirst())
                .last(page.isLast())
                .build();
    }

    private MemoryResponse toMemoryResponse(Memory memory, Long currentUserId) {
        User user = memory.getUser();
        UserResponse userResponse = null;
        if (user != null) {
            userResponse = UserResponse.builder()
                    .id(user.getId())
                    .username(user.getUsername())
                    .avatarUrl(user.getAvatarUrl())
                    .build();
        }

        List<String> images = Collections.emptyList();
        if (memory.getImages() != null) {
            try {
                images = objectMapper.readValue(memory.getImages(), new TypeReference<List<String>>() {});
            } catch (JsonProcessingException e) {
                images = Collections.emptyList();
            }
        }

        // 将数据库的 WGS-84 坐标转换为 BD-09 返回给前端
        Double bd09Lat = null;
        Double bd09Lng = null;
        if (memory.getLatitude() != null && memory.getLongitude() != null) {
            double[] bd09Coords = coordinateConverter.wgs84ToBd09(
                    memory.getLongitude().doubleValue(), memory.getLatitude().doubleValue());
            if (bd09Coords != null) {
                bd09Lng = bd09Coords[0];
                bd09Lat = bd09Coords[1];
            } else {
                // 转换失败时使用原始坐标
                bd09Lat = memory.getLatitude().doubleValue();
                bd09Lng = memory.getLongitude().doubleValue();
            }
        }

        return MemoryResponse.builder()
                .id(memory.getId())
                .user(userResponse)
                .title(memory.getTitle())
                .content(memory.getContent())
                .summary(memory.getSummary())
                .locationName(memory.getLocationName())
                .latitude(bd09Lat)
                .longitude(bd09Lng)
                .images(images)
                .yearTag(memory.getYearTag())
                .isPublic(memory.getIsPublic())
                .viewCount(memory.getViewCount())
                .likeCount(memory.getLikeCount())
                .commentCount(memory.getCommentCount())
                .createdAt(memory.getCreatedAt())
                .build();
    }
}
