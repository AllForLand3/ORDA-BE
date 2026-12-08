package com.allforland.orda.domain.route.service;

import com.allforland.orda.common.error.BusinessException;
import com.allforland.orda.common.error.ErrorCode;
import com.allforland.orda.common.geo.LineStringGeometry;
import com.allforland.orda.common.walking.EstimatedCaloriesCalculator;
import com.allforland.orda.common.walking.EstimatedStepsCalculator;
import com.allforland.orda.domain.auth.service.AuthService;
import com.allforland.orda.domain.route.dto.RouteCandidateResponse;
import com.allforland.orda.domain.route.dto.RouteSearchRequest;
import com.allforland.orda.domain.route.dto.RouteSearchResponse;
import com.allforland.orda.domain.route.dto.RouteSnapResponse;
import com.allforland.orda.domain.route.mapper.RouteMapper;
import com.allforland.orda.domain.route.vo.RoutePathRow;
import com.allforland.orda.domain.route.vo.RouteSnapRow;
import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashSet;
import java.util.List;
import java.util.Set;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.dao.DataAccessException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 경로 탐색 입력 검증과 후보 생성, 탐색 결과 저장을 처리한다. */
@Service
public class RouteService {
    private static final String DIST_FIRST = "DIST_FIRST";
    private static final String GENTLE_SLOPE = "GENTLE_SLOPE";
    // 요청 순서와 관계없이 이 순서로 탐색하고 순위를 매긴다.
    private static final List<String> SUPPORTED_CONDITIONS = List.of(DIST_FIRST, GENTLE_SLOPE);
    // routing_run.result_cd. DISCONNECTED, NO_MATCH는 지금 구분되는 실패가 없어 쓰지 않는다.
    private static final String RESULT_OK = "OK";
    private static final String RESULT_NO_PATH = "NO_PATH";
    private static final String RESULT_SAME_POINT = "SAME_POINT";
    private static final String DECIMAL = "[-+]?([0-9]+(\\.[0-9]*)?|\\.[0-9]+)([eE][-+]?[0-9]+)?";

    private final RouteMapper mapper;
    private final AuthService authService;
    private final ObjectMapper objectMapper;
    private final EstimatedStepsCalculator estimatedStepsCalculator;
    private final EstimatedCaloriesCalculator estimatedCaloriesCalculator;
    private final double snapMaxDistanceM;
    private final double slopePenalty;

    public RouteService(
            RouteMapper mapper,
            AuthService authService,
            ObjectMapper objectMapper,
            EstimatedStepsCalculator estimatedStepsCalculator,
            EstimatedCaloriesCalculator estimatedCaloriesCalculator,
            @Value("${orda.route.snap-max-distance-m:300}") double snapMaxDistanceM,
            @Value("${orda.route.slope-penalty:10}") double slopePenalty) {
        if (!Double.isFinite(snapMaxDistanceM) || snapMaxDistanceM <= 0) {
            throw new IllegalArgumentException("orda.route.snap-max-distance-m must be positive");
        }
        if (!Double.isFinite(slopePenalty) || slopePenalty <= 0) {
            throw new IllegalArgumentException("orda.route.slope-penalty must be positive");
        }
        this.mapper = mapper;
        this.authService = authService;
        this.objectMapper = objectMapper;
        this.estimatedStepsCalculator = estimatedStepsCalculator;
        this.estimatedCaloriesCalculator = estimatedCaloriesCalculator;
        this.snapMaxDistanceM = snapMaxDistanceM;
        this.slopePenalty = slopePenalty;
    }

    /** 좌표에서 허용 거리 안의 가장 가까운 통행 가능 노드를 찾는다. */
    @Transactional(readOnly = true)
    public RouteSnapResponse snap(String mountainId, String longitude, String latitude) {
        long id = positiveId(mountainId);
        double lon = coordinate(longitude, 180);
        double lat = coordinate(latitude, 90);
        if (!mapper.activeMountainExists(id)) {
            throw new BusinessException(ErrorCode.MOUNTAIN_NOT_FOUND);
        }
        RouteSnapRow node;
        try {
            node = mapper.findNearestNode(id, lon, lat, snapMaxDistanceM);
        } catch (DataAccessException exception) {
            if (isInputProjectionFailure(exception)) {
                throw invalidRequest();
            }
            throw exception;
        }
        if (node == null) {
            throw new BusinessException(ErrorCode.ROUTE_SNAP_FAILED);
        }
        if (node.nodeId() == null
                || node.distanceM() == null
                || node.longitude() == null
                || node.latitude() == null) {
            throw new IllegalStateException("Incomplete route snap result");
        }
        return new RouteSnapResponse(
                Long.toString(id),
                Long.toString(node.nodeId()),
                node.distanceM(),
                List.of(node.longitude(), node.latitude()));
    }

