package com.allforland.orda.domain.mountain.service;

import com.allforland.orda.common.dto.PageResponse;
import com.allforland.orda.common.error.BusinessException;
import com.allforland.orda.common.error.ErrorCode;
import com.allforland.orda.common.geo.PointGeometry;
import com.allforland.orda.domain.mountain.dto.KeyPlaceItem;
import com.allforland.orda.domain.mountain.dto.KeyPlaceListResponse;
import com.allforland.orda.domain.mountain.dto.MountainDetailResponse;
import com.allforland.orda.domain.mountain.dto.MountainListItem;
import com.allforland.orda.domain.mountain.dto.MountainSearchRequest;
import com.allforland.orda.domain.mountain.dto.ServiceAreaRow;
import com.allforland.orda.domain.mountain.mapper.MountainMapper;
import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.node.ArrayNode;
import com.fasterxml.jackson.databind.node.ObjectNode;
import java.sql.SQLException;
import java.util.List;
import java.util.Locale;
import lombok.RequiredArgsConstructor;
import org.springframework.dao.DataAccessException;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

@Service
@RequiredArgsConstructor
public class MountainService {

    private final ObjectMapper objectMapper;
    private final MountainMapper mountainMapper;

    /*
     * 검색어 및 BBOX 조건에 따라 산 목록을 조회하고 페이지네이션 정보 반환
     *
     * @param request 산 검색어, BBOX 좌표 및 페이지네이션 조건
     * @return 산 목록과 페이지네시연 정보를 포함한 응답
     */
    public PageResponse<MountainListItem> getMountains(MountainSearchRequest request) {
        String keyword = request.getKeyword();
        if (keyword != null) {
            request.setKeyword(keyword.trim());
        }

        validateBbox(request);

        int page = request.getPage();
        int size = request.getSize();

        long offset = (long) page * size;

        List<MountainListItem> items = mountainMapper.findAll(request, size, offset);
        items.forEach(
                mountain ->
                        mountain.setGeometry(
                                point(mountain.getLongitude(), mountain.getLatitude())));
        long totalElements = mountainMapper.count(request);

        int totalPages = (int) ((totalElements + size - 1) / size);

        return new PageResponse<>(items, page, size, totalElements, totalPages);
    }

    /*
     * 산 ID를 기준으로 산 상세 정보를 조회
     *
     * @param mountainId 조회할 산 ID
     * @return 조회된 산의 상세 정보
     * @throws BusinessException 활성 산 정보가 존재하지 않는 경우
     */
    public MountainDetailResponse getMountain(Long mountainId) {

        MountainDetailResponse mountain = mountainMapper.findById(mountainId);

        if (mountain == null) {
            throw new BusinessException(ErrorCode.MOUNTAIN_NOT_FOUND);
        }

        mountain.setGeometry(point(mountain.getLongitude(), mountain.getLatitude()));
        return mountain;
    }

    /**
     * 산별 주요 지점을 출발·도착 공통 선택 목록으로 조회한다.
     *
     * @param mountainId 조회할 산 ID
     * @param placeType 장소 유형 코드. 생략하면 모든 유형을 조회한다.
     * @param keyword 장소 이름 검색어. 생략하면 이름 조건 없이 조회한다.
     * @return 경로 탐색 노드와 화면 표시 정보를 포함한 주요 지점 목록
     * @throws BusinessException 활성 산 정보가 존재하지 않는 경우
     */
    @Transactional(readOnly = true)
    public KeyPlaceListResponse getKeyPlaces(Long mountainId, String placeType, String keyword) {
        getMountain(mountainId);

        String normalizedPlaceType = normalizeOptional(placeType);
        if (normalizedPlaceType != null) {
            normalizedPlaceType = normalizedPlaceType.toUpperCase(Locale.ROOT);
        }

        List<KeyPlaceItem> items =
                mountainMapper.findKeyPlaces(
                        mountainId, normalizedPlaceType, normalizeOptional(keyword));
        items.forEach(item -> item.setGeometry(point(item.getLongitude(), item.getLatitude())));

        return new KeyPlaceListResponse(Long.toString(mountainId), List.copyOf(items));
    }

    private String normalizeOptional(String value) {
        if (value == null) {
            return null;
        }

        String normalized = value.trim();
        return normalized.isEmpty() ? null : normalized;
    }

