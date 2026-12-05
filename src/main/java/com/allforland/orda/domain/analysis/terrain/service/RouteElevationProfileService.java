package com.allforland.orda.domain.analysis.terrain.service;

import com.allforland.orda.common.error.BusinessException;
import com.allforland.orda.common.error.ErrorCode;
import com.allforland.orda.common.geo.LineStringGeometry;
import com.allforland.orda.domain.analysis.dem.mapper.DemAssetMapper;
import com.allforland.orda.domain.analysis.dem.vo.DemAssetRow;
import com.allforland.orda.domain.analysis.terrain.dto.RouteElevationProfileRequest;
import com.allforland.orda.domain.analysis.terrain.dto.RouteElevationProfileResponse;
import com.allforland.orda.domain.analysis.terrain.mapper.CourseAnalysisMapper;
import com.allforland.orda.domain.analysis.terrain.mapper.RouteElevationMapper;
import com.allforland.orda.domain.analysis.terrain.vo.CourseSamplePoint;
import com.allforland.orda.domain.analysis.terrain.vo.ElevationProfileCalculation;
import com.allforland.orda.domain.analysis.terrain.vo.RouteElevationGeometryRow;
import com.allforland.orda.domain.auth.service.AuthService;
import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import java.math.BigDecimal;
import java.sql.SQLException;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.dao.DataAccessException;
import org.springframework.stereotype.Service;

/** 저장 전 경로 형상의 고도를 계산하며 코스나 분석 결과를 저장하지 않는다. */
@Service
@RequiredArgsConstructor
public class RouteElevationProfileService {

    private final AuthService authService;
    private final ObjectMapper objectMapper;
    private final RouteElevationMapper routeElevationMapper;
    private final CourseAnalysisMapper courseAnalysisMapper;
    private final DemAssetMapper demAssetMapper;
    private final CourseSampleDistanceGenerator distanceGenerator;
    private final ElevationProfileCalculator calculator;

    /** 입력 형상을 검증하고 거리순 고도 샘플과 통계를 반환한다. */
    public RouteElevationProfileResponse calculate(RouteElevationProfileRequest request) {
        authService.requireCurrentUser();

        if (request == null) {
            throw new BusinessException(ErrorCode.INVALID_REQUEST);
        }

        long mountainId = positiveId(request.mountainId());
        long demId = positiveId(request.demId());
        BigDecimal interval = distanceGenerator.normalizeInterval(request.sampleIntervalM());
        String geometryJson = serializeGeometry(request.geometry());

        if (!routeElevationMapper.activeMountainExists(mountainId)) {
            throw new BusinessException(ErrorCode.MOUNTAIN_NOT_FOUND);
        }

        DemAssetRow dem = requireDem(demId);
        RouteElevationGeometryRow geometry = prepareGeometry(mountainId, geometryJson);

        double lengthM = geometry.actualLengthM();
        List<Double> distances = distanceGenerator.generate(lengthM, interval);
        List<CourseSamplePoint> points =
                courseAnalysisMapper.generateSamplePoints(geometry.geometryHex(), distances);

        validateSamplePoints(points, distances);

        ElevationProfileCalculation result = calculator.calculate(points, demId);

        List<RouteElevationProfileResponse.Sample> samples =
                result.samples().stream()
                        .map(
                                sample ->
                                        new RouteElevationProfileResponse.Sample(
                                                sample.seqNo(),
                                                sample.distanceM(),
                                                sample.elevationM()))
                        .toList();

        int missingCount =
                (int)
                        result.samples().stream()
                                .filter(sample -> sample.elevationM() == null)
                                .count();

        RouteElevationProfileResponse.Summary summary =
                new RouteElevationProfileResponse.Summary(
                        result.ascentM(),
                        result.descentM(),
                        result.maxElevationM(),
                        result.minElevationM(),
                        samples.size(),
                        missingCount);

        return new RouteElevationProfileResponse(
                Long.toString(mountainId),
                Long.toString(demId),
                dem.demName(),
                dem.resolutionM(),
                interval,
                lengthM,
                summary,
                samples);
    }

    /** JSON 문자열 식별자를 양의 bigint 범위로 확인한다. */
    private long positiveId(String value) {
        if (value == null || !value.matches("[1-9]\\d{0,18}")) {
            throw new BusinessException(ErrorCode.INVALID_REQUEST);
        }

        try {
            return Long.parseLong(value);
        } catch (NumberFormatException exception) {
            throw new BusinessException(ErrorCode.INVALID_REQUEST);
        }
    }

    /** 기존 GeoJSON 표현을 사용하며 좌표의 순서나 정밀도를 바꾸지 않는다. */
    private String serializeGeometry(LineStringGeometry geometry) {
        validateGeometry(geometry);

        try {
            return objectMapper.writeValueAsString(geometry);
        } catch (JsonProcessingException exception) {
            throw new IllegalStateException("Cannot serialize route elevation geometry", exception);
        }
    }

