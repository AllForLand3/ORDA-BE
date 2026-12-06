package com.allforland.orda.common.walking;

import java.math.BigDecimal;
import java.math.RoundingMode;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

/** 기준 보폭과 경로 거리로 예상 걸음 수를 계산한다. */
@Component
public class EstimatedStepsCalculator {

    // trail_edge.length_m NUMERIC(9, 1)과 경로 edge_count의 Integer 범위로 산정한다.
    private static final BigDecimal MAXIMUM_SUPPORTED_DISTANCE_M =
            new BigDecimal("99999999.9").multiply(BigDecimal.valueOf(Integer.MAX_VALUE));
    private static final BigDecimal MAXIMUM_STEPS = BigDecimal.valueOf(Long.MAX_VALUE);

    private final BigDecimal stepLengthM;

    public EstimatedStepsCalculator(
            @Value("${orda.walking.step-length-m}") BigDecimal stepLengthM) {
        if (stepLengthM == null || stepLengthM.signum() <= 0) {
            throw new IllegalArgumentException(
                    "orda.walking.step-length-m must be greater than zero");
        }

        BigDecimal maximumSteps =
                MAXIMUM_SUPPORTED_DISTANCE_M.divide(stepLengthM, 0, RoundingMode.HALF_UP);
        if (maximumSteps.compareTo(MAXIMUM_STEPS) > 0) {
            throw new IllegalArgumentException(
                    "orda.walking.step-length-m is too small for the supported distance range");
        }

        this.stepLengthM = stepLengthM;
    }

    /** 거리가 없으면 null을 반환하고, 계산 결과는 정수로 반올림한다. */
    public Long calculate(BigDecimal distanceM) {
        if (distanceM == null) {
            return null;
        }

        if (distanceM.signum() < 0) {
            throw new IllegalArgumentException("distanceM must not be negative");
        }

        if (distanceM.compareTo(MAXIMUM_SUPPORTED_DISTANCE_M) > 0) {
            throw new IllegalArgumentException("distanceM exceeds the supported distance range");
        }

        return distanceM.divide(stepLengthM, 0, RoundingMode.HALF_UP).longValueExact();
    }

    /** 예상 걸음 수 계산에 사용한 한 걸음 길이(m)를 반환한다. */
    public BigDecimal stepLengthM() {
        return stepLengthM;
    }
}
