package com.allforland.orda.domain.analysis.terrain.mapper;

import com.allforland.orda.domain.analysis.terrain.vo.RouteElevationGeometryRow;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

/** 저장 전 경로 형상의 분석 준비에 필요한 공간 조회를 수행한다. */
@Mapper
public interface RouteElevationMapper {

    boolean activeMountainExists(@Param("mountainId") long mountainId);

    RouteElevationGeometryRow prepareGeometry(
            @Param("mountainId") long mountainId, @Param("geometryJson") String geometryJson);
}
