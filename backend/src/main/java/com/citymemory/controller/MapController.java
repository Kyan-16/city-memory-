package com.citymemory.controller;

import com.citymemory.dto.response.ApiResponse;
import com.citymemory.util.CoordinateConverter;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.data.redis.core.RedisTemplate;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.client.RestTemplate;
import org.springframework.web.util.UriComponentsBuilder;

import java.util.HashMap;
import java.util.Map;
import java.util.concurrent.TimeUnit;

@Slf4j
@RestController
@RequestMapping("/api/map")
@RequiredArgsConstructor
public class MapController {

    @Value("${baidu.map.ak:}")
    private String baiduMapAk;

    private final ObjectMapper objectMapper = new ObjectMapper();
    private final RedisTemplate<String, Object> redisTemplate;
    private final CoordinateConverter coordinateConverter;

    private static final String GEOCODE_CACHE_PREFIX = "map:geocode:";
    private static final String REVERSE_GEOCODE_CACHE_PREFIX = "map:reverse-geocode:";
    private static final long CACHE_EXPIRE_HOURS = 24;

    private RestTemplate restTemplate;

    @jakarta.annotation.PostConstruct
    public void init() {
        this.restTemplate = new RestTemplate();
    }

    @GetMapping("/geocode")
    public ResponseEntity<ApiResponse<Map<String, Object>>> geocode(
            @RequestParam String address) {
        
        if (address == null || address.trim().isEmpty()) {
            return ResponseEntity.badRequest()
                    .body(ApiResponse.error(400, "地址不能为空"));
        }

        String cacheKey = GEOCODE_CACHE_PREFIX + address.trim();
        @SuppressWarnings("unchecked")
        Map<String, Object> cachedResult = (Map<String, Object>) redisTemplate.opsForValue().get(cacheKey);
        
        if (cachedResult != null) {
            log.info("地理编码缓存命中: {}", address);
            return ResponseEntity.ok(ApiResponse.success("缓存命中", cachedResult));
        }

        try {
            String url = UriComponentsBuilder
                    .fromHttpUrl("https://api.map.baidu.com/geocoding/v3/")
                    .queryParam("address", address.trim())
                    .queryParam("output", "json")
                    .queryParam("ak", baiduMapAk)
                    .queryParam("coordtype", "bd09ll")
                    .build()
                    .toUriString();

            log.info("调用百度地图地理编码 API: {}", address);
            String response = restTemplate.getForObject(url, String.class);
            
            if (response == null) {
                return ResponseEntity.ok(ApiResponse.error(500, "地理编码服务无响应"));
            }

            JsonNode jsonNode = objectMapper.readTree(response);
            
            int status = jsonNode.path("status").asInt();
            if (status != 0) {
                String msg = jsonNode.path("msg").asText("未知错误");
                log.warn("百度地图地理编码失败: status={}, msg={}", status, msg);
                return ResponseEntity.ok(ApiResponse.error(500, "地理编码失败: " + msg));
            }

            JsonNode location = jsonNode.path("result").path("location");
            double lat = location.path("lat").asDouble();
            double lng = location.path("lng").asDouble();
            
            int precise = jsonNode.path("result").path("precise").asInt();
            int confidence = jsonNode.path("result").path("confidence").asInt();
            String level = jsonNode.path("result").path("level").asText();

            Map<String, Object> result = new HashMap<>();
            result.put("lat", lat);
            result.put("lng", lng);
            result.put("address", address.trim());
            result.put("precise", precise);
            result.put("confidence", confidence);
            result.put("level", level);

            redisTemplate.opsForValue().set(cacheKey, result, CACHE_EXPIRE_HOURS, TimeUnit.HOURS);
            log.info("地理编码成功: {} -> ({}, {})", address, lat, lng);

            return ResponseEntity.ok(ApiResponse.success("地理编码成功", result));

        } catch (Exception e) {
            log.error("地理编码异常", e);
            return ResponseEntity.ok(ApiResponse.error(500, "地理编码服务异常: " + e.getMessage()));
        }
    }