    /*
     * 산별 서비스 가능 영역을 GeoJSON FeatureCollection 형식으로 조회
     *
     * @param mountainId 조회할 산 ID
     * @return 서비스 가능 영역 GeoJSON FeatureCollection
     * @throws BusinessException 활성 산 또는 서비스 가능 영역이 존재하지 않는 경우
     */
    public JsonNode getServiceAreaGeoJson(Long mountainId) {
        getMountain(mountainId);

        List<ServiceAreaRow> serviceAreas;

        try {
            serviceAreas = mountainMapper.findServiceAreas(mountainId);
        } catch (DataAccessException exception) {
            if (isServiceAreaTransformFailure(exception)) {
                throw new BusinessException(ErrorCode.SERVICE_AREA_UNAVAILABLE);
            }

            throw exception;
        }

        if (serviceAreas.isEmpty()) {
            throw new BusinessException(ErrorCode.SERVICE_AREA_NOT_FOUND);
        }

        ObjectNode featureCollection = objectMapper.createObjectNode();
        featureCollection.put("type", "FeatureCollection");

        ArrayNode features = featureCollection.putArray("features");

        for (ServiceAreaRow serviceArea : serviceAreas) {
            validateServiceAreaGeometry(serviceArea);

            try {
                ObjectNode feature = objectMapper.createObjectNode();

                feature.put("type", "Feature");
                feature.put("id", serviceArea.getAreaId());
                feature.set("geometry", objectMapper.readTree(serviceArea.getGeometryJson()));

                ObjectNode properties = feature.putObject("properties");
                properties.put("areaId", serviceArea.getAreaId());
                properties.put("areaName", serviceArea.getAreaName());
                properties.put("mountainId", serviceArea.getMountainId());
                properties.put("datasetId", serviceArea.getDatasetId());

                features.add(feature);
            } catch (JsonProcessingException e) {
                throw new IllegalStateException("서비스 가능 영역 GeoJSON 변환에 실패했습니다.", e);
            }
        }

        return featureCollection;
    }

    private void validateServiceAreaGeometry(ServiceAreaRow serviceArea) {
        if (!Integer.valueOf(5179).equals(serviceArea.getSourceSrid())
                || !"ST_MultiPolygon".equals(serviceArea.getGeometryType())
                || !Boolean.TRUE.equals(serviceArea.getGeometryValid())
                || !Boolean.FALSE.equals(serviceArea.getGeometryEmpty())
                || serviceArea.getGeometryJson() == null) {
            throw new BusinessException(ErrorCode.SERVICE_AREA_UNAVAILABLE);
        }
    }

    private PointGeometry point(Double longitude, Double latitude) {
        if (longitude == null && latitude == null) {
            return null;
        }
        if (longitude == null || latitude == null) {
            throw new BusinessException(ErrorCode.INTERNAL_SERVER_ERROR);
        }
        return new PointGeometry(longitude, latitude);
    }

    /*
     * BBOX 좌표의 입력 여부와 유효성을 검증
     *
     * BBOX는 최소 경도, 최소 위도, 최대 경도, 최대 위도 4개의 값으로 구성됨
     * 좌표를 모두 생략하면 공간 검색 조건 없이 조회하며,
     * 일부만 입력하거나 좌표 범위가 올바르지 않으면 400 오류 반환
     *
     * @param request BBOX 좌표가 포함된 산 검색 요청
     * @throws ResponseStatusException BBOX 좌표가 누락되거나 유효하지 않은 경우
     */
    private void validateBbox(MountainSearchRequest request) {
        Double minLng = request.getMinLng();
        Double minLat = request.getMinLat();
        Double maxLng = request.getMaxLng();
        Double maxLat = request.getMaxLat();

        int provided = 0;
        if (minLng != null) {
            provided++;
        }
        if (minLat != null) {
            provided++;
        }
        if (maxLng != null) {
            provided++;
        }
        if (maxLat != null) {
            provided++;
        }

        if (provided == 0) {
            return;
        }

        if (provided != 4) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "BBOX 좌표는 4개 모두 입력해야 합니다.");
        }

        if (!Double.isFinite(minLng)
                || !Double.isFinite(minLat)
                || !Double.isFinite(maxLng)
                || !Double.isFinite(maxLat)
                || minLng < -180
                || maxLng > 180
                || minLat < -90
                || maxLat > 90
                || minLng >= maxLng
                || minLat >= maxLat) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "유효하지 않은 BBOX 좌표입니다.");
        }
    }

    /*
     * 서비스 영역 좌표 변환 과정에서 발생한 PostGIS 오류인지 확인
     * 좌표 변환 오류가 아닌 연결 실패, SQL 문법 오류, 스키마 오류 등의 데이터베이스 예외는 서비스 영역 오류로 변환하지 않음
     *
     * @param exception 서비스 영역 조회 중 발생한 데이터 접근 예외
     * @return PostGIS 좌표 변환 오류면 {@code true}, 그렇지 않으면 {@code false}
     */
    private boolean isServiceAreaTransformFailure(DataAccessException exception) {
        for (Throwable cause = exception; cause != null; cause = cause.getCause()) {
            if (cause instanceof SQLException sql
                    && "XX000".equals(sql.getSQLState())
                    && sql.getMessage() != null
                    && sql.getMessage().contains("transform:")) {
                return true;
            }
        }

        return false;
    }
}
