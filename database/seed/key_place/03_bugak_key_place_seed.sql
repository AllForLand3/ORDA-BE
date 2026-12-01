-- 북악산 key_place Seed
--
-- 실제 장소 좌표에서 현재 북악산 trail_node의 최단 노드를 사용한다.
-- 정확히 일치하지 않는 지점은 '방면' 또는 '인근'으로 표시하고 UNVERIFIED로 둔다.
-- 모든 지점은 출발/도착 구분 없이 같은 key_place 목록에서 상호 선택할 수 있다.

BEGIN;

DO $$
BEGIN
    IF (SELECT COUNT(*) FROM public.mountain WHERE mountain_id = 4 AND mountain_nm = '북악산') <> 1 THEN
        RAISE EXCEPTION '북악산(mountain_id 4)을 찾을 수 없습니다.';
    END IF;
END
$$;

SELECT pg_advisory_xact_lock(5179, 4);

INSERT INTO public.source_dataset (
    dataset_nm, origin_cd, data_type_cd, provider_nm, source_url,
    collect_de, data_ver, dataset_desc
)
VALUES (
    'ORDA 북악산 주요지점', 'TEAM', 'PLACE', 'ORDA',
    'https://seoulcitywall.seoul.go.kr/wallcourse/1.do',
    DATE '2026-11-30', 'v1',
    '창의문·말바위·청와대 권역·청운대 안내소 방면과 백악마루·백악곡성·숙정문 인근. 공식 코스와 현재 DB 최단 노드 검증 결과를 반영.'
)
ON CONFLICT (dataset_nm, data_ver) DO NOTHING;

DO $$
BEGIN
    IF (
        SELECT COUNT(*) FROM public.source_dataset
        WHERE dataset_nm = 'ORDA 북악산 주요지점' AND data_ver = 'v1'
    ) <> 1 THEN
        RAISE EXCEPTION '북악산 주요지점 source_dataset은 정확히 1개여야 합니다.';
    END IF;

    IF EXISTS (
        SELECT 1 FROM public.source_dataset
        WHERE dataset_nm = 'ORDA 북악산 주요지점'
          AND data_ver = 'v1'
          AND (origin_cd, data_type_cd, provider_nm)
              IS DISTINCT FROM ('TEAM'::varchar, 'PLACE'::varchar, 'ORDA'::varchar)
    ) THEN
        RAISE EXCEPTION '기존 북악산 주요지점 source_dataset 메타데이터가 충돌합니다.';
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
    ('CHANGUIMUN', '창의문(북소문) 방면', 'ENTRANCE', 935,
     126.9665210, 37.5926116, 28.62, 0.50,
     '창의문 공개 위치에서 북악산 node 935가 최단.'),
    ('MALBAWI', '말바위(삼청공원·와룡공원 방면)', 'ENTRANCE', 1004,
     126.9859803, 37.5934208, 1061.97, 0.50,
     '말바위 공개 위치에서 현재 북악산 node 1004가 최단. 동쪽 공식 탐방로와 현재 2016 기반 네트워크 간격이 커 검토 필요.'),
    ('CHEONGWADAE', '청와대 권역(칠궁·춘추관 뒤편) 방면', 'ENTRANCE', 1013,
     126.9738851, 37.5853169, 938.27, 0.50,
     '칠궁 공개 위치에서 node 1013이 최단이며 춘추관 공개 위치에서도 같은 node 1013이 최단. 신규 개방 탐방로가 현재 네트워크에 충분히 반영되지 않아 검토 필요.'),
    ('CHEONGUNDAE_CENTER', '청운대 안내소 방면', 'ENTRANCE', 934,
     126.9653390, 37.5917530, 105.51, 0.50,
     '종로구 공공데이터의 청운대 안내소 앞 위치에서 node 934가 최단.'),
    ('BAEGAKMARU', '북악산 정상(백악마루) 인근', 'SUMMIT', 973,
     126.9728480, 37.5937036, 435.67, 0.50,
     '백악마루 공개 위치에서 node 973이 최단. 현재 네트워크와 거리가 있어 인근으로 표기.'),
    ('BAEGAK_GOKSEONG', '백악곡성 인근', 'VIEW', 990,
     126.9765179, 37.5981365, 326.79, 0.50,
     '백악곡성 조망점 공개 위치에서 node 990이 최단.'),
    ('SUKJEONGMUN', '숙정문 인근', 'ETC', 1008,
     126.9810911, 37.5955250, 708.85, 0.50,
     '숙정문 공개 위치에서 node 1008이 최단. 현재 네트워크와 거리가 있어 인근으로 표기.');

