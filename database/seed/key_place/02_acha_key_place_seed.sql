-- 아차·용마산 key_place Seed
--
-- 원칙
--   1. 장소의 공개 위치 또는 현재 trail_spot에서 같은 산의 가장 가까운 trail_node를 사용한다.
--   2. 노드가 실제 장소와 정확히 일치하지 않으므로 모든 이름에 '방면' 또는 '인근'을 명시한다.
--   3. DB가 아차산(mountain_id 3)과 용마산(mountain_id 11)을 별도 네트워크로 관리하므로
--      각 장소는 실제 최단 노드가 속한 산에 저장한다. 산을 넘는 가상 연결은 만들지 않는다.
--   4. key_place는 출발/도착 전용 구분 없이 같은 목록에서 상호 선택할 수 있다.
--   5. 같은 이름·노드의 기존 데이터와 충돌하면 덮어쓰지 않고 중단한다.

BEGIN;

DO $$
BEGIN
    IF (SELECT COUNT(*) FROM public.mountain WHERE mountain_id = 3 AND mountain_nm = '아차산') <> 1
       OR (SELECT COUNT(*) FROM public.mountain WHERE mountain_id = 11 AND mountain_nm = '용마산') <> 1 THEN
        RAISE EXCEPTION '아차산(mountain_id 3) 또는 용마산(mountain_id 11)을 찾을 수 없습니다.';
    END IF;
END
$$;

SELECT pg_advisory_xact_lock(5179, 3);
SELECT pg_advisory_xact_lock(5179, 11);

INSERT INTO public.source_dataset (
    dataset_nm, origin_cd, data_type_cd, provider_nm, source_url,
    collect_de, data_ver, dataset_desc
)
VALUES (
    'ORDA 아차·용마산 주요지점', 'TEAM', 'PLACE', 'ORDA',
    'https://gil.seoul.go.kr/gil/view.do?key=2407100014&sc_gilNo=5',
    DATE '2026-11-30', 'v1',
    '아차산역·광나루역 및 용마폭포공원·용마산역 방면, 아차산 정상(3보루)·4보루·해맞이광장·용마봉 인근. 현재 DB에서 장소별 최단 노드를 검증.'
)
ON CONFLICT (dataset_nm, data_ver) DO NOTHING;

DO $$
BEGIN
    IF (
        SELECT COUNT(*) FROM public.source_dataset
        WHERE dataset_nm = 'ORDA 아차·용마산 주요지점' AND data_ver = 'v1'
    ) <> 1 THEN
        RAISE EXCEPTION '아차·용마산 주요지점 source_dataset은 정확히 1개여야 합니다.';
    END IF;

    IF EXISTS (
        SELECT 1 FROM public.source_dataset
        WHERE dataset_nm = 'ORDA 아차·용마산 주요지점'
          AND data_ver = 'v1'
          AND (origin_cd, data_type_cd, provider_nm)
              IS DISTINCT FROM ('TEAM'::varchar, 'PLACE'::varchar, 'ORDA'::varchar)
    ) THEN
        RAISE EXCEPTION '기존 아차·용마산 source_dataset 메타데이터가 충돌합니다.';
    END IF;
END
$$;

CREATE TEMP TABLE seed_key_places (
    seed_key varchar(40) PRIMARY KEY,
    mountain_id bigint NOT NULL,
    place_nm varchar(100) NOT NULL,
    place_type_cd varchar(20) NOT NULL,
    node_id bigint NOT NULL UNIQUE,
    verify_status_cd varchar(20) NOT NULL,
    spot_id bigint,
    anchor_lon double precision,
    anchor_lat double precision,
    expected_distance_m double precision NOT NULL,
    distance_tolerance_m double precision NOT NULL DEFAULT 0.20,
    note text NOT NULL,
    CHECK ((spot_id IS NOT NULL) <> (anchor_lon IS NOT NULL OR anchor_lat IS NOT NULL)),
    CHECK ((anchor_lon IS NULL) = (anchor_lat IS NULL))
) ON COMMIT DROP;

