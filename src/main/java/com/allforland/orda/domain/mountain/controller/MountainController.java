package com.allforland.orda.domain.mountain.controller;

import com.allforland.orda.common.dto.PageResponse;
import com.allforland.orda.domain.mountain.dto.KeyPlaceListResponse;
import com.allforland.orda.domain.mountain.dto.MountainDetailResponse;
import com.allforland.orda.domain.mountain.dto.MountainListItem;
import com.allforland.orda.domain.mountain.dto.MountainSearchRequest;
import com.allforland.orda.domain.mountain.service.MountainService;
import com.fasterxml.jackson.databind.JsonNode;
import io.swagger.v3.oas.annotations.Operation;
import javax.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.ModelAttribute;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/mountains")
@RequiredArgsConstructor
public class MountainController {

    private final MountainService mountainService;

    @Operation(summary = "산 목록 조회", description = "키워드 검색 및 페이징을 통해 서비스 대상 산 목록을 조회합니다.")
    @GetMapping
    public ResponseEntity<PageResponse<MountainListItem>> getMountains(
            @Valid @ModelAttribute MountainSearchRequest request) {
        return ResponseEntity.ok(mountainService.getMountains(request));
    }

    @Operation(summary = "산 상세 조회", description = "산 ID를 이용하여 특정 산의 상세 정보를 조회합니다.")
    @GetMapping("/{mountainId}")
    public ResponseEntity<MountainDetailResponse> getMountain(@PathVariable Long mountainId) {
        return ResponseEntity.ok(mountainService.getMountain(mountainId));
    }

    @Operation(
            summary = "산별 주요 출발·도착 지점 조회",
            description =
                    "산 ID를 기준으로 경로 탐색의 출발지와 도착지에 공통으로 사용할 수 있는 주요 지점을 조회합니다."
                            + " 각 항목의 nodeId를 경로 탐색 API의 startNodeId 또는 endNodeId로 사용합니다."
                            + " 위치는 실제 연결된 등산로 노드의 EPSG:4326 GeoJSON Point입니다.")
    @GetMapping("/{mountainId}/key-places")
    public ResponseEntity<KeyPlaceListResponse> getKeyPlaces(
            @PathVariable Long mountainId,
            @RequestParam(required = false) String placeType,
            @RequestParam(required = false) String keyword) {
        return ResponseEntity.ok(mountainService.getKeyPlaces(mountainId, placeType, keyword));
    }

    @Operation(
            summary = "산별 서비스 가능 영역 GeoJSON 조회",
            description =
                    "산 ID를 기준으로 활성화된 서비스 가능 영역을 조회합니다."
                            + "공간 정보는 EPSG:4326 좌표계의 GeoJSON FeatureCollection 형식으로 반환합니다.")
    @GetMapping("/{mountainId}/service-area")
    public ResponseEntity<JsonNode> getServiceAreaJson(@PathVariable Long mountainId) {
        return ResponseEntity.ok(mountainService.getServiceAreaGeoJson(mountainId));
    }
}
