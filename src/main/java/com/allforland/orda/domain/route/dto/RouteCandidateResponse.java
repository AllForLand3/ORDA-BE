package com.allforland.orda.domain.route.dto;

import com.allforland.orda.common.geo.LineStringGeometry;
import com.fasterxml.jackson.annotation.JsonAutoDetect;
import com.fasterxml.jackson.annotation.JsonInclude;
import com.fasterxml.jackson.annotation.JsonPropertyOrder;
import java.math.BigDecimal;
import java.util.List;
import lombok.AllArgsConstructor;
import lombok.Getter;
import lombok.experimental.Accessors;

/** 경로 후보 하나의 응답 값을 담는다. */
@Getter
@Accessors(fluent = true)
@AllArgsConstructor
@JsonAutoDetect(
        fieldVisibility = JsonAutoDetect.Visibility.ANY,
        getterVisibility = JsonAutoDetect.Visibility.NONE,
        isGetterVisibility = JsonAutoDetect.Visibility.NONE,
        setterVisibility = JsonAutoDetect.Visibility.NONE)
@JsonInclude(JsonInclude.Include.ALWAYS)
@JsonPropertyOrder({
    "candidateId",
    "rank",
    "priorityCondition",
    "lengthM",
    "estTimeMin",
    "ascentM",
    "descentM",
    "estimatedSteps",
    "stepLengthM",
    "estimatedCaloriesKcal",
    "calorieWeightKg",
    "calorieMet",
    "edgeIds",
    "geometry"
})
public class RouteCandidateResponse {
    /** 저장된 후보 ID(route_candidate.cand_id). 코스 저장, 지형 분석에서 후보를 가리킨다. */
    private final String candidateId;

    private final int rank;
    private final String priorityCondition;
    private final BigDecimal lengthM;
    private final BigDecimal estTimeMin;

    /** 실제 진행 방향 기준 누적 오르막(m, DEM 기준). 고도 값이 없는 구간이 하나라도 있으면 null이다. */
    private final BigDecimal ascentM;

    /** 실제 진행 방향 기준 누적 내리막(m, DEM 기준). 고도 값이 없는 구간이 하나라도 있으면 null이다. */
    private final BigDecimal descentM;

    private final Long estimatedSteps;
    private final BigDecimal stepLengthM;

    /** estTimeMin 기준 총 에너지 소모량(kcal). 시간이 없으면 null이다. */
    private final Long estimatedCaloriesKcal;

    private final BigDecimal calorieWeightKg;
    private final BigDecimal calorieMet;

    private final List<String> edgeIds;
    private final LineStringGeometry geometry;
}
