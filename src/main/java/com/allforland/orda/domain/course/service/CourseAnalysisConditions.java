package com.allforland.orda.domain.course.service;

import com.allforland.orda.domain.analysis.terrain.service.CourseSampleDistanceGenerator;
import java.math.BigDecimal;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

/** 코스 상세의 시간·칼로리 계산에 사용할 고도 분석 조건을 고정한다. */
@Component
public class CourseAnalysisConditions {
    private final long demId;
    private final BigDecimal sampleIntervalM;

    public CourseAnalysisConditions(
            @Value("${orda.course.analysis-dem-id}") long demId,
            @Value("${orda.course.analysis-sample-interval-m}") BigDecimal sampleIntervalM,
            CourseSampleDistanceGenerator distanceGenerator) {
        if (demId <= 0) {
            throw new IllegalArgumentException("orda.course.analysis-dem-id must be positive");
        }
        if (sampleIntervalM == null) {
            throw new IllegalArgumentException(
                    "orda.course.analysis-sample-interval-m is required");
        }
        this.demId = demId;
        this.sampleIntervalM = distanceGenerator.normalizeInterval(sampleIntervalM);
    }

    public long demId() {
        return demId;
    }

    public BigDecimal sampleIntervalM() {
        return sampleIntervalM;
    }
}
