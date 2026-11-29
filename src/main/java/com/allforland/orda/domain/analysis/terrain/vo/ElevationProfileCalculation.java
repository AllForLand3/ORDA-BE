package com.allforland.orda.domain.analysis.terrain.vo;

import java.util.List;
import lombok.Getter;
import lombok.experimental.Accessors;

/** 코스 식별 정보와 무관한 고도 샘플 및 통계 계산 결과다. */
@Getter
@Accessors(fluent = true)
public final class ElevationProfileCalculation {

    private final List<CourseElevationSample> samples;
    private final double minElevationM;
    private final double maxElevationM;
    private final double ascentM;
    private final double descentM;
    private final int validSegmentCount;

    public ElevationProfileCalculation(
            List<CourseElevationSample> samples,
            double minElevationM,
            double maxElevationM,
            double ascentM,
            double descentM,
            int validSegmentCount) {
        this.samples = List.copyOf(samples);
        this.minElevationM = minElevationM;
        this.maxElevationM = maxElevationM;
        this.ascentM = ascentM;
        this.descentM = descentM;
        this.validSegmentCount = validSegmentCount;
    }
}
