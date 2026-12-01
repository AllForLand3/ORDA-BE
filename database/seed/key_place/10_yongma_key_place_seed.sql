-- 용마산 key_place 보완 Seed
--
-- 기존 'ORDA 아차·용마산 주요지점' Seed의 용마산역·용마폭포공원·용마봉을 재사용한다.
-- 사가정공원과 긴고랑길은 공개 위치에서 가장 가까운 용마산 trail_node를 추가한다.
-- 아차산생태공원은 용마산 최단 노드가 약 2km 떨어지고 긴고랑길과 같은 node 2169로 수렴한다.
-- 실제 위치가 아차산 네트워크에 있으므로 용마산에 중복·가상 연결하지 않고 기존 아차산역 방면을 유지한다.
-- 모든 용마산 지점은 출발/도착 구분 없이 같은 key_place 목록에서 상호 선택할 수 있다.

BEGIN;

DO $$
BEGIN
    IF (SELECT COUNT(*) FROM public.mountain WHERE mountain_id = 11 AND mountain_nm = '용마산') <> 1 THEN
        RAISE EXCEPTION '용마산(mountain_id 11)을 찾을 수 없습니다.';
    END IF;
END
$$;

SELECT pg_advisory_xact_lock(5179, 11);

-- 선행 Seed의 용마산 지점이 기대한 노드에 그대로 연결되어 있는지 확인한다.
DO $$
DECLARE
    invalid_names text;
BEGIN
    WITH expected(place_nm, node_id, place_type_cd) AS (
        VALUES
            ('용마폭포공원 방면'::varchar, 2140::bigint, 'ENTRANCE'::varchar),
            ('용마산역 방면'::varchar, 2165::bigint, 'ENTRANCE'::varchar),
            ('용마봉 인근'::varchar, 2172::bigint, 'SUMMIT'::varchar)
    )
    SELECT string_agg(expected.place_nm, ', ' ORDER BY expected.place_nm)
    INTO invalid_names
    FROM expected
    LEFT JOIN public.key_place AS place
      ON place.mountain_id = 11
     AND place.place_nm = expected.place_nm
     AND place.place_type_cd = expected.place_type_cd
     AND place.use_yn = 'Y'
    LEFT JOIN public.trail_node AS node
      ON node.node_id = expected.node_id
     AND node.mountain_id = 11
     AND node.place_id = place.place_id
    WHERE node.node_id IS NULL;

    IF invalid_names IS NOT NULL THEN
        RAISE EXCEPTION '선행 아차·용마산 Seed를 먼저 적용해야 합니다: %', invalid_names;
    END IF;
END
$$;

INSERT INTO public.source_dataset (
    dataset_nm, origin_cd, data_type_cd, provider_nm, source_url,
    collect_de, data_ver, dataset_desc
)
VALUES (
    'ORDA 용마산 추가지점', 'TEAM', 'PLACE', 'ORDA',
    'https://parks.seoul.go.kr/park/detailView.do?pIdx=102',
    DATE '2026-12-01', 'v1',
    '기존 아차·용마산 주요지점 Seed를 보완하는 사가정공원·긴고랑길 방향과 용마산 스카이워크. 서울시 공식 공원·산책로 안내 및 현재 DB 최단 노드 검증 결과를 반영.'
)
ON CONFLICT (dataset_nm, data_ver) DO NOTHING;

DO $$
BEGIN
    IF (
        SELECT COUNT(*) FROM public.source_dataset
        WHERE dataset_nm = 'ORDA 용마산 추가지점' AND data_ver = 'v1'
    ) <> 1 THEN
        RAISE EXCEPTION '용마산 추가지점 source_dataset은 정확히 1개여야 합니다.';
    END IF;

    IF EXISTS (
        SELECT 1 FROM public.source_dataset
        WHERE dataset_nm = 'ORDA 용마산 추가지점'
          AND data_ver = 'v1'
          AND (origin_cd, data_type_cd, provider_nm)
              IS DISTINCT FROM ('TEAM'::varchar, 'PLACE'::varchar, 'ORDA'::varchar)
    ) THEN
        RAISE EXCEPTION '기존 용마산 추가지점 source_dataset 메타데이터가 충돌합니다.';
    END IF;
END
$$;

CREATE TEMP TABLE seed_key_places (
    seed_key varchar(40) PRIMARY KEY,
    place_nm varchar(120) NOT NULL UNIQUE,
    place_type_cd varchar(20) NOT NULL,
    node_id bigint NOT NULL UNIQUE,
    anchor_lon double precision NOT NULL,
    anchor_lat double precision NOT NULL,
    expected_distance_m double precision NOT NULL,
    distance_tolerance_m double precision NOT NULL DEFAULT 0.50,
    note text NOT NULL
) ON COMMIT DROP;

