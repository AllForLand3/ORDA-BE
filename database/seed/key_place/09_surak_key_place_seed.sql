-- 수락산 key_place Seed
--
-- 실제 장소 공개 좌표 또는 현재 trail_spot에서 가장 가까운 수락산 trail_node를 사용한다.
-- 0m로 일치하는 정상만 정확한 명칭과 VERIFIED를 사용하고, 나머지는 '방면/인근' 및 UNVERIFIED로 둔다.
-- 수락골과 노원골은 같은 수락산역 권역이지만 서로 다른 공개 앵커와 최단 노드로 분리한다.
-- 모든 지점은 출발/도착 구분 없이 같은 key_place 목록에서 상호 선택할 수 있다.

BEGIN;

DO $$
BEGIN
    IF (SELECT COUNT(*) FROM public.mountain WHERE mountain_id = 10 AND mountain_nm = '수락산') <> 1 THEN
        RAISE EXCEPTION '수락산(mountain_id 10)을 찾을 수 없습니다.';
    END IF;
END
$$;

SELECT pg_advisory_xact_lock(5179, 10);

INSERT INTO public.source_dataset (
    dataset_nm, origin_cd, data_type_cd, provider_nm, source_url,
    collect_de, data_ver, dataset_desc
)
VALUES (
    'ORDA 수락산 주요지점', 'TEAM', 'PLACE', 'ORDA',
    'https://www.nowon.kr/www/culture/culture4/culture4_01/info1_01.jsp',
    DATE '2026-12-01', 'v1',
    '수락산역 수락골·노원골, 장암역 석림사, 불암산역 동막골 방면과 수락산 정상, 도솔봉, 깔딱고개, 기차바위. 노원구·의정부시 공식 코스 및 현재 DB 최단 노드 검증 결과를 반영.'
)
ON CONFLICT (dataset_nm, data_ver) DO NOTHING;

DO $$
BEGIN
    IF (
        SELECT COUNT(*) FROM public.source_dataset
        WHERE dataset_nm = 'ORDA 수락산 주요지점' AND data_ver = 'v1'
    ) <> 1 THEN
        RAISE EXCEPTION '수락산 주요지점 source_dataset은 정확히 1개여야 합니다.';
    END IF;

    IF EXISTS (
        SELECT 1 FROM public.source_dataset
        WHERE dataset_nm = 'ORDA 수락산 주요지점'
          AND data_ver = 'v1'
          AND (origin_cd, data_type_cd, provider_nm)
              IS DISTINCT FROM ('TEAM'::varchar, 'PLACE'::varchar, 'ORDA'::varchar)
    ) THEN
        RAISE EXCEPTION '기존 수락산 주요지점 source_dataset 메타데이터가 충돌합니다.';
    END IF;
END
$$;

CREATE TEMP TABLE seed_key_places (
    seed_key varchar(40) PRIMARY KEY,
    place_nm varchar(120) NOT NULL UNIQUE,
    place_type_cd varchar(20) NOT NULL,
    node_id bigint NOT NULL UNIQUE,
    verify_status_cd varchar(20) NOT NULL,
    spot_id bigint,
    anchor_lon double precision,
    anchor_lat double precision,
    expected_distance_m double precision NOT NULL,
    distance_tolerance_m double precision NOT NULL DEFAULT 0.50,
    note text NOT NULL,
    CHECK ((spot_id IS NOT NULL) <> (anchor_lon IS NOT NULL OR anchor_lat IS NOT NULL)),
    CHECK ((anchor_lon IS NULL) = (anchor_lat IS NULL))
) ON COMMIT DROP;

