package com.allforland.orda.domain.analysis.terrain.service;

import com.allforland.orda.common.error.BusinessException;
import com.allforland.orda.common.error.ErrorCode;
import com.allforland.orda.domain.analysis.dem.service.ElevationService;
import com.allforland.orda.domain.analysis.dem.vo.ElevationCoordinate;
import com.allforland.orda.domain.analysis.dem.vo.ElevationResult;
import com.allforland.orda.domain.analysis.dem.vo.ElevationStatus;
import com.allforland.orda.domain.analysis.terrain.vo.CourseElevationSample;
import com.allforland.orda.domain.analysis.terrain.vo.CourseSamplePoint;
import com.allforland.orda.domain.analysis.terrain.vo.ElevationProfileCalculation;
import java.util.ArrayList;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

/** 검증된 거리순 샘플 좌표에서 고도를 추출하고 통계를 계산한다. */
@Service
@RequiredArgsConstructor
public class ElevationProfileCalculator {

    private final ElevationService elevationService;

    /** 입력 샘플의 순서와 결측을 유지하며 코스 조회나 결과 저장 없이 계산한다. */
    public ElevationProfileCalculation calculate(List<CourseSamplePoint> points, long demId) {
        if (points == null || points.isEmpty() || demId <= 0) {
            throw new BusinessException(ErrorCode.INVALID_REQUEST);
        }

        List<ElevationCoordinate> coordinates =
                points.stream()
                        .map(point -> new ElevationCoordinate(point.longitude(), point.latitude()))
                        .toList();

        List<ElevationResult> elevations = elevationService.extractAll(demId, coordinates);

        if (elevations == null || elevations.size() != points.size()) {
            throw new BusinessException(ErrorCode.INTERNAL_SERVER_ERROR);
        }

        List<CourseElevationSample> samples = new ArrayList<>(points.size());

        Double minElevationM = null;
        Double maxElevationM = null;
        Double previousElevationM = null;

        double ascentM = 0.0;
        double descentM = 0.0;
        int validSegmentCount = 0;

        for (int index = 0; index < points.size(); index++) {
            CourseSamplePoint point = points.get(index);
            ElevationResult elevation = elevations.get(index);

            samples.add(new CourseElevationSample(point, elevation));

            if (elevation.status() != ElevationStatus.VALID) {
                // 결측 구간을 건너뛰어 상승·하강을 계산하지 않는다.
                previousElevationM = null;
                continue;
            }

            double currentElevationM = elevation.elevationM();

            if (minElevationM == null) {
                minElevationM = currentElevationM;
                maxElevationM = currentElevationM;
            } else {
                minElevationM = Math.min(minElevationM, currentElevationM);
                maxElevationM = Math.max(maxElevationM, currentElevationM);
            }

            if (previousElevationM != null) {
                double differenceM = currentElevationM - previousElevationM;

                if (differenceM > 0.0) {
                    ascentM += differenceM;
                } else if (differenceM < 0.0) {
                    descentM -= differenceM;
                }

                validSegmentCount++;
            }

            previousElevationM = currentElevationM;
        }

        if (minElevationM == null) {
            throw new BusinessException(ErrorCode.ANALYSIS_NO_VALID_ELEVATION);
        }

        if (validSegmentCount == 0) {
            throw new BusinessException(ErrorCode.ANALYSIS_INSUFFICIENT_VALID_SEGMENTS);
        }

        return new ElevationProfileCalculation(
                samples, minElevationM, maxElevationM, ascentM, descentM, validSegmentCount);
    }
}
