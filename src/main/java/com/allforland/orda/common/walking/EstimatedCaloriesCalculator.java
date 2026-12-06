package com.allforland.orda.common.walking;

import java.math.BigDecimal;
import java.math.RoundingMode;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

/** 기준 체중과 활동 강도(MET), 예상 이동 시간으로 안정 시 소모량을 포함한 총 칼로리를 계산한다. */
@Component
public class EstimatedCaloriesCalculator {

    // MET × 3.5 × 체중(kg) ÷ 200 × 시간(분)의 정확한 환산 계수다.
    private static final BigDecimal KCAL_PER_MET_KG_MIN = new BigDecimal("0.0175");

    private final BigDecimal weightKg;
    private final BigDecimal met;
    private final BigDecimal caloriesPerMinute;

    public EstimatedCaloriesCalculator(
            @Value("${orda.walking.calorie-weight-kg}") BigDecimal weightKg,
            @Value("${orda.walking.calorie-met}") BigDecimal met) {
        if (weightKg == null || weightKg.signum() <= 0) {
            throw new IllegalArgumentException(
                    "orda.walking.calorie-weight-kg must be greater than zero");
        }
        if (met == null || met.signum() <= 0) {
            throw new IllegalArgumentException(
                    "orda.walking.calorie-met must be greater than zero");
        }

        this.weightKg = weightKg;
        this.met = met;
        this.caloriesPerMinute = met.multiply(weightKg).multiply(KCAL_PER_MET_KG_MIN);
    }

    /** 시간이 없으면 null을 반환한다. 최종 kcal만 정수로 반올림하며 Long 범위 초과는 거절한다. */
    public Long calculate(BigDecimal estimatedTimeMin) {
        if (estimatedTimeMin == null) {
            return null;
        }
        if (estimatedTimeMin.signum() < 0) {
            throw new IllegalArgumentException("estimatedTimeMin must not be negative");
        }

        return caloriesPerMinute
                .multiply(estimatedTimeMin)
                .setScale(0, RoundingMode.HALF_UP)
                .longValueExact();
    }

    /** 칼로리 계산에 사용한 기준 체중(kg)을 반환한다. */
    public BigDecimal weightKg() {
        return weightKg;
    }

    /** 칼로리 계산에 사용한 활동 강도(MET)를 반환한다. */
    public BigDecimal met() {
        return met;
    }
}