    /**
     * 출발·도착 노드를 검증하고 요청한 탐색 기준별 경로 후보를 저장한 뒤 반환한다.
     *
     * <p>입력 오류와 없는 산·노드는 저장하지 않는다. 같은 지점과 경로 없음은 탐색 기록을 남긴 뒤 오류를 반환하므로 BusinessException에는 롤백하지
     * 않는다. 쓰기는 탐색과 결과 검증이 모두 끝난 뒤에만 한다.
     */
    @Transactional(noRollbackFor = BusinessException.class)
    public RouteSearchResponse search(RouteSearchRequest request) {
        if (request == null) {
            throw invalidRequest();
        }
        long mountainId = positiveId(request.mountainId());
        long startNodeId = positiveId(request.startNodeId());
        long endNodeId = positiveId(request.endNodeId());
        List<String> conditions = priorityConditions(request.priorityConditions());
        long userId = authService.requireCurrentUser().userId();
        if (startNodeId == endNodeId) {
            // 노드가 그 산에 있을 때만 기록한다. 응답 오류는 기존과 같이 항상 같은 지점이다.
            if (mapper.activeMountainExists(mountainId)
                    && mapper.countMountainNodes(mountainId, startNodeId, endNodeId) == 1) {
                insertRun(userId, startNodeId, endNodeId, conditions, RESULT_SAME_POINT, 0);
            }
            throw new BusinessException(ErrorCode.ROUTE_SAME_POINT);
        }
        if (!mapper.activeMountainExists(mountainId)) {
            throw new BusinessException(ErrorCode.MOUNTAIN_NOT_FOUND);
        }
        // 두 노드가 요청한 산에 속하면 간선 FK(mountain_id, node_id)로 탐색도 그 산 안에 머문다.
        if (mapper.countMountainNodes(mountainId, startNodeId, endNodeId) != 2) {
            throw new BusinessException(ErrorCode.ROUTE_NODE_NOT_FOUND);
        }
        List<FoundPath> found = new ArrayList<>();
        Set<String> seenPaths = new HashSet<>();
        for (String condition : conditions) {
            // 완만한 경사만 오르막 가중치를 쓰고 거리 우선은 0이라 순수 거리 비용이 된다.
            double ascentPenalty = GENTLE_SLOPE.equals(condition) ? slopePenalty : 0;
            RoutePathRow path = mapper.findShortestPath(startNodeId, endNodeId, ascentPenalty);
            if (path == null || path.edgeCount() == null || path.edgeCount() < 1) {
                // 비용만 다를 뿐 같은 간선 집합을 쓰므로 한 기준에서 경로가 없으면 모두 없다.
                insertRun(userId, startNodeId, endNodeId, conditions, RESULT_NO_PATH, 0);
                throw new BusinessException(ErrorCode.ROUTE_NOT_FOUND);
            }
            List<String> edgeIds = edgeIds(path);
            // 다른 기준과 같은 경로면 앞 순위 후보 하나만 남긴다. 같은 자리에 겹친 간선이 있어
            // 간선 ID가 달라도 지나는 길은 같을 수 있으므로 경로 형상으로 비교한다.
            if (seenPaths.add(path.geometryJson())) {
                found.add(foundPath(condition, path, edgeIds));
            }
        }
        long runId = insertRun(userId, startNodeId, endNodeId, conditions, RESULT_OK, found.size());
        List<RouteCandidateResponse> candidates = new ArrayList<>();
        for (FoundPath path : found) {
            candidates.add(saveCandidate(runId, candidates.size() + 1, path));
        }
        return new RouteSearchResponse(
                Long.toString(runId),
                Long.toString(mountainId),
                Long.toString(startNodeId),
                Long.toString(endNodeId),
                List.copyOf(candidates));
    }

    /** 탐색 요청과 결과 코드를 저장한다. */
    private long insertRun(
            long userId,
            long startNodeId,
            long endNodeId,
            List<String> conditions,
            String resultCd,
            int candidateCount) {
        Long runId =
                mapper.insertRoutingRun(
                        userId,
                        startNodeId,
                        endNodeId,
                        yn(conditions.contains(DIST_FIRST)),
                        yn(conditions.contains(GENTLE_SLOPE)),
                        resultCd,
                        candidateCount);
        if (runId == null) {
            throw new IllegalStateException("Routing run was not saved");
        }
        return runId;
    }

