-- 도봉산 key_place Seed
--
-- 실제 장소 공개 좌표에서 가장 가까운 도봉산 trail_node를 사용한다.
-- 현재 trail_spot에는 시종점·분기점만 있어 이름 있는 봉우리도 외부 공개 좌표로 검증한다.
-- 서로 같은 최단 노드로 수렴하는 신선대·자운봉, 만장봉·선인봉은 한 key_place로 묶는다.
-- 모든 지점은 출발/도착 구분 없이 같은 key_place 목록에서 상호 선택할 수 있다.

BEGIN;

DO $$
BEGIN
    IF (SELECT COUNT(*) FROM public.mountain WHERE mountain_id = 8 AND mountain_nm = '도봉산') <> 1 THEN
        RAISE EXCEPTION '도봉산(mountain_id 8)을 찾을 수 없습니다.';
    END IF;
END
$$;

SELECT pg_advisory_xact_lock(5179, 8);

INSERT INTO public.source_dataset (
    dataset_nm, origin_cd, data_type_cd, provider_nm, source_url,
    collect_de, data_ver, dataset_desc
)
VALUES (
    'ORDA 도봉산 주요지점', 'TEAM', 'PLACE', 'ORDA',
    'https://www.knps.or.kr/front/portal/visit/visitCourseGuide.do?parkId=121500&vcursId=121500V007',
    DATE '2026-11-30', 'v1',
    '도봉·원도봉·회룡 탐방지원센터 및 우이암 방향과 신선대·자운봉, 만장봉·선인봉, 오봉. 국립공원 공식 코스 및 현재 DB 최단 노드 검증 결과를 반영.'
)
ON CONFLICT (dataset_nm, data_ver) DO NOTHING;

