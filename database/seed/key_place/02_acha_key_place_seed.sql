
-- =====================================================
-- 아차산 key_place Seed
--
-- 아차산: 기존 5개 + 신규 2개 = 총 7개
-- 용마산 최종 목록은 10_yongma_key_place_seed.sql에서만 관리한다.
--
-- mountain_id:
--   아차산 = 3
-- 신규 아차산 출발지 2개의 명칭은 임시 명칭
-- =====================================================

BEGIN;

-- 1. 산 확인
DO $$
BEGIN
    IF (
        SELECT COUNT(*)
        FROM public.mountain
        WHERE mountain_id = 3
          AND mountain_nm = '아차산'
    ) <> 1 THEN
        RAISE EXCEPTION
            '아차산 mountain_id가 올바르지 않습니다.';
    END IF;
END
$$;

SELECT pg_advisory_xact_lock(5179, 3);


-- 2. 데이터셋 등록
INSERT INTO public.source_dataset (
    dataset_nm,
    origin_cd,
    data_type_cd,
    provider_nm,
    source_url,
    collect_de,
    data_ver,
    dataset_desc
)
VALUES (
    'ORDA 아차·용마산 주요지점',
    'TEAM',
    'PLACE',
    'ORDA',
    'https://gil.seoul.go.kr/gil/view.do?key=2407100014&sc_gilNo=5',
    DATE '2026-11-30',
    'v1',
    '아차산 대표 등산로 출발지, 정상 및 주요 경유지. 용마산은 10_yongma Seed에서 별도 관리.'
)
ON CONFLICT (dataset_nm, data_ver) DO NOTHING;

DO $$
BEGIN
    IF (
        SELECT COUNT(*)
        FROM public.source_dataset
        WHERE dataset_nm = 'ORDA 아차·용마산 주요지점'
          AND data_ver = 'v1'
    ) <> 1 THEN
        RAISE EXCEPTION '주요지점 데이터셋이 정확히 1개여야 합니다.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM public.source_dataset
        WHERE dataset_nm = 'ORDA 아차·용마산 주요지점'
          AND data_ver = 'v1'
          AND (
              origin_cd IS DISTINCT FROM 'TEAM'
              OR data_type_cd IS DISTINCT FROM 'PLACE'
              OR provider_nm IS DISTINCT FROM 'ORDA'
          )
    ) THEN
        RAISE EXCEPTION
            '아차·용마산 v1 데이터셋의 출처 메타데이터가 Seed 계약과 다릅니다.';
    END IF;
END
$$;


-- 3. 주요지점과 노드 매핑
CREATE TEMP TABLE seed_key_places (
    seed_key VARCHAR(40) PRIMARY KEY,
    mountain_id BIGINT NOT NULL,
    place_nm VARCHAR(100) NOT NULL,
    place_type_cd VARCHAR(20) NOT NULL,
    node_id BIGINT NOT NULL UNIQUE,
    verify_status_cd VARCHAR(20) NOT NULL,
    spot_id BIGINT,
    anchor_lon DOUBLE PRECISION,
    anchor_lat DOUBLE PRECISION,
    expected_distance_m DOUBLE PRECISION NOT NULL,
    distance_tolerance_m DOUBLE PRECISION NOT NULL DEFAULT 0.20,
    note TEXT NOT NULL,
    UNIQUE (mountain_id, place_nm),
    CHECK (
        (spot_id IS NOT NULL)
        <> (anchor_lon IS NOT NULL OR anchor_lat IS NOT NULL)
    ),
    CHECK ((anchor_lon IS NULL) = (anchor_lat IS NULL))
) ON COMMIT DROP;

