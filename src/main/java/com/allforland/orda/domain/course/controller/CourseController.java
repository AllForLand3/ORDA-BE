package com.allforland.orda.domain.course.controller;

import com.allforland.orda.common.dto.PageResponse;
import com.allforland.orda.common.error.BusinessException;
import com.allforland.orda.common.error.ErrorCode;
import com.allforland.orda.domain.course.dto.CourseCreateRequest;
import com.allforland.orda.domain.course.dto.CourseDetailResponse;
import com.allforland.orda.domain.course.dto.CourseListItemResponse;
import com.allforland.orda.domain.course.dto.CourseUpdateRequest;
import com.allforland.orda.domain.course.service.CourseEditTagService;
import com.allforland.orda.domain.course.service.CourseGeoJsonWriter;
import com.allforland.orda.domain.course.service.CourseService;
import java.io.IOException;
import java.net.URI;
import java.nio.charset.StandardCharsets;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.http.CacheControl;
import org.springframework.http.ContentDisposition;
import org.springframework.http.HttpHeaders;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.servlet.support.ServletUriComponentsBuilder;

/** 코스 조회, 저장, 수정, 삭제 및 내보내기 요청을 처리한다. */
@RestController
@RequiredArgsConstructor
@RequestMapping("/courses")
public class CourseController {
    private final CourseService service;
    private final CourseEditTagService editTags;
    private final CourseGeoJsonWriter geoJsonWriter;

    /** 현재 사용자의 미삭제 코스를 페이지당 최대 9개 조회한다. 페이지 번호는 0부터 시작한다. */
    @GetMapping
    public ResponseEntity<PageResponse<CourseListItemResponse>> list(
            @RequestParam(value = "page", defaultValue = "0") int page) {
        return ResponseEntity.ok().cacheControl(CacheControl.noStore()).body(service.list(page));
    }

    /** 코스 형상을 등록하고 상세 응답과 ETag를 반환한다. */
    @PostMapping
    public ResponseEntity<CourseDetailResponse> create(@RequestBody CourseCreateRequest request) {
        CourseDetailResponse course = service.create(request);
        URI location =
                ServletUriComponentsBuilder.fromCurrentRequest()
                        .path("/{courseId}")
                        .buildAndExpand(course.courseId())
                        .toUri();
        return ResponseEntity.created(location)
                .cacheControl(CacheControl.noStore())
                .eTag(editTags.tag(course))
                .body(course);
    }

    /** 코스 편집에 필요한 상세 정보와 ETag를 조회한다. */
    @GetMapping("/{courseId}")
    public ResponseEntity<CourseDetailResponse> get(@PathVariable String courseId) {
        CourseDetailResponse course = service.get(courseId);
        return ResponseEntity.ok()
                .cacheControl(CacheControl.noStore())
                .eTag(editTags.tag(course))
                .body(course);
    }

    /** 현재 사용자가 소유한 코스를 조회해 GeoJSON 파일로 반환한다. */
    @GetMapping(value = "/{courseId}/export", produces = "application/geo+json")
    public ResponseEntity<byte[]> export(@PathVariable String courseId) throws IOException {
        CourseGeoJsonWriter.GeoJsonFile file = geoJsonWriter.write(service.get(courseId));
        ContentDisposition disposition =
                ContentDisposition.attachment()
                        .filename(file.filename(), StandardCharsets.UTF_8)
                        .build();
        return ResponseEntity.ok()
                .cacheControl(CacheControl.noStore().cachePrivate())
                .headers(headers -> headers.setContentDisposition(disposition))
                .body(file.content());
    }

    /** 코스 이름, 메모 또는 형상을 부분 수정한다. */
    @PatchMapping("/{courseId}")
    public ResponseEntity<CourseDetailResponse> update(
            @PathVariable String courseId,
            @RequestBody CourseUpdateRequest request,
            @RequestHeader HttpHeaders headers) {
        CourseDetailResponse course = service.update(courseId, request, ifMatch(headers));
        return ResponseEntity.ok()
                .cacheControl(CacheControl.noStore())
                .eTag(editTags.tag(course))
                .body(course);
    }

    /** If-Match를 확인하고 코스를 논리 삭제한다. */
    @DeleteMapping("/{courseId}")
    public ResponseEntity<Void> delete(
            @PathVariable String courseId, @RequestHeader HttpHeaders headers) {
        service.delete(courseId, ifMatch(headers));
        return ResponseEntity.noContent().cacheControl(CacheControl.noStore()).build();
    }

    /** 요청에서 단일 If-Match 값을 읽는다. */
    private String ifMatch(HttpHeaders headers) {
        List<String> values = headers.get(HttpHeaders.IF_MATCH);
        if (values == null || values.isEmpty()) {
            return null;
        }
        if (values.size() != 1) {
            throw new BusinessException(ErrorCode.INVALID_REQUEST);
        }
        return values.get(0);
    }
}
