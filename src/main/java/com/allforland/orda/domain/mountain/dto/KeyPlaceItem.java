package com.allforland.orda.domain.mountain.dto;

import com.allforland.orda.common.geo.PointGeometry;
import com.fasterxml.jackson.annotation.JsonIgnore;
import com.fasterxml.jackson.annotation.JsonPropertyOrder;
import lombok.Getter;
import lombok.Setter;

/** 산별 출발·도착 공통 선택 항목이다. nodeId는 경로 탐색 요청에 사용한다. */
@Getter
@Setter
@JsonPropertyOrder({"placeId", "nodeId", "placeName", "placeType", "verifyStatus", "geometry"})
public class KeyPlaceItem {
    private String placeId;
    private String nodeId;
    private String placeName;
    private String placeType;
    private String verifyStatus;
    private PointGeometry geometry;

    @JsonIgnore private Double longitude;

    @JsonIgnore private Double latitude;
}