INSERT INTO seed_key_places (
    seed_key, place_nm, place_type_cd, node_id,
    anchor_lon, anchor_lat, expected_distance_m, distance_tolerance_m, note
)
VALUES
    ('SAGAJEONG_PARK', '사가정역(사가정공원) 방면', 'ENTRANCE', 2101,
     127.0969027, 37.5792595, 14.49, 0.50,
     '사가정공원 진입부의 공개 사가정 정자 위치에서 용마산 node 2101이 최단. 사가정역 4번 출구 접근 방향.'),
    ('JUNGGOK_GINGORANG', '중곡역(긴고랑길) 방면', 'ENTRANCE', 2169,
     127.0962803, 37.5628713, 712.72, 0.50,
     '긴고랑길 산측 공개 공원 위치에서 용마산 node 2169가 최단. 현재 네트워크와 거리가 있어 검토 필요.'),
    ('SKYWALK', '용마산 스카이워크 인근', 'VIEW', 2161,
     127.1032831, 37.5828960, 374.97, 0.50,
     '용마산 스카이워크 공개 위치에서 용마산 node 2161이 최단. 현재 네트워크와 거리가 있어 인근으로 표기.');

-- 현재 DB에서도 지정 노드가 각 장소의 최단 노드인지, 활성 edge가 있는지 다시 계산한다.
DO $$
DECLARE
    invalid_names text;
BEGIN
    WITH checked AS (
        SELECT seed.*,
               node.mountain_id,
               ST_Distance(
                   node.geom,
                   ST_Transform(ST_SetSRID(ST_MakePoint(seed.anchor_lon, seed.anchor_lat), 4326), 5179)
               ) AS actual_distance_m,
               (
                   SELECT nearest.node_id FROM public.trail_node AS nearest
                   WHERE nearest.mountain_id = 11
                   ORDER BY ST_Distance(
                                nearest.geom,
                                ST_Transform(ST_SetSRID(ST_MakePoint(seed.anchor_lon, seed.anchor_lat), 4326), 5179)
                            ), nearest.node_id
                   LIMIT 1
               ) AS nearest_node_id,
               (
                   SELECT COUNT(*) FROM public.trail_edge AS edge
                   WHERE edge.mountain_id = 11
                     AND edge.pass_yn = 'Y'
                     AND (edge.source_node_id = seed.node_id OR edge.target_node_id = seed.node_id)
               ) AS active_edge_count
        FROM seed_key_places AS seed
        LEFT JOIN public.trail_node AS node ON node.node_id = seed.node_id
    )
    SELECT string_agg(
               format('%s(node %s, nearest %s, distance %sm)',
                      place_nm, node_id, nearest_node_id, round(actual_distance_m::numeric, 2)),
               ', ' ORDER BY place_nm
           )
    INTO invalid_names
    FROM checked
    WHERE mountain_id IS DISTINCT FROM 11::bigint
       OR nearest_node_id IS DISTINCT FROM node_id
       OR abs(actual_distance_m - expected_distance_m) > distance_tolerance_m
       OR active_edge_count = 0;

    IF invalid_names IS NOT NULL THEN
        RAISE EXCEPTION '용마산 최단 노드 검증 실패: %', invalid_names;
    END IF;
END
$$;

-- 신규 지점과 기존 용마산 선택 지점은 모두 같은 활성 연결요소에 있어야 한다.
DO $$
DECLARE
    invalid_components text;
BEGIN
    WITH selected_nodes(node_id, place_nm) AS (
        SELECT node_id, place_nm FROM seed_key_places
        UNION ALL VALUES
            (2140::bigint, '용마폭포공원 방면'::varchar),
            (2165::bigint, '용마산역 방면'::varchar),
            (2172::bigint, '용마봉 인근'::varchar)
    ), components AS (
        SELECT component, node
        FROM pgr_connectedComponents(
            'SELECT edge_id AS id, source_node_id AS source, target_node_id AS target, '
            'length_m::float8 AS cost FROM public.trail_edge '
            'WHERE mountain_id = 11 AND pass_yn = ''Y'''
        )
    )
    SELECT string_agg(selected.place_nm, ', ' ORDER BY selected.place_nm)
    INTO invalid_components
    FROM selected_nodes AS selected
    LEFT JOIN components AS component ON component.node = selected.node_id
    WHERE component.component IS DISTINCT FROM 2088::bigint;

    IF invalid_components IS NOT NULL THEN
        RAISE EXCEPTION '용마산 주 연결요소(component 2088)에서 벗어난 지점: %', invalid_components;
    END IF;
