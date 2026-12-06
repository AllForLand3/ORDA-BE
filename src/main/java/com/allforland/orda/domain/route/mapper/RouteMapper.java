package com.allforland.orda.domain.route.mapper;

import com.allforland.orda.domain.route.vo.RoutePathRow;
import com.allforland.orda.domain.route.vo.RouteSnapRow;
import java.math.BigDecimal;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

/** 경로 탐색 조회와 탐색 결과 저장을 위한 MyBatis 매퍼다. */
@Mapper
public interface RouteMapper {
    boolean activeMountainExists(@Param("mountainId") long mountainId);

    int countMountainNodes(
            @Param("mountainId") long mountainId,
            @Param("startNodeId") long startNodeId,
            @Param("endNodeId") long endNodeId);

    RoutePathRow findShortestPath(
            @Param("startNodeId") long startNodeId,
            @Param("endNodeId") long endNodeId,
            @Param("slopePenalty") double slopePenalty);

    Long insertRoutingRun(
            @Param("userId") long userId,
            @Param("startNodeId") long startNodeId,
            @Param("endNodeId") long endNodeId,
            @Param("distFirstYn") String distFirstYn,
            @Param("gentleSlopeYn") String gentleSlopeYn,
            @Param("resultCd") String resultCd,
            @Param("candidateCount") int candidateCount);

    Long insertRouteCandidate(
            @Param("runId") long runId,
            @Param("rank") int rank,
            @Param("priorityCondition") String priorityCondition,
            @Param("edgeIds") String edgeIds,
            @Param("geometryHex") String geometryHex,
            @Param("lengthM") BigDecimal lengthM,
            @Param("estTimeMin") BigDecimal estTimeMin,
            @Param("ascentM") BigDecimal ascentM,
            @Param("descentM") BigDecimal descentM,
            @Param("totalCost") BigDecimal totalCost);

    RouteSnapRow findNearestNode(
            @Param("mountainId") long mountainId,
            @Param("longitude") double longitude,
            @Param("latitude") double latitude,
            @Param("maxDistanceM") double maxDistanceM);
}