    @GetMapping("/reverse-geocode")
    public ResponseEntity<ApiResponse<Map<String, Object>>> reverseGeocode(
            @RequestParam Double lat,
            @RequestParam Double lng) {
        
        if (lat == null || lng == null) {
            return ResponseEntity.badRequest()
                    .body(ApiResponse.error(400, "经纬度不能为空"));
        }

        String cacheKey = GEOCODE_CACHE_PREFIX + lat + "," + lng;
        @SuppressWarnings("unchecked")
        Map<String, Object> cachedResult = (Map<String, Object>) redisTemplate.opsForValue().get(cacheKey);
        
        if (cachedResult != null) {
            log.info("逆地理编码缓存命中: {}, {}", lat, lng);
            return ResponseEntity.ok(ApiResponse.success("缓存命中", cachedResult));
        }

        try {
            String url = UriComponentsBuilder
                    .fromHttpUrl("https://api.map.baidu.com/reverse_geocoding/v3/")
                    .queryParam("location", lat + "," + lng)
                    .queryParam("output", "json")
                    .queryParam("ak", baiduMapAk)
                    .queryParam("coordtype", "bd09ll")
                    .queryParam("extensions_poi", "1")
                    .build()
                    .toUriString();

            log.info("调用百度地图逆地理编码 API: {}, {}", lat, lng);
            String response = restTemplate.getForObject(url, String.class);
            
            if (response == null) {
                return ResponseEntity.ok(ApiResponse.error(500, "逆地理编码服务无响应"));
            }

            JsonNode jsonNode = objectMapper.readTree(response);
            
            int status = jsonNode.path("status").asInt();
            if (status != 0) {
                String msg = jsonNode.path("msg").asText("未知错误");
                log.warn("百度地图逆地理编码失败: status={}, msg={}", status, msg);
                return ResponseEntity.ok(ApiResponse.error(500, "逆地理编码失败: " + msg));
            }

            JsonNode resultNode = jsonNode.path("result");
            String formattedAddress = resultNode.path("formatted_address").asText();
            String sematicDescription = resultNode.path("sematic_description").asText();
            
            JsonNode addressComponent = resultNode.path("addressComponent");
            String province = addressComponent.path("province").asText();
            String city = addressComponent.path("city").asText();
            String district = addressComponent.path("district").asText();
            String street = addressComponent.path("street").asText();
            String streetNumber = addressComponent.path("street_number").asText();

            Map<String, Object> result = new HashMap<>();
            result.put("lat", lat);
            result.put("lng", lng);
            result.put("formattedAddress", formattedAddress);
            result.put("sematicDescription", sematicDescription);
            result.put("province", province);
            result.put("city", city);
            result.put("district", district);
            result.put("street", street);
            result.put("streetNumber", streetNumber);

            redisTemplate.opsForValue().set(cacheKey, result, CACHE_EXPIRE_HOURS, TimeUnit.HOURS);
            log.info("逆地理编码成功: ({}, {}) -> {}", lat, lng, formattedAddress);

            return ResponseEntity.ok(ApiResponse.success("逆地理编码成功", result));

        } catch (Exception e) {
            log.error("逆地理编码异常", e);
            return ResponseEntity.ok(ApiResponse.error(500, "逆地理编码服务异常: " + e.getMessage()));
        }
    }

    @GetMapping("/clear-cache")
    public ResponseEntity<ApiResponse<String>> clearCache(
            @RequestParam(required = false) String address) {
        
        try {
            if (address != null && !address.trim().isEmpty()) {
                String cacheKey = GEOCODE_CACHE_PREFIX + address.trim();
                redisTemplate.delete(cacheKey);
                log.info("清除地理编码缓存: {}", address);
                return ResponseEntity.ok(ApiResponse.success("缓存已清除", address));
            } else {
                var keys = redisTemplate.keys(GEOCODE_CACHE_PREFIX + "*");
                if (keys != null && !keys.isEmpty()) {
                    redisTemplate.delete(keys);
                    log.info("清除所有地理编码缓存，共 {} 条", keys.size());
                    return ResponseEntity.ok(ApiResponse.success("所有缓存已清除", 
                            "共清除 " + keys.size() + " 条缓存"));
                }
                return ResponseEntity.ok(ApiResponse.success("无缓存需要清除", null));
            }
        } catch (Exception e) {
            log.error("清除缓存异常", e);
            return ResponseEntity.ok(ApiResponse.error(500, "清除缓存失败: " + e.getMessage()));
        }
    }

    @GetMapping("/coord/convert")
    public ResponseEntity<ApiResponse<Map<String, Object>>> convertCoord(
            @RequestParam Double lat,
            @RequestParam Double lng) {

        if (lat == null || lng == null) {
            return ResponseEntity.badRequest()
                    .body(ApiResponse.error(400, "经纬度不能为空"));
        }

        try {
            double[] bd09Coord = coordinateConverter.wgs84ToBd09(lng, lat);
            
            if (bd09Coord == null) {
                log.warn("坐标转换失败: {}, {}", lat, lng);
                return ResponseEntity.ok(ApiResponse.error(500, "坐标转换失败"));
            }

            double convertedLng = bd09Coord[0];
            double convertedLat = bd09Coord[1];

            Map<String, Object> result = new HashMap<>();
            result.put("lat", convertedLat);
            result.put("lng", convertedLng);
            result.put("originalLat", lat);
            result.put("originalLng", lng);

            log.info("坐标转换成功（本地算法）: ({}, {}) -> ({}, {})", lat, lng, convertedLat, convertedLng);
            return ResponseEntity.ok(ApiResponse.success("坐标转换成功", result));

        } catch (Exception e) {
            log.error("坐标转换异常", e);
            return ResponseEntity.ok(ApiResponse.error(500, "坐标转换服务异常: " + e.getMessage()));
        }
    }