END
$$;

-- 아차산생태공원을 용마산 node 2169에 중복 연결하지 않도록 현재 구조를 검증한다.
DO $$
DECLARE
    nearest_node_id bigint;
    distance_m double precision;
BEGIN
    SELECT node.node_id,
           ST_Distance(
               node.geom,
               ST_Transform(ST_SetSRID(ST_MakePoint(127.1007879, 37.5518468), 4326), 5179)
           )
    INTO nearest_node_id, distance_m
    FROM public.trail_node AS node
    WHERE node.mountain_id = 11
    ORDER BY ST_Distance(
                 node.geom,
                 ST_Transform(ST_SetSRID(ST_MakePoint(127.1007879, 37.5518468), 4326), 5179)
             ), node.node_id
    LIMIT 1;

    IF nearest_node_id IS DISTINCT FROM 2169::bigint OR abs(distance_m - 1999.00) > 0.50 THEN
        RAISE EXCEPTION '아차산생태공원 기준 용마산 최단 노드가 변경되었습니다: node %, distance %m',
            nearest_node_id, round(distance_m::numeric, 2);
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
      ON existing.mountain_id = 11 AND existing.place_nm = seed.place_nm
    LEFT JOIN public.trail_node AS expected_node
      ON expected_node.node_id = seed.node_id AND expected_node.place_id = existing.place_id
    WHERE expected_node.node_id IS NULL
       OR existing.place_type_cd IS DISTINCT FROM seed.place_type_cd
       OR existing.verify_status_cd IS DISTINCT FROM 'UNVERIFIED'::varchar
       OR existing.use_yn IS DISTINCT FROM 'Y'::bpchar
       OR ST_Distance(existing.geom, expected_node.geom) > 0.001;

    IF conflict_names IS NOT NULL THEN
        RAISE EXCEPTION '기존 용마산 key_place와 충돌: %', conflict_names;
    END IF;

    SELECT string_agg(format('%s(node %s)', seed.place_nm, seed.node_id), ', ' ORDER BY seed.place_nm)
    INTO conflict_names
    FROM seed_key_places AS seed
    JOIN public.trail_node AS node ON node.node_id = seed.node_id
    WHERE node.place_id IS NOT NULL
      AND NOT EXISTS (
          SELECT 1 FROM public.key_place AS place
          WHERE place.place_id = node.place_id
            AND place.mountain_id = 11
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
    11, dataset.dataset_id, seed.place_nm, seed.place_type_cd,
    node.geom, 'UNVERIFIED', 'Y'
FROM seed_key_places AS seed
JOIN public.trail_node AS node ON node.node_id = seed.node_id
CROSS JOIN LATERAL (
    SELECT dataset_id FROM public.source_dataset
    WHERE dataset_nm = 'ORDA 용마산 추가지점' AND data_ver = 'v1'
) AS dataset
WHERE NOT EXISTS (
    SELECT 1 FROM public.key_place AS existing
    WHERE existing.mountain_id = 11 AND existing.place_nm = seed.place_nm
);

UPDATE public.trail_node AS node
SET place_id = place.place_id
FROM seed_key_places AS seed
JOIN public.key_place AS place
  ON place.mountain_id = 11 AND place.place_nm = seed.place_nm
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
    WHERE place.mountain_id = 11
      AND place.dataset_id = (
          SELECT dataset_id FROM public.source_dataset
          WHERE dataset_nm = 'ORDA 용마산 추가지점' AND data_ver = 'v1'
      );

    SELECT COUNT(*) INTO linked_count
    FROM seed_key_places AS seed
    JOIN public.trail_node AS node ON node.node_id = seed.node_id
    JOIN public.key_place AS place
      ON place.place_id = node.place_id
     AND place.mountain_id = 11
     AND place.place_nm = seed.place_nm;

    IF place_count <> 3 OR linked_count <> 3 THEN
        RAISE EXCEPTION '용마산 추가 key_place 검증 실패: place %, node 연결 %', place_count, linked_count;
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
WHERE place.mountain_id = 11
  AND place.dataset_id IN (
      SELECT dataset_id FROM public.source_dataset
      WHERE (dataset_nm = 'ORDA 아차·용마산 주요지점' OR dataset_nm = 'ORDA 용마산 추가지점')
        AND data_ver = 'v1'
  )
ORDER BY place.place_type_cd, place.place_nm;