INSERT INTO seed_key_places (
    seed_key, place_nm, place_type_cd, node_id, verify_status_cd,
    spot_id, anchor_lon, anchor_lat, expected_distance_m, distance_tolerance_m, note
)
VALUES
    ('SURAKGOL', '수락산역(수락골·벽운계곡) 방면', 'ENTRANCE', 2084, 'UNVERIFIED',
     NULL, 127.0583410, 37.6821882, 15.37, 0.50,
     '수락골의 공개 벽운마을 위치에서 수락산 node 2084가 최단. 수락산역 1번 출구 접근 방향.'),
    ('NOWONGOL', '수락산역(노원골) 방면', 'ENTRANCE', 2048, 'UNVERIFIED',
     NULL, 127.0554068, 37.6768255, 204.69, 0.50,
     '노원구 공식 안내의 수락산역 3번 출구 노원골 방향. 3번 출구 공개 위치에서 node 2048이 최단.'),
    ('JANGAM_SEOKRIMSA', '장암역(석림사) 방면', 'ENTRANCE', 1966, 'UNVERIFIED',
     NULL, 127.0665432, 37.7012714, 268.87, 0.50,
     '석림사 공개 위치에서 수락산 node 1966이 최단. 장암역에서 석림사로 접근하는 방향.'),
    ('DONGMAKGOL', '불암산역(동막골) 방면', 'ENTRANCE', 2069, 'UNVERIFIED',
     NULL, 127.0888137, 37.6792720, 334.74, 0.50,
     '노원구 동막골 자연휴양림 수락휴 공개 주차장 위치에서 node 2069가 최단. 불암산역 접근 방향이며 의정부 동막골과 구분.'),
    ('SUMMIT', '수락산 정상', 'SUMMIT', 2075, 'VERIFIED',
     3817, NULL, NULL, 0.00, 0.01,
     '현재 DB spot 3817 수락산정상과 node 2075가 0m로 정확히 일치.'),
    ('DOSOLBONG', '도솔봉 인근', 'SUMMIT', 2036, 'UNVERIFIED',
     NULL, 127.0847067, 37.6905939, 99.56, 0.50,
     '도솔봉 공개 위치에서 수락산 node 2036이 최단.'),
    ('KKALDDAK', '깔딱고개 인근', 'ETC', 2046, 'UNVERIFIED',
     NULL, 127.0763469, 37.6958253, 404.05, 0.50,
     '깔딱고개 공개 위치에서 node 2046이 최단. 현재 네트워크와 약 404m 떨어져 있어 검토 필요.'),
    ('TRAIN_ROCK', '기차바위 인근', 'VIEW', 1965, 'UNVERIFIED',
     NULL, 127.0830484, 37.7020366, 1.47, 0.50,
     '기차바위 공개 조망점 위치에서 수락산 node 1965가 최단.');

-- 현재 DB에서도 지정 노드가 각 장소의 최단 노드인지, 활성 edge가 있는지 다시 계산한다.
DO $$
DECLARE
    invalid_names text;
BEGIN
    WITH anchors AS (
        SELECT seed.*,
               CASE
                   WHEN seed.spot_id IS NOT NULL THEN spot.geom
                   ELSE ST_Transform(
                       ST_SetSRID(ST_MakePoint(seed.anchor_lon, seed.anchor_lat), 4326), 5179
                   )
               END AS anchor_geom,
               spot.mountain_id AS spot_mountain_id
        FROM seed_key_places AS seed
        LEFT JOIN public.trail_spot AS spot ON spot.spot_id = seed.spot_id
    ), checked AS (
        SELECT anchor.*,
               node.mountain_id AS node_mountain_id,
               ST_Distance(node.geom, anchor.anchor_geom) AS actual_distance_m,
               (
                   SELECT nearest.node_id
                   FROM public.trail_node AS nearest
                   WHERE nearest.mountain_id = 10
                   ORDER BY ST_Distance(nearest.geom, anchor.anchor_geom), nearest.node_id
                   LIMIT 1
               ) AS nearest_node_id,
               (
                   SELECT COUNT(*) FROM public.trail_edge AS edge
                   WHERE edge.mountain_id = 10
                     AND edge.pass_yn = 'Y'
                     AND (edge.source_node_id = anchor.node_id OR edge.target_node_id = anchor.node_id)
               ) AS active_edge_count
        FROM anchors AS anchor
        LEFT JOIN public.trail_node AS node ON node.node_id = anchor.node_id
    )
    SELECT string_agg(
               format('%s(node %s, nearest %s, distance %sm)',
                      place_nm, node_id, nearest_node_id, round(actual_distance_m::numeric, 2)),
               ', ' ORDER BY place_nm
           )
    INTO invalid_names
    FROM checked
    WHERE node_mountain_id IS DISTINCT FROM 10::bigint
       OR (spot_id IS NOT NULL AND spot_mountain_id IS DISTINCT FROM 10::bigint)
       OR nearest_node_id IS DISTINCT FROM node_id
       OR abs(actual_distance_m - expected_distance_m) > distance_tolerance_m
       OR active_edge_count = 0;

    IF invalid_names IS NOT NULL THEN
        RAISE EXCEPTION '수락산 최단 노드 검증 실패: %', invalid_names;
    END IF;
END
$$;

-- 선택한 모든 지점은 현재 수락산 주 연결요소에 있어야 한다.
DO $$
DECLARE
    invalid_components text;
BEGIN
    WITH components AS (
        SELECT component, node
        FROM pgr_connectedComponents(
            'SELECT edge_id AS id, source_node_id AS source, target_node_id AS target, '
            'length_m::float8 AS cost FROM public.trail_edge '
            'WHERE mountain_id = 10 AND pass_yn = ''Y'''
        )
    )
    SELECT string_agg(seed.place_nm, ', ' ORDER BY seed.place_nm)
    INTO invalid_components
    FROM seed_key_places AS seed
    LEFT JOIN components AS component ON component.node = seed.node_id
    WHERE component.component IS DISTINCT FROM 1932::bigint;

    IF invalid_components IS NOT NULL THEN
        RAISE EXCEPTION '수락산 주 연결요소(component 1932)에서 벗어난 지점: %', invalid_components;
    END IF;
