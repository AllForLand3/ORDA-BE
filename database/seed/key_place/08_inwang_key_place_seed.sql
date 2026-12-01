BEGIN;

-- 인왕산 주요지점 Seed
-- 현재 gwanak_dev 검증(2026-11-30)을 기준으로 한다.
-- VERIFIED: 위치와 정상까지의 현재 네트워크 경로를 함께 확인했다.
-- UNVERIFIED: 위치는 확인했지만 네트워크 단절 또는 대표 노드 오차가 남아 있다.

DO $$
BEGIN
    IF (SELECT COUNT(*) FROM public.mountain WHERE mountain_nm = '인왕산') <> 1 THEN
        RAISE EXCEPTION 'mountain_nm=인왕산 행은 정확히 1개여야 합니다.';
    END IF;
END
$$;

-- 이 Seed의 초기 적용본에서 대표 노드 위치를 정확한 장소명처럼 표기한 경우만 정정한다.
-- 다른 데이터셋의 동명 장소는 변경하지 않는다.
UPDATE public.key_place AS place
SET place_nm = '범바위 인근'
FROM public.source_dataset AS dataset,
     public.trail_node AS node
WHERE place.dataset_id = dataset.dataset_id
  AND dataset.dataset_nm = 'ORDA 인왕산 주요지점'
  AND dataset.data_ver = 'v1'
  AND place.place_nm = '범바위'
  AND node.node_id = 1925
  AND node.place_id = place.place_id
  AND ST_Distance(place.geom, node.geom) <= 0.001
  AND NOT EXISTS (
      SELECT 1
      FROM public.key_place AS target
      WHERE target.mountain_id = place.mountain_id
        AND target.place_nm = '범바위 인근'
  );

SELECT pg_advisory_xact_lock(
    5179,
    (SELECT mountain_id::integer FROM public.mountain WHERE mountain_nm = '인왕산')
);

INSERT INTO public.source_dataset (
    dataset_nm, origin_cd, data_type_cd, provider_nm, source_url,
    collect_de, data_ver, dataset_desc
)
VALUES (
    'ORDA 인왕산 주요지점', 'TEAM', 'PLACE', 'ORDA',
    'https://seoulhiking.or.kr/data/mountain_pdf/note_20250520102850103_01.pdf',
    DATE '2026-11-30', 'v1',
    '인왕산 대표 출발지 5곳과 정상·범바위. 서울시·서울관광재단 코스 및 현재 DB 노드/연결요소 검증 결과를 반영.'
)
ON CONFLICT (dataset_nm, data_ver) DO NOTHING;

DO $$
BEGIN
    IF (
        SELECT COUNT(*)
        FROM public.source_dataset
        WHERE dataset_nm = 'ORDA 인왕산 주요지점' AND data_ver = 'v1'
    ) <> 1 THEN
        RAISE EXCEPTION '인왕산 주요지점 source_dataset은 정확히 1개여야 합니다.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM public.source_dataset
        WHERE dataset_nm = 'ORDA 인왕산 주요지점'
          AND data_ver = 'v1'
          AND (origin_cd, data_type_cd, provider_nm)
              IS DISTINCT FROM ('TEAM'::varchar, 'PLACE'::varchar, 'ORDA'::varchar)
    ) THEN
        RAISE EXCEPTION '기존 인왕산 주요지점 source_dataset 메타데이터가 충돌합니다.';
    END IF;
END
$$;

CREATE TEMP TABLE seed_key_places (
    place_key varchar(30) PRIMARY KEY,
    place_nm varchar(100) NOT NULL UNIQUE,
    place_type_cd varchar(20) NOT NULL,
    node_id bigint NOT NULL UNIQUE,
    verify_status_cd varchar(20) NOT NULL,
    expected_spot_id bigint,
    external_longitude double precision,
    external_latitude double precision,
    max_distance_m double precision,
    route_to_summit_required_yn char(1) NOT NULL,
    mapping_note text NOT NULL
) ON COMMIT DROP;

