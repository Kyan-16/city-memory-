package com.citymemory.service;

import com.citymemory.dto.response.PageResponse;
import com.citymemory.entity.Like;
import com.citymemory.entity.Memory;
import com.citymemory.entity.User;
import com.citymemory.exception.BusinessException;
import com.citymemory.repository.LikeRepository;
import com.citymemory.repository.MemoryRepository;
import com.citymemory.repository.UserRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.stream.Collectors;

@Service
@RequiredArgsConstructor
public class LikeServiceImpl implements LikeService {

    private final LikeRepository likeRepository;
    private final MemoryRepository memoryRepository;
    private final UserRepository userRepository;

    @Override
    @Transactional
    public void likeMemory(Long userId, Long memoryId) {
        User user = userRepository.findById(userId)
                .orElseThrow(() -> new BusinessException("用户不存在", HttpStatus.NOT_FOUND));
        
        Memory memory = memoryRepository.findById(memoryId)
                .orElseThrow(() -> new BusinessException("记忆不存在", HttpStatus.NOT_FOUND));

        if (likeRepository.existsByUserIdAndMemoryId(userId, memoryId)) {
            throw new BusinessException("已经点赞过了", HttpStatus.CONFLICT);
        }

        Like like = Like.builder()
                .user(user)
                .memory(memory)
                .build();

        likeRepository.save(like);
        memoryRepository.incrementLikeCount(memoryId);
    }

    @Override
    @Transactional
    public void unlikeMemory(Long userId, Long memoryId) {
        if (!memoryRepository.existsById(memoryId)) {
            throw new BusinessException("记忆不存在", HttpStatus.NOT_FOUND);
        }

        Like like = likeRepository.findByUserIdAndMemoryId(userId, memoryId)
                .orElseThrow(() -> new BusinessException("尚未点赞", HttpStatus.BAD_REQUEST));

        likeRepository.delete(like);
        memoryRepository.decrementLikeCount(memoryId);
    }

    @Override
    public boolean checkLiked(Long userId, Long memoryId) {
        return likeRepository.existsByUserIdAndMemoryId(userId, memoryId);
    }

    @Override
    public PageResponse<Memory> getUserLikes(Long userId, int page, int size) {
        Pageable pageable = PageRequest.of(page, size);
        Page<Like> likePage = likeRepository.findByUserIdOrderByCreatedAtDesc(userId, pageable);
        
        List<Memory> memories = likePage.getContent().stream()
                .map(Like::getMemory)
                .collect(Collectors.toList());
        
        return PageResponse.of(memories, likePage.getNumber(), likePage.getSize(), 
                likePage.getTotalElements(), likePage.getTotalPages());
    }

    @Override
    public long countUserLikes(Long userId) {
        return likeRepository.countByUserId(userId);
    }
}