    @GetMapping("/reverse-geocode/wgs84")
    public ResponseEntity<ApiResponse<Map<String, Object>>> reverseGeocodeFromWgs84(
            @RequestParam Double lat,
            @RequestParam Double lng) {

        if (lat == null || lng == null) {
            return ResponseEntity.badRequest()
                    .body(ApiResponse.error(400, "经纬度不能为空"));
        }

        String cacheKey = REVERSE_GEOCODE_CACHE_PREFIX + "wgs84:" + lat + "," + lng;
        @SuppressWarnings("unchecked")
        Map<String, Object> cachedResult = (Map<String, Object>) redisTemplate.opsForValue().get(cacheKey);

        if (cachedResult != null) {
            log.info("WGS-84 逆地理编码缓存命中: {}, {}", lat, lng);
            return ResponseEntity.ok(ApiResponse.success("缓存命中", cachedResult));
        }

        try {
            double[] bd09Coord = coordinateConverter.wgs84ToBd09(lng, lat);
            if (bd09Coord == null) {
                log.warn("坐标转换失败: {}, {}", lat, lng);
                return ResponseEntity.ok(ApiResponse.error(500, "坐标转换失败"));
            }

            double bd09Lng = bd09Coord[0];
            double bd09Lat = bd09Coord[1];
            log.info("坐标转换成功: ({}, {}) -> ({}, {})", lat, lng, bd09Lat, bd09Lng);

            String url = UriComponentsBuilder
                    .fromHttpUrl("https://api.map.baidu.com/reverse_geocoding/v3/")
                    .queryParam("location", bd09Lat + "," + bd09Lng)
                    .queryParam("output", "json")
                    .queryParam("ak", baiduMapAk)
                    .queryParam("coordtype", "bd09ll")
                    .queryParam("extensions_poi", "1")
                    .queryParam("batch_field_extensions", "1")
                    .build()
                    .toUriString();

            log.info("调用百度地图逆地理编码 API: {}, {}", bd09Lat, bd09Lng);
            String response = restTemplate.getForObject(url, String.class);

            if (response == null) {
                return ResponseEntity.ok(ApiResponse.error(500, "逆地理编码服务无响应"));
            }

            JsonNode jsonNode = objectMapper.readTree(response);

            int status = jsonNode.path("status").asInt();
            if (status != 0) {
                String msg = jsonNode.path("msg").asText("未知错误");
                log.warn("百度地图逆地理编码失败: status={}, msg={}", status, msg);
                return ResponseEntity.ok(ApiResponse.error(500, "逆地理编码失败: " + msg));
            }

            JsonNode resultNode = jsonNode.path("result");
            String formattedAddress = resultNode.path("formatted_address").asText();
            String sematicDescription = resultNode.path("sematic_description").asText();

            JsonNode addressComponent = resultNode.path("addressComponent");
            String province = addressComponent.path("province").asText();
            String city = addressComponent.path("city").asText();
            String district = addressComponent.path("district").asText();
            String street = addressComponent.path("street").asText();
            String streetNumber = addressComponent.path("street_number").asText();

            Map<String, Object> result = new HashMap<>();
            result.put("address", formattedAddress);
            result.put("sematicDescription", sematicDescription);
            result.put("province", province);
            result.put("city", city);
            result.put("district", district);
            result.put("street", street);
            result.put("streetNumber", streetNumber);
            result.put("lat", lat);
            result.put("lng", lng);
            result.put("bd09Lat", bd09Lat);
            result.put("bd09Lng", bd09Lng);

            redisTemplate.opsForValue().set(cacheKey, result, CACHE_EXPIRE_HOURS, TimeUnit.HOURS);
            log.info("WGS-84 逆地理编码成功: ({}, {}) -> {}", lat, lng, formattedAddress);

            return ResponseEntity.ok(ApiResponse.success("逆地理编码成功", result));

        } catch (Exception e) {
            log.error("WGS-84 逆地理编码异常", e);
            return ResponseEntity.ok(ApiResponse.error(500, "逆地理编码服务异常: " + e.getMessage()));
        }
    }
}
