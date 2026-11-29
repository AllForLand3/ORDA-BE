package com.allforland.orda.domain.analysis.terrain.dto;

import com.fasterxml.jackson.annotation.JsonInclude;
import java.math.BigDecimal;
import java.util.List;
import lombok.AllArgsConstructor;
import lombok.Getter;

/** 저장하지 않은 경로 형상의 고도 프로파일 응답이다. */
@Getter
@AllArgsConstructor
@JsonInclude(JsonInclude.Include.ALWAYS)
public class RouteElevationProfileResponse {

    private final String mountainId;
    private final String demId;
    private final String demName;
    private final BigDecimal resolutionM;
    private final BigDecimal sampleIntervalM;
    private final double lengthM;
    private final Summary analysis;
    private final List<Sample> samples;

    @Getter
    @AllArgsConstructor
    public static class Summary {

        private final double ascentM;
        private final double descentM;
        private final double maxElevationM;
        private final double minElevationM;
        private final int sampleCount;
        private final int missingCount;
    }

    @Getter
    @AllArgsConstructor
    @JsonInclude(JsonInclude.Include.ALWAYS)
    public static class Sample {

        private final int seqNo;
        private final double distanceM;
        private final Double elevationM;
    }
}
