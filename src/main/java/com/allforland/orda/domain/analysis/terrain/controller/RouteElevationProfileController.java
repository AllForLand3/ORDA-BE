package com.allforland.orda.domain.analysis.terrain.controller;

import com.allforland.orda.domain.analysis.terrain.dto.RouteElevationProfileRequest;
import com.allforland.orda.domain.analysis.terrain.dto.RouteElevationProfileResponse;
import com.allforland.orda.domain.analysis.terrain.service.RouteElevationProfileService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.CacheControl;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RestController;

/** 저장 전 경로 후보의 고도 프로파일 HTTP 요청을 처리한다. */
@RestController
@RequiredArgsConstructor
public class RouteElevationProfileController {

    private final RouteElevationProfileService service;

    @PostMapping("/routes/elevation-profile")
    public ResponseEntity<RouteElevationProfileResponse> calculate(
            @RequestBody RouteElevationProfileRequest request) {
        return ResponseEntity.ok()
                .cacheControl(CacheControl.noStore())
                .body(service.calculate(request));
    }
}
