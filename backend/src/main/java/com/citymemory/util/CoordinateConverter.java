package com.citymemory.util;

import com.fasterxml.jackson.annotation.JsonProperty;
import com.fasterxml.jackson.databind.ObjectMapper;
import lombok.Data;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestTemplate;
import org.springframework.web.util.UriComponentsBuilder;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.Duration;
import java.util.List;
import java.util.concurrent.TimeUnit;

/**
 * 百度地图坐标转换工具类
 * 支持 WGS-84 与 BD-09 坐标系之间的转换
 * 使用缓存避免重复调用 API
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class CoordinateConverter {

    private final RestTemplate restTemplate;
    private final ObjectMapper objectMapper;
    private final StringRedisTemplate redisTemplate;

    @Value("${baidu.map.ak}")
    private String baiduAk;

    @Value("${baidu.map.coord-convert-url:http://api.map.baidu.com/geoconv/v1/}")
    private String coordConvertUrl;

    // 缓存前缀
    private static final String CACHE_PREFIX_WGS84_TO_BD09 = "coord:wgs84:bd09:";
    private static final String CACHE_PREFIX_BD09_TO_WGS84 = "coord:bd09:wgs84:";
    // 缓存有效期：30天（减少百度地图 API 调用）
    private static final long CACHE_EXPIRE_DAYS = 30;

    // 坐标类型常量
    private static final int COORD_TYPE_WGS84 = 1;  // WGS-84
    private static final int COORD_TYPE_BD09 = 5;   // BD-09

    /**
     * 将 WGS-84 坐标转换为 BD-09 坐标（数据库 -> 前端）
     *
     * @param lng WGS-84 经度
     * @param lat WGS-84 纬度
     * @return BD-09 坐标 [lng, lat]，如果转换失败返回 null
     */
    public double[] wgs84ToBd09(Double lng, Double lat) {
        if (lng == null || lat == null) {
            return null;
        }
        return convert(lng, lat, COORD_TYPE_WGS84, COORD_TYPE_BD09, CACHE_PREFIX_WGS84_TO_BD09);
    }

    /**
     * 将 BD-09 坐标转换为 WGS-84 坐标（前端 -> 数据库）
     *
     * @param lng BD-09 经度
     * @param lat BD-09 纬度
     * @return WGS-84 坐标 [lng, lat]，如果转换失败返回 null
     */
    public double[] bd09ToWgs84(Double lng, Double lat) {
        if (lng == null || lat == null) {
            return null;
        }
        return convert(lng, lat, COORD_TYPE_BD09, COORD_TYPE_WGS84, CACHE_PREFIX_BD09_TO_WGS84);
    }

    /**
     * 将 BigDecimal 类型的 WGS-84 坐标转换为 BD-09
     *
     * @param lng WGS-84 经度
     * @param lat WGS-84 纬度
     * @return BD-09 坐标 [lng, lat]
     */
    public double[] wgs84ToBd09(BigDecimal lng, BigDecimal lat) {
        if (lng == null || lat == null) {
            return null;
        }
        return wgs84ToBd09(lng.doubleValue(), lat.doubleValue());
    }

    /**
     * 将 BD-09 坐标转换为 BigDecimal 类型的 WGS-84
     *
     * @param lng BD-09 经度
     * @param lat BD-09 纬度
     * @return WGS-84 坐标 [lng, lat]
     */
    public BigDecimal[] bd09ToWgs84BigDecimal(Double lng, Double lat) {
        double[] result = bd09ToWgs84(lng, lat);
        if (result == null) {
            return null;
        }
        return new BigDecimal[]{
                BigDecimal.valueOf(result[0]).setScale(8, RoundingMode.HALF_UP),
                BigDecimal.valueOf(result[1]).setScale(8, RoundingMode.HALF_UP)
        };
    }

    /**
     * 执行坐标转换
     *
     * @param lng        经度
     * @param lat        纬度
     * @param from       源坐标类型
     * @param to         目标坐标类型
     * @param cachePrefix 缓存前缀
     * @return 转换后的坐标 [lng, lat]
     */
    private double[] convert(double lng, double lat, int from, int to, String cachePrefix) {
        // 构建缓存 key
        String cacheKey = buildCacheKey(cachePrefix, lng, lat);

        // 先查缓存
        String cachedResult = redisTemplate.opsForValue().get(cacheKey);
        if (cachedResult != null) {
            log.debug("坐标转换缓存命中: {} -> {}", cacheKey, cachedResult);
            return parseCachedResult(cachedResult);
        }

        try {
            // 构建请求 URL
            String coords = String.format("%.6f,%.6f", lng, lat);
            String url = UriComponentsBuilder.fromHttpUrl(coordConvertUrl)
                    .queryParam("coords", coords)
                    .queryParam("from", from)
                    .queryParam("to", to)
                    .queryParam("ak", baiduAk)
                    .toUriString();

            log.debug("调用百度坐标转换 API: from={} to={} coords={}", from, to, coords);

            // 发送请求
            BaiduCoordResponse response = restTemplate.getForObject(url, BaiduCoordResponse.class);

            if (response == null || response.getStatus() != 0) {
                log.error("百度坐标转换失败: status={}, message={}",
                        response != null ? response.getStatus() : "null",
                        response != null ? response.getMsg() : "null");
                return null;
            }

            if (response.getResult() == null || response.getResult().isEmpty()) {
                log.error("百度坐标转换返回空结果");
                return null;
            }

            BaiduCoordResult result = response.getResult().get(0);
            double[] converted = new double[]{result.getX(), result.getY()};

            // 存入缓存（30天有效期，减少 API 调用）
            String cacheValue = String.format("%.6f,%.6f", converted[0], converted[1]);
            redisTemplate.opsForValue().set(cacheKey, cacheValue, CACHE_EXPIRE_DAYS, TimeUnit.DAYS);
            log.debug("坐标转换成功并缓存: {} -> {}", cacheKey, cacheValue);

            return converted;

        } catch (Exception e) {
            log.error("坐标转换异常", e);
            return null;
        }
    }

    /**
     * 构建缓存 key
     */
    private String buildCacheKey(String prefix, double lng, double lat) {
        // 保留6位小数作为缓存 key，平衡精度和缓存命中率
        return String.format("%s%.6f:%.6f", prefix, lng, lat);
    }

    /**
     * 解析缓存结果
     */
    private double[] parseCachedResult(String cachedResult) {
        String[] parts = cachedResult.split(",");
        if (parts.length != 2) {
            return null;
        }
        try {
            return new double[]{Double.parseDouble(parts[0]), Double.parseDouble(parts[1])};
        } catch (NumberFormatException e) {
            log.error("解析缓存结果失败: {}", cachedResult);
            return null;
        }
    }

    /**
     * 百度坐标转换 API 响应
     */
    @Data
    public static class BaiduCoordResponse {
        @JsonProperty("status")
        private int status;

        @JsonProperty("msg")
        private String msg;

        @JsonProperty("result")
        private List<BaiduCoordResult> result;
    }

    /**
     * 百度坐标转换结果
     */
    @Data
    public static class BaiduCoordResult {
        @JsonProperty("x")
        private double x;

        @JsonProperty("y")
        private double y;
    }
}