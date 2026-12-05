package com.allforland.orda.domain.analysis.terrain.service;

import com.allforland.orda.common.error.BusinessException;
import com.allforland.orda.common.error.ErrorCode;
import com.allforland.orda.domain.analysis.terrain.vo.CourseElevationProfile;
import com.allforland.orda.domain.analysis.terrain.vo.CourseSamplingResult;
import com.allforland.orda.domain.analysis.terrain.vo.ElevationProfileCalculation;
import java.math.BigDecimal;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

/** 코스 샘플링과 공통 고도 계산을 조합해 특정 코스 버전의 프로파일을 생성한다. */
@Service
@RequiredArgsConstructor
public class CourseElevationProfileService {

    private final CourseSamplingService courseSamplingService;
    private final ElevationProfileCalculator calculator;

    /** 코스 버전을 확인하고 좌표를 생성한 뒤 고도 프로파일을 계산한다. */
    public CourseElevationProfile calculate(
            long courseId, int expectedRevNo, long demId, BigDecimal requestedIntervalM) {
        if (demId <= 0) {
            throw new BusinessException(ErrorCode.INVALID_REQUEST);
        }

        CourseSamplingResult sampling =
                courseSamplingService.sample(courseId, expectedRevNo, requestedIntervalM);

        return calculate(sampling, demId);
    }

    /** 소유권과 버전 검증을 거쳐 확보한 샘플 스냅샷을 사용하며 코스를 다시 조회하지 않는다. */
    public CourseElevationProfile calculate(CourseSamplingResult sampling, long demId) {
        if (sampling == null || demId <= 0) {
            throw new BusinessException(ErrorCode.INVALID_REQUEST);
        }

        ElevationProfileCalculation result = calculator.calculate(sampling.samples(), demId);

        return new CourseElevationProfile(
                sampling.courseId(),
                sampling.revNo(),
                demId,
                sampling.actualLengthM(),
                sampling.sampleIntervalM(),
                result.samples(),
                result.minElevationM(),
                result.maxElevationM(),
                result.ascentM(),
                result.descentM(),
                result.validSegmentCount());
    }
}