INSERT INTO seed_key_places (
    seed_key,
    mountain_id,
    place_nm,
    place_type_cd,
    node_id,
    verify_status_cd,
    spot_id,
    anchor_lon,
    anchor_lat,
    expected_distance_m,
    distance_tolerance_m,
    note
)
VALUES
    -- =================================================
    -- 아차산: 기존 출발지
    -- =================================================

    (
        'ACHASAN_STATION',
        3,
        '아차산역 방면',
        'ENTRANCE',
        765,
        'UNVERIFIED',
        NULL,
        127.089761,
        37.551691,
        688.44,
        0.50,
        '아차산역 방면 등산로 접속 노드'
    ),

    (
        'GWANGNARU_STATION',
        3,
        '광나루역 방면',
        'ENTRANCE',
        857,
        'UNVERIFIED',
        NULL,
        127.103570,
        37.545303,
        694.14,
        0.50,
        '광나루역 방면 등산로 접속 노드'
    ),

    -- =================================================
    -- 아차산: 신규 출발지 2개
    -- =================================================

    (
        'ACHASAN_NORTHWEST_ENTRANCE',
        3,
        '중곡동 북측 등산로 시작점',
        'ENTRANCE',
        777,
        'UNVERIFIED',
        1139,
        NULL,
        NULL,
        0.00,
        0.20,
        'spot 1139 시종점과 일치하는 node 777. 공식 명칭 확인 전 임시 이름.'
    ),

    (
        'ACHASAN_SOUTHWEST_ENTRANCE',
        3,
        '중곡동 남측 등산로 시작점',
        'ENTRANCE',
        926,
        'UNVERIFIED',
        1154,
        NULL,
        NULL,
        0.00,
        0.20,
        'spot 1154 시종점과 일치하는 node 926. 공식 명칭 확인 전 임시 이름.'
    ),

    -- =================================================
    -- 아차산: 정상 및 주요 경유지
    -- =================================================

    (
        'ACHASAN_SUMMIT',
        3,
        '아차산 정상(3보루) 인근',
        'SUMMIT',
        758,
        'UNVERIFIED',
        815,
        NULL,
        NULL,
        237.27,
        0.20,
        '아차산 3보루 원천 지점의 최근접 노드'
    ),

    (
        'ACHASAN_FOURTH_FORT',
        3,
        '아차산4보루 인근',
        'ETC',
        875,
        'UNVERIFIED',
        827,
        NULL,
        NULL,
        190.18,
        0.20,
        '아차산 4보루 원천 지점의 최근접 노드'
    ),

    (
        'SUNRISE_PLAZA',
        3,
        '해맞이광장 인근',
        'VIEW',
        760,
        'UNVERIFIED',
        801,
        NULL,
        NULL,
        48.89,
        0.20,
        '해맞이광장 원천 지점의 최근접 노드'
    );


-- 4. 산, 위치, 노드 매칭 검증
DO $$
DECLARE
    invalid_names TEXT;
BEGIN
    WITH anchors AS (
        SELECT
            s.*,
            CASE
                WHEN s.spot_id IS NOT NULL THEN sp.geom
                ELSE ST_Transform(
                    ST_SetSRID(
                        ST_MakePoint(s.anchor_lon, s.anchor_lat),
                        4326
                    ),
                    5179
                )
            END AS anchor_geom,
            sp.mountain_id AS spot_mountain_id
        FROM seed_key_places s
        LEFT JOIN public.trail_spot sp
            ON sp.spot_id = s.spot_id
    ),
    checked AS (
        SELECT
            a.*,
            n.mountain_id AS node_mountain_id,
            ST_Distance(n.geom, a.anchor_geom) AS actual_distance_m,
            (
                SELECT nn.node_id
                FROM public.trail_node nn
                WHERE nn.mountain_id = a.mountain_id
                ORDER BY
                    ST_Distance(nn.geom, a.anchor_geom),
                    nn.node_id
                LIMIT 1
            ) AS nearest_node_id,
            (
                SELECT COUNT(*)
                FROM public.trail_edge e
                WHERE e.mountain_id = a.mountain_id
                  AND e.pass_yn = 'Y'
                  AND (
                      e.source_node_id = a.node_id
                      OR e.target_node_id = a.node_id
                  )
            ) AS active_edge_count
        FROM anchors a
        LEFT JOIN public.trail_node n
            ON n.node_id = a.node_id
    )
    SELECT STRING_AGG(
        FORMAT('%s(node %s)', place_nm, node_id),
        ', ' ORDER BY place_nm
    )
    INTO invalid_names
    FROM checked
    WHERE node_mountain_id IS DISTINCT FROM mountain_id
       OR (
           spot_id IS NOT NULL
           AND spot_mountain_id IS DISTINCT FROM mountain_id
       )
       OR nearest_node_id IS DISTINCT FROM node_id
       OR actual_distance_m IS NULL
       OR ABS(actual_distance_m - expected_distance_m)
            > distance_tolerance_m
       OR active_edge_count = 0;

    IF invalid_names IS NOT NULL THEN
        RAISE EXCEPTION
            '노드 매칭 검증 실패: %',
            invalid_names;
    END IF;
END
$$;


-- 5. 기존 key_place 충돌 확인
DO $$
DECLARE
    conflicts TEXT;
