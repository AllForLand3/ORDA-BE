package com.allforland.orda.domain.course.dto;

import com.allforland.orda.common.geo.LineStringGeometry;
import com.fasterxml.jackson.annotation.JsonAutoDetect;
import com.fasterxml.jackson.annotation.JsonIgnore;
import com.fasterxml.jackson.annotation.JsonInclude;
import com.fasterxml.jackson.annotation.JsonPropertyOrder;
import java.math.BigDecimal;
import lombok.AllArgsConstructor;
import lombok.Getter;
import lombok.experimental.Accessors;

/** 코스 상세 조회 응답 값을 담는다. */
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
    "courseId",
    "mountainId",
    "courseName",
    "memo",
    "createType",
    "revNo",
    "geometry",
    "lengthM",
    "estimatedSteps",
    "stepLengthM",
    "estTimeMin",
    "estimatedCaloriesKcal",
    "calorieWeightKg",
    "calorieMet"
})
public class CourseDetailResponse {
    private final String courseId;
    private final String mountainId;
    private final String courseName;
    private final String memo;
    private final String createType;
    private final int revNo;
    private final LineStringGeometry geometry;
    private final BigDecimal lengthM;
    private final Long estimatedSteps;
    private final BigDecimal stepLengthM;

    /** 현재 버전의 지정된 DEM·간격 분석이 없거나 결측이 있으면 null이다. */
    private final BigDecimal estTimeMin;

    /** 예상 시간 기준 총 에너지 소모량(kcal). 시간이 없으면 null이다. */
    private final Long estimatedCaloriesKcal;

    private final BigDecimal calorieWeightKg;
    private final BigDecimal calorieMet;
    @JsonIgnore private final String rowVersion;
}