END
$$;

-- 같은 이름의 기존 장소나 기존 노드 연결이 다르면 덮어쓰지 않는다.
DO $$
DECLARE
    conflict_names text;
BEGIN
    SELECT string_agg(seed.place_nm, ', ' ORDER BY seed.place_nm)
    INTO conflict_names
    FROM seed_key_places AS seed
    JOIN public.key_place AS existing
      ON existing.mountain_id = 10 AND existing.place_nm = seed.place_nm
    LEFT JOIN public.trail_node AS expected_node
      ON expected_node.node_id = seed.node_id AND expected_node.place_id = existing.place_id
    WHERE expected_node.node_id IS NULL
       OR existing.place_type_cd IS DISTINCT FROM seed.place_type_cd
       OR existing.verify_status_cd IS DISTINCT FROM seed.verify_status_cd
       OR existing.use_yn IS DISTINCT FROM 'Y'::bpchar
       OR ST_Distance(existing.geom, expected_node.geom) > 0.001;

    IF conflict_names IS NOT NULL THEN
        RAISE EXCEPTION '기존 수락산 key_place와 충돌: %', conflict_names;
    END IF;

    SELECT string_agg(format('%s(node %s)', seed.place_nm, seed.node_id), ', ' ORDER BY seed.place_nm)
    INTO conflict_names
    FROM seed_key_places AS seed
    JOIN public.trail_node AS node ON node.node_id = seed.node_id
    WHERE node.place_id IS NOT NULL
      AND NOT EXISTS (
          SELECT 1 FROM public.key_place AS place
          WHERE place.place_id = node.place_id
            AND place.mountain_id = 10
            AND place.place_nm = seed.place_nm
      );

    IF conflict_names IS NOT NULL THEN
        RAISE EXCEPTION '노드가 이미 다른 key_place에 연결됨: %', conflict_names;
    END IF;
END
$$;

INSERT INTO public.key_place (
    mountain_id, dataset_id, place_nm, place_type_cd, geom, verify_status_cd, use_yn
)
SELECT
    10, dataset.dataset_id, seed.place_nm, seed.place_type_cd,
    node.geom, seed.verify_status_cd, 'Y'
FROM seed_key_places AS seed
JOIN public.trail_node AS node ON node.node_id = seed.node_id
CROSS JOIN LATERAL (
    SELECT dataset_id FROM public.source_dataset
    WHERE dataset_nm = 'ORDA 수락산 주요지점' AND data_ver = 'v1'
) AS dataset
WHERE NOT EXISTS (
    SELECT 1 FROM public.key_place AS existing
    WHERE existing.mountain_id = 10 AND existing.place_nm = seed.place_nm
);

UPDATE public.trail_node AS node
SET place_id = place.place_id
FROM seed_key_places AS seed
JOIN public.key_place AS place
  ON place.mountain_id = 10 AND place.place_nm = seed.place_nm
WHERE node.node_id = seed.node_id
  AND node.place_id IS DISTINCT FROM place.place_id;

DO $$
DECLARE
    place_count integer;
    linked_count integer;
BEGIN
    SELECT COUNT(*) INTO place_count
    FROM public.key_place AS place
    JOIN seed_key_places AS seed ON seed.place_nm = place.place_nm
    WHERE place.mountain_id = 10
      AND place.dataset_id = (
          SELECT dataset_id FROM public.source_dataset
          WHERE dataset_nm = 'ORDA 수락산 주요지점' AND data_ver = 'v1'
      );

    SELECT COUNT(*) INTO linked_count
    FROM seed_key_places AS seed
    JOIN public.trail_node AS node ON node.node_id = seed.node_id
    JOIN public.key_place AS place
      ON place.place_id = node.place_id
     AND place.mountain_id = 10
     AND place.place_nm = seed.place_nm;

    IF place_count <> 8 OR linked_count <> 8 THEN
        RAISE EXCEPTION '수락산 key_place 검증 실패: place %, node 연결 %', place_count, linked_count;
    END IF;
END
$$;

COMMIT;

SELECT
    mountain.mountain_nm,
    place.place_id,
    place.place_type_cd,
    place.place_nm,
    place.verify_status_cd,
    node.node_id,
    round(ST_X(ST_Transform(node.geom, 4326))::numeric, 7) AS longitude,
    round(ST_Y(ST_Transform(node.geom, 4326))::numeric, 7) AS latitude
FROM public.key_place AS place
JOIN public.mountain AS mountain ON mountain.mountain_id = place.mountain_id
JOIN public.trail_node AS node ON node.place_id = place.place_id
WHERE place.dataset_id = (
    SELECT dataset_id FROM public.source_dataset
    WHERE dataset_nm = 'ORDA 수락산 주요지점' AND data_ver = 'v1'
)
ORDER BY place.place_type_cd, place.place_nm;