DO $$
BEGIN
    IF (
        SELECT COUNT(*) FROM public.source_dataset
        WHERE dataset_nm = 'ORDA 도봉산 주요지점' AND data_ver = 'v1'
    ) <> 1 THEN
        RAISE EXCEPTION '도봉산 주요지점 source_dataset은 정확히 1개여야 합니다.';
    END IF;

    IF EXISTS (
        SELECT 1 FROM public.source_dataset
        WHERE dataset_nm = 'ORDA 도봉산 주요지점'
          AND data_ver = 'v1'
          AND (origin_cd, data_type_cd, provider_nm)
              IS DISTINCT FROM ('TEAM'::varchar, 'PLACE'::varchar, 'ORDA'::varchar)
    ) THEN
        RAISE EXCEPTION '기존 도봉산 주요지점 source_dataset 메타데이터가 충돌합니다.';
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
    ('DOBONG_CENTER', '도봉탐방지원센터(도봉산역·공영주차장) 방면', 'ENTRANCE', 1703,
     127.0376078301, 37.6865126213, 136.03, 0.50,
     '서울시 공개 데이터의 도봉탐방지원센터 위치에서 node 1703이 최단.'),
    ('WONDOBONG_CENTER', '원도봉탐방지원센터(망월사역) 방면', 'ENTRANCE', 1777,
     127.0346113, 37.7062115, 19.35, 0.50,
     '원도봉탐방지원센터 공개 위치에서 node 1777이 최단.'),
    ('HOERYONG_CENTER', '회룡탐방지원센터(회룡역) 방면', 'ENTRANCE', 1808,
     127.0361049, 37.7232283, 633.55, 0.50,
     '회룡탐방지원센터 공개 위치에서 node 1808이 최단. 현재 네트워크와 거리가 있어 검토 필요.'),
    ('UIAM', '우이암(우이·무수골 방향) 인근', 'ENTRANCE', 1644,
     127.0090765, 37.6837163, 73.86, 0.50,
     '우이암 공개 위치에서 node 1644가 최단. 우이·무수골 방향의 선택 지점.'),
    ('SINSEONDAE_JAUNBONG', '신선대·자운봉 인근', 'SUMMIT', 1753,
     127.0150565, 37.6986628, 25.79, 0.50,
     '신선대 공개 위치에서 node 1753이 최단이며 자운봉도 같은 node 1753이 최단.'),
    ('MANJANGBONG_SEONINBONG', '만장봉·선인봉 인근', 'SUMMIT', 1750,
     127.0166242, 37.6979789, 56.56, 0.50,
     '만장봉 공개 위치에서 node 1750이 최단이며 선인봉도 같은 node 1750이 최단.'),
    ('OBONG', '오봉 인근', 'SUMMIT', 1818,
     127.0013105, 37.6967691, 14.45, 0.50,
     '오봉 공개 위치에서 node 1818이 최단.');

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
                   WHERE nearest.mountain_id = 8
                   ORDER BY ST_Distance(
                                nearest.geom,
                                ST_Transform(ST_SetSRID(ST_MakePoint(seed.anchor_lon, seed.anchor_lat), 4326), 5179)
                            ), nearest.node_id
                   LIMIT 1
               ) AS nearest_node_id,
               (
                   SELECT COUNT(*) FROM public.trail_edge AS edge
                   WHERE edge.mountain_id = 8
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
    WHERE mountain_id IS DISTINCT FROM 8::bigint
       OR nearest_node_id IS DISTINCT FROM node_id
       OR abs(actual_distance_m - expected_distance_m) > distance_tolerance_m
       OR active_edge_count = 0;

    IF invalid_names IS NOT NULL THEN
        RAISE EXCEPTION '도봉산 최단 노드 검증 실패: %', invalid_names;
    END IF;

    -- 같은 노드로 묶은 보조 봉우리도 각각 최단 노드가 맞아야 한다.
    IF (
        SELECT node_id FROM public.trail_node WHERE mountain_id = 8
        ORDER BY ST_Distance(
                     geom,
                     ST_Transform(ST_SetSRID(ST_MakePoint(127.0155450, 37.6988091), 4326), 5179)
                 ), node_id LIMIT 1
    ) IS DISTINCT FROM 1753::bigint THEN
        RAISE EXCEPTION '자운봉 기준 최단 노드가 node 1753에서 변경되었습니다.';
    END IF;

    IF (
        SELECT node_id FROM public.trail_node WHERE mountain_id = 8
        ORDER BY ST_Distance(
                     geom,
                     ST_Transform(ST_SetSRID(ST_MakePoint(127.0168642, 37.6977059), 4326), 5179)
                 ), node_id LIMIT 1
    ) IS DISTINCT FROM 1750::bigint THEN
        RAISE EXCEPTION '선인봉 기준 최단 노드가 node 1750에서 변경되었습니다.';
    END IF;
END
$$;

-- 선택한 모든 지점은 같은 활성 연결요소에 있어야 한다.
DO $$
DECLARE
    invalid_components text;
BEGIN
    WITH components AS (
        SELECT component, node
        FROM pgr_connectedComponents(
            'SELECT edge_id AS id, source_node_id AS source, target_node_id AS target, '
            'length_m::float8 AS cost FROM public.trail_edge '
            'WHERE mountain_id = 8 AND pass_yn = ''Y'''
        )
    )
    SELECT string_agg(seed.place_nm, ', ' ORDER BY seed.place_nm)
    INTO invalid_components
    FROM seed_key_places AS seed
    LEFT JOIN components AS component ON component.node = seed.node_id
    WHERE component.component IS DISTINCT FROM 1625::bigint;

    IF invalid_components IS NOT NULL THEN
        RAISE EXCEPTION '도봉산 주 연결요소(component 1625)에서 벗어난 지점: %', invalid_components;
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
      ON existing.mountain_id = 8 AND existing.place_nm = seed.place_nm
    LEFT JOIN public.trail_node AS expected_node
      ON expected_node.node_id = seed.node_id AND expected_node.place_id = existing.place_id
    WHERE expected_node.node_id IS NULL
       OR existing.place_type_cd IS DISTINCT FROM seed.place_type_cd
       OR existing.verify_status_cd IS DISTINCT FROM 'UNVERIFIED'::varchar
       OR existing.use_yn IS DISTINCT FROM 'Y'::bpchar
       OR ST_Distance(existing.geom, expected_node.geom) > 0.001;

    IF conflict_names IS NOT NULL THEN
        RAISE EXCEPTION '기존 도봉산 key_place와 충돌: %', conflict_names;
    END IF;

    SELECT string_agg(format('%s(node %s)', seed.place_nm, seed.node_id), ', ' ORDER BY seed.place_nm)
    INTO conflict_names
    FROM seed_key_places AS seed
    JOIN public.trail_node AS node ON node.node_id = seed.node_id
    WHERE node.place_id IS NOT NULL
      AND NOT EXISTS (
          SELECT 1 FROM public.key_place AS place
          WHERE place.place_id = node.place_id
            AND place.mountain_id = 8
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
    8, dataset.dataset_id, seed.place_nm, seed.place_type_cd,
    node.geom, 'UNVERIFIED', 'Y'
FROM seed_key_places AS seed
JOIN public.trail_node AS node ON node.node_id = seed.node_id
CROSS JOIN LATERAL (
    SELECT dataset_id FROM public.source_dataset
    WHERE dataset_nm = 'ORDA 도봉산 주요지점' AND data_ver = 'v1'
) AS dataset
WHERE NOT EXISTS (
    SELECT 1 FROM public.key_place AS existing
    WHERE existing.mountain_id = 8 AND existing.place_nm = seed.place_nm
);

UPDATE public.trail_node AS node
SET place_id = place.place_id
FROM seed_key_places AS seed
JOIN public.key_place AS place
  ON place.mountain_id = 8 AND place.place_nm = seed.place_nm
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
    WHERE place.mountain_id = 8
      AND place.dataset_id = (
          SELECT dataset_id FROM public.source_dataset
          WHERE dataset_nm = 'ORDA 도봉산 주요지점' AND data_ver = 'v1'
      );

    SELECT COUNT(*) INTO linked_count
    FROM seed_key_places AS seed
    JOIN public.trail_node AS node ON node.node_id = seed.node_id
    JOIN public.key_place AS place
      ON place.place_id = node.place_id
     AND place.mountain_id = 8
     AND place.place_nm = seed.place_nm;

    IF place_count <> 7 OR linked_count <> 7 THEN
        RAISE EXCEPTION '도봉산 key_place 검증 실패: place %, node 연결 %', place_count, linked_count;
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
    WHERE dataset_nm = 'ORDA 도봉산 주요지점' AND data_ver = 'v1'
)
ORDER BY place.place_type_cd, place.place_nm;
