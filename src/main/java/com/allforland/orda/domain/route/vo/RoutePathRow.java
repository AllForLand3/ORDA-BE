package com.allforland.orda.domain.route.vo;

import java.math.BigDecimal;
import lombok.AllArgsConstructor;
import lombok.Getter;
import lombok.experimental.Accessors;

/** 최단 경로 탐색 결과를 담는 데이터 객체다. */
@Getter
@Accessors(fluent = true)
@AllArgsConstructor
public class RoutePathRow {
    private final Integer edgeCount;
    private final String edgeIds;
    private final BigDecimal lengthM;
    private final BigDecimal estTimeMin;
    private final BigDecimal ascentM;
    private final BigDecimal descentM;

    /** pgr_dijkstra가 쓴 간선 비용 합계. */
    private final BigDecimal totalCost;

    private final String geometryJson;

    /** 저장용 EPSG:5179 형상 EWKB hex. */
    private final String geometryHex;
}