INSERT INTO seed_key_places (
    seed_key, mountain_id, place_nm, place_type_cd, node_id, verify_status_cd,
    spot_id, anchor_lon, anchor_lat, expected_distance_m, distance_tolerance_m, note
)
VALUES
    ('ACHASAN_STATION', 3, '아차산역 방면', 'ENTRANCE', 765, 'UNVERIFIED',
     NULL, 127.089761, 37.551691, 688.44, 0.50,
     '아차산역 공개 위치에서 아차산 node 765가 최단. 역 자체가 아닌 등산로 접속 방향.'),
    ('GWANGNARU_STATION', 3, '광나루역 방면', 'ENTRANCE', 857, 'UNVERIFIED',
     NULL, 127.103570, 37.545303, 694.14, 0.50,
     '광나루역 공개 위치에서 아차산 node 857이 최단. 역 자체가 아닌 등산로 접속 방향.'),
    ('YONGMA_PARK', 11, '용마폭포공원 방면', 'ENTRANCE', 2140, 'UNVERIFIED',
     NULL, 127.089114, 37.573352, 140.73, 0.50,
     '용마폭포공원 공개 위치에서 용마산 node 2140이 최단. 공원 대표점과 등산로 접속점이 다름.'),
    ('YONGMASAN_STATION', 11, '용마산역 방면', 'ENTRANCE', 2165, 'UNVERIFIED',
     NULL, 127.086670, 37.573610, 139.13, 0.50,
     '용마산역 공개 위치에서 용마산 node 2165가 최단. 역 자체가 아닌 등산로 접속 방향.'),
    ('ACHASAN_SUMMIT', 3, '아차산 정상(3보루) 인근', 'SUMMIT', 758, 'UNVERIFIED',
     815, NULL, NULL, 237.27, 0.20,
     '현재 DB spot 815 아차산3보루에서 node 758이 최단. 공식 코스는 3보루를 아차산 정상으로 안내.'),
    ('ACHASAN_FOURTH_FORT', 3, '아차산4보루 인근', 'ETC', 875, 'UNVERIFIED',
     827, NULL, NULL, 190.18, 0.20,
     '현재 DB spot 827 아차산4보루에서 node 875가 최단.'),
    ('SUNRISE_PLAZA', 3, '해맞이광장 인근', 'VIEW', 760, 'UNVERIFIED',
     801, NULL, NULL, 48.89, 0.20,
     '현재 DB spot 801 해맞이광장에서 node 760이 최단.'),
    ('YONGMABONG', 11, '용마봉 인근', 'SUMMIT', 2172, 'UNVERIFIED',
     4021, NULL, NULL, 6.34, 0.20,
     '현재 DB spot 4021 용마봉에서 node 2172가 최단. 0m 일치가 아니므로 인근으로 표기.');

-- 고정한 노드가 현재 DB에서도 산별 최단 노드인지 다시 계산한다.
DO $$
DECLARE
    invalid_names text;
BEGIN
    WITH anchors AS (
        SELECT seed.*,
               CASE
                   WHEN seed.spot_id IS NOT NULL THEN spot.geom
                   ELSE ST_Transform(
                       ST_SetSRID(ST_MakePoint(seed.anchor_lon, seed.anchor_lat), 4326),
                       5179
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
                   WHERE nearest.mountain_id = anchor.mountain_id
                   ORDER BY ST_Distance(nearest.geom, anchor.anchor_geom), nearest.node_id
                   LIMIT 1
               ) AS nearest_node_id,
               (
                   SELECT COUNT(*)
                   FROM public.trail_edge AS edge
                   WHERE edge.mountain_id = anchor.mountain_id
                     AND edge.pass_yn = 'Y'
                     AND (edge.source_node_id = anchor.node_id OR edge.target_node_id = anchor.node_id)
               ) AS active_edge_count
        FROM anchors AS anchor
        LEFT JOIN public.trail_node AS node ON node.node_id = anchor.node_id
    )
        SELECT string_agg(
               format('%s(node %s, nearest %s, distance %sm)', place_nm, node_id, nearest_node_id, round(actual_distance_m::numeric, 2)),
               ', ' ORDER BY place_nm
           )
    INTO invalid_names
    FROM checked
    WHERE node_mountain_id IS DISTINCT FROM mountain_id
       OR (spot_id IS NOT NULL AND spot_mountain_id IS DISTINCT FROM mountain_id)
       OR nearest_node_id IS DISTINCT FROM node_id
       OR abs(actual_distance_m - expected_distance_m) > distance_tolerance_m
       OR active_edge_count = 0;

    IF invalid_names IS NOT NULL THEN
        RAISE EXCEPTION '아차·용마산 최단 노드 검증 실패: %', invalid_names;
    END IF;