    /** 후보를 저장하고 저장 ID를 담은 응답으로 변환한다. */
    private RouteCandidateResponse saveCandidate(long runId, int rank, FoundPath found) {
        RoutePathRow path = found.path();
        Long candidateId =
                mapper.insertRouteCandidate(
                        runId,
                        rank,
                        found.condition(),
                        String.join(",", found.edgeIds()),
                        path.geometryHex(),
                        path.lengthM(),
                        path.estTimeMin(),
                        path.ascentM(),
                        path.descentM(),
                        path.totalCost());
        if (candidateId == null) {
            throw new IllegalStateException("Route candidate was not saved");
        }
        return new RouteCandidateResponse(
                Long.toString(candidateId),
                rank,
                found.condition(),
                path.lengthM(),
                path.estTimeMin(),
                path.ascentM(),
                path.descentM(),
                estimatedStepsCalculator.calculate(path.lengthM()),
                estimatedStepsCalculator.stepLengthM(),
                estimatedCaloriesCalculator.calculate(path.estTimeMin()),
                estimatedCaloriesCalculator.weightKg(),
                estimatedCaloriesCalculator.met(),
                found.edgeIds(),
                found.geometry());
    }

    private static String yn(boolean value) {
        return value ? "Y" : "N";
    }

    /** 탐색 기준 목록을 검증하고 탐색 순서대로 정렬한다. 없거나 비어 있으면 거리 우선만 쓴다. */
    private List<String> priorityConditions(List<String> values) {
        if (values == null || values.isEmpty()) {
            return List.of(DIST_FIRST);
        }
        Set<String> requested = new HashSet<>();
        for (String value : values) {
            if (value == null || !SUPPORTED_CONDITIONS.contains(value) || !requested.add(value)) {
                throw invalidRequest();
            }
        }
        return SUPPORTED_CONDITIONS.stream().filter(requested::contains).toList();
    }

    /** 탐색 결과 행의 간선 ID 목록을 검증해 반환한다. */
    private List<String> edgeIds(RoutePathRow path) {
        if (path.edgeIds() == null) {
            throw new IllegalStateException("Incomplete route path result");
        }

        List<String> edgeIds = Arrays.asList(path.edgeIds().split(","));
        if (edgeIds.size() != path.edgeCount()) {
            throw new IllegalStateException("Inconsistent route path result");
        }
        return List.copyOf(edgeIds);
    }

    /** 탐색 결과 행을 검증하고 응답 형상을 읽는다. 저장은 모든 기준의 탐색이 끝난 뒤에 한다. */
    private FoundPath foundPath(String condition, RoutePathRow path, List<String> edgeIds) {
        if (path.lengthM() == null
                || path.totalCost() == null
                || path.geometryJson() == null
                || path.geometryHex() == null) {
            throw new IllegalStateException("Incomplete route path result");
        }
        LineStringGeometry geometry;
        try {
            geometry = objectMapper.readValue(path.geometryJson(), LineStringGeometry.class);
        } catch (JsonProcessingException | BusinessException exception) {
            throw new IllegalStateException("Invalid route path geometry");
        }
        return new FoundPath(condition, path, edgeIds, geometry);
    }

    /** 양의 long 범위의 10진 식별자를 검증한다. */
    private long positiveId(String value) {
        if (value == null || !value.matches("[0-9]+")) {
            throw invalidRequest();
        }
        try {
            long id = Long.parseLong(value);
            if (id > 0) {
                return id;
            }
        } catch (NumberFormatException ignored) {
            // Values outside the signed bigint range are invalid API identifiers.
        }
        throw invalidRequest();
    }

    /** 10진 좌표 문자열을 검증하고 절댓값 범위 안의 유한한 값으로 변환한다. */
    private double coordinate(String value, double limit) {
        if (value == null || !value.matches(DECIMAL)) {
            throw invalidRequest();
        }
        double parsed = Double.parseDouble(value);
        if (!Double.isFinite(parsed) || parsed < -limit || parsed > limit) {
            throw invalidRequest();
        }
        return parsed;
    }

    /** 사용자 좌표에 의한 투영 오류인지 구분한다. */
    private boolean isInputProjectionFailure(DataAccessException exception) {
        // Only PROJ invalid-coordinate (2049) / outside-projection-domain (2050).
        // Missing SRIDs, grid files, SQL/schema errors and connectivity remain server errors.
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

    /** 일반 요청 오류를 생성한다. */
    private BusinessException invalidRequest() {
        return new BusinessException(ErrorCode.INVALID_REQUEST);
    }

    /** 저장 전 검증을 마친 탐색 결과다. */
    private record FoundPath(
            String condition,
            RoutePathRow path,
            List<String> edgeIds,
            LineStringGeometry geometry) {}
}
