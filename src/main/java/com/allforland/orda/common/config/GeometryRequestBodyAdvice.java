package com.allforland.orda.common.config;

import com.allforland.orda.common.error.BusinessException;
import com.allforland.orda.common.error.ErrorCode;
import com.allforland.orda.domain.analysis.terrain.dto.RouteElevationProfileRequest;
import com.allforland.orda.domain.course.dto.CourseCreateRequest;
import com.allforland.orda.domain.course.dto.CourseUpdateRequest;
import java.io.ByteArrayInputStream;
import java.io.IOException;
import java.io.InputStream;
import java.lang.reflect.Type;
import org.springframework.core.MethodParameter;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpInputMessage;
import org.springframework.http.converter.HttpMessageConverter;
import org.springframework.lang.NonNull;
import org.springframework.web.bind.annotation.ControllerAdvice;
import org.springframework.web.servlet.mvc.method.annotation.RequestBodyAdviceAdapter;

/** 형상을 입력받는 코스 및 경로 고도 요청의 본문 크기를 JSON 변환 전에 제한한다. */
@ControllerAdvice
public class GeometryRequestBodyAdvice extends RequestBodyAdviceAdapter {

    private static final int MAX_BODY_BYTES = 128 * 1024;

    @Override
    public boolean supports(
            @NonNull MethodParameter methodParameter,
            @NonNull Type targetType,
            @NonNull Class<? extends HttpMessageConverter<?>> converterType) {
        return targetType == CourseCreateRequest.class
                || targetType == CourseUpdateRequest.class
                || targetType == RouteElevationProfileRequest.class;
    }

    @Override
    @NonNull
    public HttpInputMessage beforeBodyRead(
            @NonNull HttpInputMessage inputMessage,
            @NonNull MethodParameter parameter,
            @NonNull Type targetType,
            @NonNull Class<? extends HttpMessageConverter<?>> converterType)
            throws IOException {
        // Content-Length가 없어도 실제 입력을 한 바이트 더 읽어 초과를 판별한다.
        byte[] body = inputMessage.getBody().readNBytes(MAX_BODY_BYTES + 1);
        if (body.length > MAX_BODY_BYTES) {
            throw new BusinessException(ErrorCode.PAYLOAD_TOO_LARGE);
        }
        InputStream boundedBody = new ByteArrayInputStream(body);
        return new HttpInputMessage() {
            @Override
            @NonNull
            public InputStream getBody() {
                return boundedBody;
            }

            @Override
            @NonNull
            public HttpHeaders getHeaders() {
                return inputMessage.getHeaders();
            }
        };
    }
}