BEGIN
    SELECT STRING_AGG(s.place_nm, ', ' ORDER BY s.place_nm)
    INTO conflicts
    FROM seed_key_places s
    JOIN public.key_place k
        ON k.mountain_id = s.mountain_id
       AND k.place_nm = s.place_nm
    LEFT JOIN public.trail_node n
        ON n.node_id = s.node_id
       AND n.place_id = k.place_id
    WHERE n.node_id IS NULL
       OR k.place_type_cd IS DISTINCT FROM s.place_type_cd
       OR k.verify_status_cd IS DISTINCT FROM s.verify_status_cd
       OR k.use_yn IS DISTINCT FROM 'Y'
       OR ST_Equals(k.geom, n.geom) IS NOT TRUE;

    IF conflicts IS NOT NULL THEN
        RAISE EXCEPTION
            '기존 key_place 매핑 충돌: %',
            conflicts;
    END IF;

    SELECT STRING_AGG(s.place_nm, ', ' ORDER BY s.place_nm)
    INTO conflicts
    FROM seed_key_places s
    JOIN public.trail_node n
        ON n.node_id = s.node_id
    WHERE n.place_id IS NOT NULL
      AND NOT EXISTS (
          SELECT 1
          FROM public.key_place k
          WHERE k.place_id = n.place_id
            AND k.mountain_id = s.mountain_id
            AND k.place_nm = s.place_nm
      );

    IF conflicts IS NOT NULL THEN
        RAISE EXCEPTION
            '이미 다른 주요지점에 연결된 노드: %',
            conflicts;
    END IF;
END
$$;


-- 6. key_place INSERT
INSERT INTO public.key_place (
    mountain_id,
    dataset_id,
    place_nm,
    place_type_cd,
    geom,
    verify_status_cd,
    use_yn
)
SELECT
    s.mountain_id,
    d.dataset_id,
    s.place_nm,
    s.place_type_cd,
    n.geom,
    s.verify_status_cd,
    'Y'
FROM seed_key_places s
JOIN public.trail_node n
    ON n.node_id = s.node_id
CROSS JOIN (
    SELECT dataset_id
    FROM public.source_dataset
    WHERE dataset_nm = 'ORDA 아차·용마산 주요지점'
      AND data_ver = 'v1'
) d
WHERE NOT EXISTS (
    SELECT 1
    FROM public.key_place k
    WHERE k.mountain_id = s.mountain_id
      AND k.place_nm = s.place_nm
);


-- 7. trail_node 연결
UPDATE public.trail_node n
SET place_id = k.place_id
FROM seed_key_places s
JOIN public.key_place k
    ON k.mountain_id = s.mountain_id
   AND k.place_nm = s.place_nm
WHERE n.node_id = s.node_id
  AND n.mountain_id = s.mountain_id
  AND n.place_id IS DISTINCT FROM k.place_id;


-- 8. 최종 검증
DO $$
DECLARE
    place_count INTEGER;
    linked_count INTEGER;
    achasan_count INTEGER;
BEGIN
    SELECT COUNT(*)
    INTO place_count
    FROM seed_key_places s
    JOIN public.key_place k
        ON k.mountain_id = s.mountain_id
       AND k.place_nm = s.place_nm
    WHERE k.dataset_id = (
        SELECT dataset_id
        FROM public.source_dataset
        WHERE dataset_nm = 'ORDA 아차·용마산 주요지점'
          AND data_ver = 'v1'
    );

    SELECT COUNT(*)
    INTO linked_count
    FROM seed_key_places s
    JOIN public.trail_node n
        ON n.node_id = s.node_id
    JOIN public.key_place k
        ON k.place_id = n.place_id
       AND k.mountain_id = s.mountain_id
       AND k.place_nm = s.place_nm;

    SELECT COUNT(*) INTO achasan_count
    FROM seed_key_places WHERE mountain_id = 3;

    IF place_count <> 7
       OR linked_count <> 7
       OR achasan_count <> 7
    THEN
        RAISE EXCEPTION
            '아차산 Seed 검증 실패: 주요지점 %, 연결 %, 아차산 %',
            place_count,
            linked_count,
            achasan_count;
    END IF;
END
$$;

-- 9. 등록 결과 조회
SELECT
    m.mountain_nm,
    k.place_id,
    k.place_nm,
    k.place_type_cd,
    n.node_id,
    k.verify_status_cd,
    ROUND(
        ST_X(ST_Transform(n.geom, 4326))::numeric,
        7
    ) AS longitude,
    ROUND(
        ST_Y(ST_Transform(n.geom, 4326))::numeric,
        7
    ) AS latitude
FROM public.key_place k
JOIN seed_key_places s
    ON s.mountain_id = k.mountain_id
   AND s.place_nm = k.place_nm
JOIN public.mountain m
    ON m.mountain_id = k.mountain_id
JOIN public.trail_node n
    ON n.place_id = k.place_id
   AND n.node_id = s.node_id
WHERE k.place_type_cd = s.place_type_cd
  AND k.verify_status_cd = s.verify_status_cd
  AND k.use_yn = 'Y'
ORDER BY
    m.mountain_id,
    k.place_type_cd,
    k.place_nm;

COMMIT;
