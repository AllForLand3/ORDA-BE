package com.allforland.orda.domain.analysis.terrain.vo;

import lombok.AllArgsConstructor;
import lombok.Getter;
import lombok.experimental.Accessors;

/** 입력 경로의 투영 형상, 실제 길이와 서비스 영역 검증 결과다. */
@Getter
@Accessors(fluent = true)
@AllArgsConstructor
public class RouteElevationGeometryRow {

    private final String geometryHex;
    private final Double actualLengthM;
    private final Boolean valid;
    private final Boolean areaAvailable;
    private final Boolean covered;
}