-- 현재 DB에서도 고정 노드가 각 장소의 최단 노드인지, 활성 edge가 있는지 다시 계산한다.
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
                   SELECT nearest.node_id
                   FROM public.trail_node AS nearest
                   WHERE nearest.mountain_id = 4
                   ORDER BY ST_Distance(
                                nearest.geom,
                                ST_Transform(ST_SetSRID(ST_MakePoint(seed.anchor_lon, seed.anchor_lat), 4326), 5179)
                            ), nearest.node_id
                   LIMIT 1
               ) AS nearest_node_id,
               (
                   SELECT COUNT(*)
                   FROM public.trail_edge AS edge
                   WHERE edge.mountain_id = 4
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
    WHERE mountain_id IS DISTINCT FROM 4::bigint
       OR nearest_node_id IS DISTINCT FROM node_id
       OR abs(actual_distance_m - expected_distance_m) > distance_tolerance_m
       OR active_edge_count = 0;

    IF invalid_names IS NOT NULL THEN
        RAISE EXCEPTION '북악산 최단 노드 검증 실패: %', invalid_names;
    END IF;

    -- 청와대 권역의 두 번째 기준점인 춘추관도 같은 대표 노드가 최단인지 확인한다.
    IF (
        SELECT node_id
        FROM public.trail_node
        WHERE mountain_id = 4
        ORDER BY ST_Distance(
                     geom,
                     ST_Transform(ST_SetSRID(ST_MakePoint(126.9790573, 37.5840711), 4326), 5179)
                 ), node_id
        LIMIT 1
    ) IS DISTINCT FROM 1013::bigint THEN
        RAISE EXCEPTION '춘추관 뒤편 기준 최단 노드가 node 1013에서 변경되었습니다.';
    END IF;
END
$$;

-- 선택한 7개 노드는 모두 같은 활성 연결요소에 있어야 한다.
DO $$
DECLARE
    unreachable_names text;
BEGIN
    WITH RECURSIVE reachable(node_id) AS (
        VALUES (935::bigint)
        UNION
        SELECT CASE
                   WHEN edge.source_node_id = reachable.node_id THEN edge.target_node_id
                   ELSE edge.source_node_id
               END
        FROM reachable
        JOIN public.trail_edge AS edge
          ON edge.mountain_id = 4
         AND edge.pass_yn = 'Y'
         AND (edge.source_node_id = reachable.node_id OR edge.target_node_id = reachable.node_id)
    )
    SELECT string_agg(seed.place_nm, ', ' ORDER BY seed.place_nm)
    INTO unreachable_names
    FROM seed_key_places AS seed
    LEFT JOIN reachable ON reachable.node_id = seed.node_id
    WHERE reachable.node_id IS NULL;

    IF unreachable_names IS NOT NULL THEN
        RAISE EXCEPTION '북악산 활성 네트워크에서 연결되지 않는 지점: %', unreachable_names;
    END IF;
END
$$;

-- 기존 이름 또는 노드 연결이 Seed와 다르면 덮어쓰지 않고 중단한다.
DO $$
DECLARE
    conflict_names text;
BEGIN
    SELECT string_agg(seed.place_nm, ', ' ORDER BY seed.place_nm)
    INTO conflict_names
    FROM seed_key_places AS seed
    JOIN public.key_place AS existing
      ON existing.mountain_id = 4 AND existing.place_nm = seed.place_nm
    LEFT JOIN public.trail_node AS expected_node
      ON expected_node.node_id = seed.node_id AND expected_node.place_id = existing.place_id
    WHERE expected_node.node_id IS NULL
       OR existing.place_type_cd IS DISTINCT FROM seed.place_type_cd
       OR existing.verify_status_cd IS DISTINCT FROM 'UNVERIFIED'::varchar
       OR existing.use_yn IS DISTINCT FROM 'Y'::bpchar
       OR ST_Distance(existing.geom, expected_node.geom) > 0.001;

    IF conflict_names IS NOT NULL THEN
        RAISE EXCEPTION '기존 북악산 key_place와 충돌: %', conflict_names;
    END IF;

    SELECT string_agg(format('%s(node %s)', seed.place_nm, seed.node_id), ', ' ORDER BY seed.place_nm)
    INTO conflict_names
    FROM seed_key_places AS seed
    JOIN public.trail_node AS node ON node.node_id = seed.node_id
    WHERE node.place_id IS NOT NULL
      AND NOT EXISTS (
          SELECT 1 FROM public.key_place AS place
          WHERE place.place_id = node.place_id
            AND place.mountain_id = 4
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
    4,
    dataset.dataset_id,
    seed.place_nm,
    seed.place_type_cd,
    node.geom,
    'UNVERIFIED',
    'Y'
FROM seed_key_places AS seed
JOIN public.trail_node AS node ON node.node_id = seed.node_id
CROSS JOIN LATERAL (
    SELECT dataset_id FROM public.source_dataset
    WHERE dataset_nm = 'ORDA 북악산 주요지점' AND data_ver = 'v1'
) AS dataset
WHERE NOT EXISTS (
    SELECT 1 FROM public.key_place AS existing
    WHERE existing.mountain_id = 4 AND existing.place_nm = seed.place_nm
);

UPDATE public.trail_node AS node
SET place_id = place.place_id
FROM seed_key_places AS seed
JOIN public.key_place AS place
  ON place.mountain_id = 4 AND place.place_nm = seed.place_nm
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
    WHERE place.mountain_id = 4
      AND place.dataset_id = (
          SELECT dataset_id FROM public.source_dataset
          WHERE dataset_nm = 'ORDA 북악산 주요지점' AND data_ver = 'v1'
      );

    SELECT COUNT(*) INTO linked_count
    FROM seed_key_places AS seed
    JOIN public.trail_node AS node ON node.node_id = seed.node_id
    JOIN public.key_place AS place
      ON place.place_id = node.place_id
     AND place.mountain_id = 4
     AND place.place_nm = seed.place_nm;

    IF place_count <> 7 OR linked_count <> 7 THEN
        RAISE EXCEPTION '북악산 key_place 검증 실패: place %, node 연결 %', place_count, linked_count;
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
    WHERE dataset_nm = 'ORDA 북악산 주요지점' AND data_ver = 'v1'
)
ORDER BY place.place_type_cd, place.place_nm;