    /** LineString의 좌표 형식·범위와 비퇴화 여부를 확인한다. */
    private void validateGeometry(LineStringGeometry geometry) {
        if (geometry == null
                || !"LineString".equals(geometry.type())
                || geometry.coordinates() == null
                || geometry.coordinates().size() < 2) {
            throw new BusinessException(ErrorCode.INVALID_COURSE_GEOMETRY);
        }

        Double firstLongitude = null;
        Double firstLatitude = null;
        boolean distinct = false;

        for (List<Double> point : geometry.coordinates()) {
            if (point == null
                    || point.size() != 2
                    || point.get(0) == null
                    || point.get(1) == null) {
                throw new BusinessException(ErrorCode.INVALID_COURSE_GEOMETRY);
            }

            double longitude = point.get(0);
            double latitude = point.get(1);

            if (!Double.isFinite(longitude)
                    || !Double.isFinite(latitude)
                    || longitude < -180
                    || longitude > 180
                    || latitude < -90
                    || latitude > 90) {
                throw new BusinessException(ErrorCode.INVALID_COURSE_GEOMETRY);
            }

            if (firstLongitude == null) {
                firstLongitude = longitude;
                firstLatitude = latitude;
            } else if (firstLongitude != longitude || firstLatitude != latitude) {
                distinct = true;
            }
        }

        if (!distinct) {
            throw new BusinessException(ErrorCode.INVALID_COURSE_GEOMETRY);
        }
    }

    /** 응답에 필요한 DEM 메타데이터를 확인한다. 파일과 내부 CRS는 기존 계산기가 검증한다. */
    private DemAssetRow requireDem(long demId) {
        DemAssetRow dem = demAssetMapper.findById(demId);

        if (dem == null) {
            throw new BusinessException(ErrorCode.DEM_NOT_FOUND);
        }

        if (!"Y".equals(dem.useYn())
                || (!"RAW".equals(dem.prepStatusCode()) && !"READY".equals(dem.prepStatusCode()))) {
            throw new BusinessException(ErrorCode.DEM_UNAVAILABLE);
        }

        if (dem.demName() == null
                || dem.demName().isBlank()
                || dem.resolutionM() == null
                || dem.resolutionM().signum() <= 0) {
            throw new BusinessException(ErrorCode.DEM_METADATA_INVALID);
        }

        return dem;
    }

    /** 실제 길이와 활성 서비스 영역 포함 여부를 확인한다. */
    private RouteElevationGeometryRow prepareGeometry(long mountainId, String geometryJson) {
        RouteElevationGeometryRow geometry;

        try {
            geometry = routeElevationMapper.prepareGeometry(mountainId, geometryJson);
        } catch (DataAccessException exception) {
            if (isInputProjectionFailure(exception)) {
                throw new BusinessException(ErrorCode.INVALID_COURSE_GEOMETRY);
            }
            throw exception;
        }

        if (geometry == null) {
            throw new BusinessException(ErrorCode.INTERNAL_SERVER_ERROR);
        }

        if (!Boolean.TRUE.equals(geometry.areaAvailable())) {
            throw new BusinessException(ErrorCode.SERVICE_AREA_UNAVAILABLE);
        }

        if (!Boolean.TRUE.equals(geometry.valid())
                || geometry.geometryHex() == null
                || geometry.geometryHex().isBlank()
                || geometry.actualLengthM() == null
                || !Double.isFinite(geometry.actualLengthM())
                || geometry.actualLengthM() <= 0) {
            throw new BusinessException(ErrorCode.INVALID_COURSE_GEOMETRY);
        }

        if (!Boolean.TRUE.equals(geometry.covered())) {
            throw new BusinessException(ErrorCode.COURSE_OUTSIDE_SERVICE_AREA);
        }

        return geometry;
    }

    /** 사용자 좌표의 투영 오류만 입력 오류로 처리한다. */
    private boolean isInputProjectionFailure(DataAccessException exception) {
        for (Throwable cause = exception; cause != null; cause = cause.getCause()) {
            if (cause instanceof SQLException sql && "XX000".equals(sql.getSQLState())) {
                String message = sql.getMessage();

                if (message != null
                        && message.contains("transform:")
                        && (message.contains("(2049)") || message.contains("(2050)"))) {
                    return true;
                }
            }
        }

        return false;
    }

    /** DB에서 생성한 샘플의 개수·순서·거리·좌표를 확인한다. */
    private void validateSamplePoints(List<CourseSamplePoint> points, List<Double> distances) {
        if (points == null || points.size() != distances.size()) {
            throw new BusinessException(ErrorCode.INTERNAL_SERVER_ERROR);
        }

        for (int index = 0; index < points.size(); index++) {
            CourseSamplePoint point = points.get(index);

            if (point == null
                    || point.seqNo() != index + 1
                    || !Double.isFinite(point.distanceM())
                    || Double.compare(point.distanceM(), distances.get(index)) != 0
                    || (index > 0 && point.distanceM() <= points.get(index - 1).distanceM())
                    || !Double.isFinite(point.longitude())
                    || !Double.isFinite(point.latitude())
                    || point.longitude() < -180
                    || point.longitude() > 180
                    || point.latitude() < -90
                    || point.latitude() > 90) {
                throw new BusinessException(ErrorCode.INTERNAL_SERVER_ERROR);
            }
        }
    }
}