INSERT INTO seed_key_places VALUES
    ('SAJIK', '사직공원(경복궁역) 방면', 'ENTRANCE', 1864, 'UNVERIFIED',
     3497, NULL, NULL, 1.0, 'N',
     'spot 3497 시종점·단군신전과 0m. 사직동구간에 연결되지만 component 2로 정상과 단절.'),
    ('DONGNIMMUN', '독립문역 방면', 'ENTRANCE', 1872, 'UNVERIFIED',
     3477, NULL, NULL, 1.0, 'N',
     'spot 3477 시종점·무악동지하수와 0m. 무악동구간에 연결되지만 component 3으로 정상과 단절.'),
    ('YOON_DONG_JU', '윤동주문학관(창의문) 방면', 'ENTRANCE', 1861, 'VERIFIED',
     NULL, 126.967068, 37.592098, 50.0, 'Y',
     '공개 위치에서 44.75m. component 1이며 정상까지 경로 1,470.70m 확인.'),
    ('HONGJIMUN', '홍지문(홍제역 방면)', 'ENTRANCE', 1911, 'VERIFIED',
     3451, NULL, NULL, 1.0, 'Y',
     'spot 3451 홍지문옆과 0m. component 1이며 정상까지 경로 1,933.10m 확인.'),
    ('SUSEONGDONG', '수성동계곡 방면', 'ENTRANCE', 1888, 'UNVERIFIED',
     NULL, 126.9628389, 37.5822833, 110.0, 'N',
     '서울시 생태조사 공개 위치에서 98.66m. component 2로 정상과 단절.'),
    ('SUMMIT', '인왕산 정상', 'SUMMIT', 1875, 'VERIFIED',
     3457, NULL, NULL, 1.0, 'Y',
     'spot 3457 인왕산정상과 0m. component 1.'),
    ('BEOMBAWI', '범바위 인근', 'VIEW', 1925, 'UNVERIFIED',
     NULL, NULL, NULL, NULL, 'Y',
     '공식 코스상 정상 남쪽 약 0.45~0.50km. edge 2902 내부에 노드가 없어 정상에서 경로 307m인 연결 node 1925를 대표 사용.');

-- 노드 소속과 활성 edge를 검증한다.
DO $$
DECLARE
    mountain_id_value bigint;
    invalid_names text;
BEGIN
    SELECT mountain_id INTO STRICT mountain_id_value
    FROM public.mountain WHERE mountain_nm = '인왕산';

    SELECT string_agg(seed.place_nm, ', ' ORDER BY seed.place_nm)
    INTO invalid_names
    FROM seed_key_places AS seed
    LEFT JOIN public.trail_node AS node
      ON node.node_id = seed.node_id AND node.mountain_id = mountain_id_value
    WHERE node.node_id IS NULL
       OR COALESCE(node.edge_cnt, 0) = 0
       OR NOT EXISTS (
            SELECT 1 FROM public.trail_edge AS edge
            WHERE edge.mountain_id = mountain_id_value
              AND edge.pass_yn = 'Y'
              AND seed.node_id IN (edge.source_node_id, edge.target_node_id)
       );

    IF invalid_names IS NOT NULL THEN
        RAISE EXCEPTION '인왕산 활성 네트워크 노드가 아닌 매핑: %', invalid_names;
    END IF;
END
$$;

-- trail_spot 기반 매핑의 거리와 산 소속을 검증한다.
DO $$
DECLARE
    mountain_id_value bigint;
    invalid_names text;
BEGIN
    SELECT mountain_id INTO STRICT mountain_id_value
    FROM public.mountain WHERE mountain_nm = '인왕산';

    SELECT string_agg(seed.place_nm, ', ' ORDER BY seed.place_nm)
    INTO invalid_names
    FROM seed_key_places AS seed
    LEFT JOIN public.trail_spot AS spot
      ON spot.spot_id = seed.expected_spot_id
     AND spot.mountain_id = mountain_id_value
    JOIN public.trail_node AS node ON node.node_id = seed.node_id
    WHERE seed.expected_spot_id IS NOT NULL
      AND (spot.spot_id IS NULL OR ST_Distance(spot.geom, node.geom) > seed.max_distance_m);

    IF invalid_names IS NOT NULL THEN
        RAISE EXCEPTION 'trail_spot 검증 실패: %', invalid_names;
    END IF;