END
$$;

-- 기존 이름 또는 노드 연결이 Seed와 다르면 조용히 덮어쓰지 않는다.
DO $$
DECLARE
    conflict_names text;
BEGIN
    SELECT string_agg(seed.place_nm, ', ' ORDER BY seed.place_nm)
    INTO conflict_names
    FROM seed_key_places AS seed
    JOIN public.key_place AS existing
      ON existing.mountain_id = seed.mountain_id
     AND existing.place_nm = seed.place_nm
    LEFT JOIN public.trail_node AS expected_node
      ON expected_node.node_id = seed.node_id
     AND expected_node.place_id = existing.place_id
    WHERE expected_node.node_id IS NULL
       OR existing.place_type_cd IS DISTINCT FROM seed.place_type_cd
       OR existing.verify_status_cd IS DISTINCT FROM seed.verify_status_cd
       OR existing.use_yn IS DISTINCT FROM 'Y'::bpchar
       OR ST_Distance(existing.geom, expected_node.geom) > 0.001;

    IF conflict_names IS NOT NULL THEN
        RAISE EXCEPTION '기존 key_place와 충돌: %', conflict_names;
    END IF;

    SELECT string_agg(format('%s(node %s)', seed.place_nm, seed.node_id), ', ' ORDER BY seed.place_nm)
    INTO conflict_names
    FROM seed_key_places AS seed
    JOIN public.trail_node AS node ON node.node_id = seed.node_id
    WHERE node.place_id IS NOT NULL
      AND NOT EXISTS (
          SELECT 1 FROM public.key_place AS place
          WHERE place.place_id = node.place_id
            AND place.mountain_id = seed.mountain_id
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
    seed.mountain_id,
    dataset.dataset_id,
    seed.place_nm,
    seed.place_type_cd,
    node.geom,
    seed.verify_status_cd,
    'Y'
FROM seed_key_places AS seed
JOIN public.trail_node AS node ON node.node_id = seed.node_id
CROSS JOIN LATERAL (
    SELECT dataset_id FROM public.source_dataset
    WHERE dataset_nm = 'ORDA 아차·용마산 주요지점' AND data_ver = 'v1'
) AS dataset
WHERE NOT EXISTS (
    SELECT 1 FROM public.key_place AS existing
    WHERE existing.mountain_id = seed.mountain_id
      AND existing.place_nm = seed.place_nm
);

UPDATE public.trail_node AS node
SET place_id = place.place_id
FROM seed_key_places AS seed
JOIN public.key_place AS place
  ON place.mountain_id = seed.mountain_id
 AND place.place_nm = seed.place_nm
WHERE node.node_id = seed.node_id
  AND node.place_id IS DISTINCT FROM place.place_id;

DO $$
DECLARE
    place_count integer;
    linked_count integer;
BEGIN
    SELECT COUNT(*) INTO place_count
    FROM public.key_place AS place
    JOIN seed_key_places AS seed
      ON seed.mountain_id = place.mountain_id AND seed.place_nm = place.place_nm
    WHERE place.dataset_id = (
        SELECT dataset_id FROM public.source_dataset
        WHERE dataset_nm = 'ORDA 아차·용마산 주요지점' AND data_ver = 'v1'
    );

    SELECT COUNT(*) INTO linked_count
    FROM seed_key_places AS seed
    JOIN public.trail_node AS node ON node.node_id = seed.node_id
    JOIN public.key_place AS place
      ON place.place_id = node.place_id
     AND place.mountain_id = seed.mountain_id
     AND place.place_nm = seed.place_nm;

    IF place_count <> 8 OR linked_count <> 8 THEN
        RAISE EXCEPTION '아차·용마산 key_place 검증 실패: place %, node 연결 %', place_count, linked_count;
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
    WHERE dataset_nm = 'ORDA 아차·용마산 주요지점' AND data_ver = 'v1'
)
ORDER BY mountain.mountain_id, place.place_type_cd, place.place_nm;
