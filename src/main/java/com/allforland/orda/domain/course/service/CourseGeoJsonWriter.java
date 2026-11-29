package com.allforland.orda.domain.course.service;

import com.allforland.orda.domain.course.dto.CourseDetailResponse;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.math.BigDecimal;
import org.geotools.api.feature.simple.SimpleFeatureType;
import org.geotools.data.geojson.GeoJSONWriter;
import org.geotools.feature.simple.SimpleFeatureBuilder;
import org.geotools.feature.simple.SimpleFeatureTypeBuilder;
import org.geotools.referencing.crs.DefaultGeographicCRS;
import org.locationtech.jts.geom.Coordinate;
import org.locationtech.jts.geom.GeometryFactory;
import org.locationtech.jts.geom.LineString;
import org.springframework.stereotype.Component;

/** 저장 코스의 WGS 84 경로와 공개할 속성을 단일 GeoJSON Feature로 직렬화한다. */
@Component
public class CourseGeoJsonWriter {
    private static final GeometryFactory GEOMETRY_FACTORY = new GeometryFactory();
    private static final SimpleFeatureType COURSE_TYPE = createCourseType();

    /** 상세 조회에서 변환한 경도·위도 좌표를 그대로 사용해 UTF-8 파일을 만든다. */
    public GeoJsonFile write(CourseDetailResponse course) throws IOException {
        Coordinate[] coordinates =
                course.geometry().coordinates().stream()
                        .map(point -> new Coordinate(point.get(0), point.get(1)))
                        .toArray(Coordinate[]::new);

        SimpleFeatureBuilder feature = new SimpleFeatureBuilder(COURSE_TYPE);
        feature.set("geometry", GEOMETRY_FACTORY.createLineString(coordinates));
        feature.set("courseName", course.courseName());
        feature.set("lengthM", course.lengthM());

        ByteArrayOutputStream output = new ByteArrayOutputStream();
        try (GeoJSONWriter writer = new GeoJSONWriter(output)) {
            writer.setSingleFeature(true);
            // 코스 상세 조회와 같은 소수점 정밀도로 내보낸다.
            writer.setMaxDecimals(15);
            writer.setEncodeFeatureCollectionCRS(false);
            writer.write(feature.buildFeature(null));
        }
        return new GeoJsonFile(filename(course), output.toByteArray());
    }

    /** 코스 이름을 다운로드 파일명으로 정리하고, 이름이 비면 코스 ID를 사용한다. */
    private static String filename(CourseDetailResponse course) {
        String fallback = "course-" + course.courseId() + ".geojson";
        String name =
                course.courseName()
                        .replaceAll("[\\p{Cntrl}\\\\/:*?\"<>|]", "_")
                        .strip()
                        .replaceFirst("(?i)\\.geojson$", "")
                        .replaceFirst("[.\\s]+$", "");
        return name.isBlank() ? fallback : name + ".geojson";
    }

    private static SimpleFeatureType createCourseType() {
        SimpleFeatureTypeBuilder type = new SimpleFeatureTypeBuilder();
        type.setName("course");
        type.setCRS(DefaultGeographicCRS.WGS84);
        type.add("geometry", LineString.class);
        type.add("courseName", String.class);
        type.add("lengthM", BigDecimal.class);
        return type.buildFeatureType();
    }

    /** 다운로드 응답에 사용할 파일명과 GeoJSON 바이트다. */
    public record GeoJsonFile(String filename, byte[] content) {}
}