END
$$;

-- 외부 좌표 기반 매핑의 거리를 검증한다.
DO $$
DECLARE
    invalid_names text;
BEGIN
    SELECT string_agg(seed.place_nm, ', ' ORDER BY seed.place_nm)
    INTO invalid_names
    FROM seed_key_places AS seed
    JOIN public.trail_node AS node ON node.node_id = seed.node_id
    WHERE seed.external_longitude IS NOT NULL
      AND ST_Distance(
            node.geom,
            ST_Transform(
                ST_SetSRID(ST_MakePoint(seed.external_longitude, seed.external_latitude), 4326),
                5179
            )
          ) > seed.max_distance_m;

    IF invalid_names IS NOT NULL THEN
        RAISE EXCEPTION '외부 위치 허용 거리 초과: %', invalid_names;
    END IF;
END
$$;

-- VERIFIED 및 범바위 대표 노드는 정상까지 경로가 있어야 한다.
DO $$
DECLARE
    mountain_id_value bigint;
    invalid_names text;
BEGIN
    SELECT mountain_id INTO STRICT mountain_id_value
    FROM public.mountain WHERE mountain_nm = '인왕산';

    SELECT string_agg(seed.place_nm, ', ' ORDER BY seed.place_nm)
    INTO invalid_names
    FROM seed_key_places AS seed
    WHERE seed.route_to_summit_required_yn = 'Y'
      AND seed.node_id <> 1875
      AND NOT EXISTS (
          SELECT 1
          FROM pgr_dijkstra(
              format(
                  'SELECT edge_id AS id, source_node_id AS source,
                          target_node_id AS target, length_m::float8 AS cost
                   FROM public.trail_edge
                   WHERE mountain_id = %s AND pass_yn = ''Y''',
                  mountain_id_value
              ),
              seed.node_id, 1875, false
          ) AS route
          WHERE route.edge <> -1
      );

    IF invalid_names IS NOT NULL THEN
        RAISE EXCEPTION '정상까지 경로가 없는 검증 대상: %', invalid_names;
    END IF;
END
$$;

-- 기존 동일 이름 행은 같은 유형·상태·위치일 때만 재사용한다.
DO $$
DECLARE
    conflict_names text;
BEGIN
    SELECT string_agg(seed.place_nm, ', ' ORDER BY seed.place_nm)
    INTO conflict_names
    FROM seed_key_places AS seed
    JOIN public.mountain AS mountain ON mountain.mountain_nm = '인왕산'
    JOIN public.key_place AS existing
      ON existing.mountain_id = mountain.mountain_id
     AND existing.place_nm = seed.place_nm
    JOIN public.trail_node AS node ON node.node_id = seed.node_id
    WHERE existing.place_type_cd IS DISTINCT FROM seed.place_type_cd
       OR existing.verify_status_cd IS DISTINCT FROM seed.verify_status_cd
       OR existing.use_yn IS DISTINCT FROM 'Y'
       OR ST_Distance(existing.geom, node.geom) > 0.001;

    IF conflict_names IS NOT NULL THEN
        RAISE EXCEPTION '기존 key_place와 충돌: %', conflict_names;
    END IF;

    IF EXISTS (
        SELECT 1
        FROM public.key_place AS existing
        JOIN public.mountain AS mountain ON mountain.mountain_id = existing.mountain_id
        WHERE mountain.mountain_nm = '인왕산'
          AND existing.place_nm IN (SELECT place_nm FROM seed_key_places)
        GROUP BY existing.place_nm HAVING COUNT(*) > 1
    ) THEN
        RAISE EXCEPTION '인왕산 key_place에 같은 이름의 중복 행이 있습니다.';
    END IF;
END
$$;

INSERT INTO public.key_place (
    mountain_id, dataset_id, place_nm, place_type_cd, geom, verify_status_cd, use_yn
)
SELECT
    mountain.mountain_id, dataset.dataset_id, seed.place_nm, seed.place_type_cd,
    node.geom, seed.verify_status_cd, 'Y'
FROM seed_key_places AS seed
JOIN public.trail_node AS node ON node.node_id = seed.node_id
JOIN public.mountain AS mountain ON mountain.mountain_id = node.mountain_id
JOIN public.source_dataset AS dataset
  ON dataset.dataset_nm = 'ORDA 인왕산 주요지점' AND dataset.data_ver = 'v1'
WHERE mountain.mountain_nm = '인왕산'
  AND NOT EXISTS (
      SELECT 1 FROM public.key_place AS existing
      WHERE existing.mountain_id = mountain.mountain_id
        AND existing.place_nm = seed.place_nm
  )
ORDER BY seed.place_key;

-- 다른 key_place가 연결된 노드는 덮어쓰지 않는다.
DO $$
DECLARE
    conflict_names text;
BEGIN
    SELECT string_agg(seed.place_nm, ', ' ORDER BY seed.place_nm)
    INTO conflict_names
    FROM seed_key_places AS seed
    JOIN public.trail_node AS node ON node.node_id = seed.node_id
    JOIN public.key_place AS expected
      ON expected.mountain_id = node.mountain_id AND expected.place_nm = seed.place_nm
    WHERE node.place_id IS NOT NULL AND node.place_id <> expected.place_id;

    IF conflict_names IS NOT NULL THEN
        RAISE EXCEPTION '노드가 이미 다른 key_place에 연결됨: %', conflict_names;
    END IF;
END
$$;

UPDATE public.trail_node AS node
SET place_id = place.place_id
FROM seed_key_places AS seed
JOIN public.mountain AS mountain ON mountain.mountain_nm = '인왕산'
JOIN public.key_place AS place
  ON place.mountain_id = mountain.mountain_id AND place.place_nm = seed.place_nm
WHERE node.node_id = seed.node_id
  AND node.mountain_id = mountain.mountain_id
  AND node.place_id IS DISTINCT FROM place.place_id;

DO $$
DECLARE
    place_count integer;
    linked_count integer;
BEGIN
    SELECT COUNT(*) INTO place_count
    FROM public.key_place AS place
    JOIN public.mountain AS mountain ON mountain.mountain_id = place.mountain_id
    WHERE mountain.mountain_nm = '인왕산'
      AND place.place_nm IN (SELECT place_nm FROM seed_key_places)
      AND place.use_yn = 'Y';

    SELECT COUNT(*) INTO linked_count
    FROM seed_key_places AS seed
    JOIN public.trail_node AS node ON node.node_id = seed.node_id
    JOIN public.key_place AS place
      ON place.place_id = node.place_id AND place.place_nm = seed.place_nm;

    IF place_count <> 7 OR linked_count <> 7 THEN
        RAISE EXCEPTION '인왕산 key_place 검증 실패: place %, node 연결 %', place_count, linked_count;
    END IF;
END
$$;

COMMIT;

SELECT
    mountain.mountain_nm, place.place_id, place.place_type_cd, place.place_nm,
    place.verify_status_cd, node.node_id, node.component_no, node.edge_cnt,
    ST_X(ST_Transform(node.geom, 4326)) AS longitude,
    ST_Y(ST_Transform(node.geom, 4326)) AS latitude
FROM public.key_place AS place
JOIN public.mountain AS mountain ON mountain.mountain_id = place.mountain_id
JOIN public.trail_node AS node ON node.place_id = place.place_id
WHERE mountain.mountain_nm = '인왕산'
  AND place.dataset_id = (
      SELECT dataset_id FROM public.source_dataset
      WHERE dataset_nm = 'ORDA 인왕산 주요지점' AND data_ver = 'v1'
  )
ORDER BY place.place_type_cd, place.place_nm;
