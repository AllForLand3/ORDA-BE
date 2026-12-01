-- 청계산 key_place Seed
--
-- 실제 장소 좌표 또는 현재 trail_spot에서 가장 가까운 청계산 trail_node를 사용한다.
-- 정확히 일치하는 매봉만 정확한 명칭과 VERIFIED를 사용하고 나머지는 '방면/인근'으로 표시한다.
-- 원터골과 옛골의 최단 노드는 현재 주 능선 네트워크와 분리돼 있으므로 가상 연결을 만들지 않는다.
-- 모든 지점은 출발/도착 구분 없이 같은 key_place 목록에서 상호 선택할 수 있다.

BEGIN;

DO $$
BEGIN
    IF (SELECT COUNT(*) FROM public.mountain WHERE mountain_id = 7 AND mountain_nm = '청계산') <> 1 THEN
        RAISE EXCEPTION '청계산(mountain_id 7)을 찾을 수 없습니다.';
    END IF;
END
$$;

SELECT pg_advisory_xact_lock(5179, 7);

INSERT INTO public.source_dataset (
    dataset_nm, origin_cd, data_type_cd, provider_nm, source_url,
    collect_de, data_ver, dataset_desc
)
VALUES (
    'ORDA 청계산 주요지점', 'TEAM', 'PLACE', 'ORDA',
    'https://www.seocho.go.kr/site/seocho/04/10405010704002015072403.jsp',
    DATE '2026-11-30', 'v1',
    '원터골·옛골·청계사·서울대공원 방면과 매봉·석기봉·이수봉·국사봉. 지자체 공식 코스 및 현재 DB 최단 노드 검증 결과를 반영.'
)
ON CONFLICT (dataset_nm, data_ver) DO NOTHING;

DO $$
BEGIN
    IF (
        SELECT COUNT(*) FROM public.source_dataset
        WHERE dataset_nm = 'ORDA 청계산 주요지점' AND data_ver = 'v1'
    ) <> 1 THEN
        RAISE EXCEPTION '청계산 주요지점 source_dataset은 정확히 1개여야 합니다.';
    END IF;

    IF EXISTS (
        SELECT 1 FROM public.source_dataset
        WHERE dataset_nm = 'ORDA 청계산 주요지점'
          AND data_ver = 'v1'
          AND (origin_cd, data_type_cd, provider_nm)
              IS DISTINCT FROM ('TEAM'::varchar, 'PLACE'::varchar, 'ORDA'::varchar)
    ) THEN
        RAISE EXCEPTION '기존 청계산 주요지점 source_dataset 메타데이터가 충돌합니다.';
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
    expected_component bigint NOT NULL,
    note text NOT NULL,
    CHECK ((spot_id IS NOT NULL) <> (anchor_lon IS NOT NULL OR anchor_lat IS NOT NULL)),
    CHECK ((anchor_lon IS NULL) = (anchor_lat IS NULL))
) ON COMMIT DROP;

INSERT INTO seed_key_places (
    seed_key, place_nm, place_type_cd, node_id, verify_status_cd,
    spot_id, anchor_lon, anchor_lat, expected_distance_m, distance_tolerance_m,
    expected_component, note
)
VALUES
    ('WONTEOGOL', '원터골 입구 방면', 'ENTRANCE', 1530, 'UNVERIFIED',
     NULL, 127.0571526, 37.4445885, 821.72, 0.50, 1530,
     '원터골 연결통로 공개 위치에서 node 1530이 최단. 현재 주 능선과 분리된 단독 연결요소.'),
    ('YETGOL', '옛골 등산로 입구 방면', 'ENTRANCE', 1534, 'UNVERIFIED',
     NULL, 127.0708187, 37.4306129, 125.40, 0.50, 1533,
     '옛골 공개 위치에서 node 1534가 최단. 현재 주 능선과 분리된 3노드 연결요소.'),
    ('CHEONGGYESA', '청계사 입구 방면', 'ENTRANCE', 1580, 'UNVERIFIED',
     NULL, 127.0352728, 37.4109024, 33.62, 0.50, 1531,
     '청계사 공개 위치에서 node 1580이 최단.'),
    ('SEOUL_GRAND_PARK', '서울대공원 방면', 'ENTRANCE', 1615, 'UNVERIFIED',
     NULL, 127.0113836, 37.4339353, 634.82, 0.50, 1531,
     '서울대공원 공개 대표 위치에서 node 1615가 최단. 공원 전체가 아닌 청계산 접속 방향을 의미.'),
    ('MAEBONG', '청계산 매봉', 'SUMMIT', 1539, 'VERIFIED',
     3148, NULL, NULL, 0.00, 0.01, 1531,
     '현재 DB spot 3148 매봉과 node 1539가 0m로 정확히 일치.'),
    ('SEOKGIBONG', '석기봉 인근', 'SUMMIT', 1542, 'UNVERIFIED',
     2917, NULL, NULL, 2.71, 0.20, 1531,
     '현재 DB spot 2917 석기봉에서 node 1542가 최단. 0m 일치가 아니므로 인근으로 표기.'),
    ('ISUBONG', '이수봉 인근', 'SUMMIT', 1551, 'UNVERIFIED',
     2997, NULL, NULL, 12.40, 0.20, 1531,
     '현재 DB spot 2997 이수봉에서 node 1551이 최단.'),
    ('GUKSABONG', '국사봉 인근', 'SUMMIT', 1531, 'UNVERIFIED',
     3027, NULL, NULL, 14.30, 0.20, 1531,
     '현재 DB spot 3027 국사봉에서 node 1531이 최단.');

-- 현재 DB에서도 지정 노드가 장소별 최단 노드인지, 활성 edge가 있는지 다시 계산한다.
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
                   SELECT nearest.node_id FROM public.trail_node AS nearest
                   WHERE nearest.mountain_id = 7
                   ORDER BY ST_Distance(nearest.geom, anchor.anchor_geom), nearest.node_id
                   LIMIT 1
               ) AS nearest_node_id,
               (
                   SELECT COUNT(*) FROM public.trail_edge AS edge
                   WHERE edge.mountain_id = 7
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
    WHERE node_mountain_id IS DISTINCT FROM 7::bigint
       OR (spot_id IS NOT NULL AND spot_mountain_id IS DISTINCT FROM 7::bigint)
       OR nearest_node_id IS DISTINCT FROM node_id
       OR abs(actual_distance_m - expected_distance_m) > distance_tolerance_m
       OR active_edge_count = 0;

    IF invalid_names IS NOT NULL THEN
        RAISE EXCEPTION '청계산 최단 노드 검증 실패: %', invalid_names;
    END IF;
END
$$;

-- 연결요소도 현재 검증 결과와 일치해야 한다. 단절을 숨기거나 가상 edge를 만들지 않는다.
DO $$
DECLARE
    invalid_components text;
BEGIN
    WITH components AS (
        SELECT component, node
        FROM pgr_connectedComponents(
            'SELECT edge_id AS id, source_node_id AS source, target_node_id AS target, '
            'length_m::float8 AS cost FROM public.trail_edge '
            'WHERE mountain_id = 7 AND pass_yn = ''Y'''
        )
    )
    SELECT string_agg(
               format('%s(expected %s, actual %s)', seed.place_nm, seed.expected_component, component.component),
               ', ' ORDER BY seed.place_nm
           )
    INTO invalid_components
    FROM seed_key_places AS seed
    LEFT JOIN components AS component ON component.node = seed.node_id
    WHERE component.component IS DISTINCT FROM seed.expected_component;

    IF invalid_components IS NOT NULL THEN
        RAISE EXCEPTION '청계산 연결요소 검증 실패: %', invalid_components;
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
      ON existing.mountain_id = 7 AND existing.place_nm = seed.place_nm
    LEFT JOIN public.trail_node AS expected_node
      ON expected_node.node_id = seed.node_id AND expected_node.place_id = existing.place_id
    WHERE expected_node.node_id IS NULL
       OR existing.place_type_cd IS DISTINCT FROM seed.place_type_cd
       OR existing.verify_status_cd IS DISTINCT FROM seed.verify_status_cd
       OR existing.use_yn IS DISTINCT FROM 'Y'::bpchar
       OR ST_Distance(existing.geom, expected_node.geom) > 0.001;

    IF conflict_names IS NOT NULL THEN
        RAISE EXCEPTION '기존 청계산 key_place와 충돌: %', conflict_names;
    END IF;

    SELECT string_agg(format('%s(node %s)', seed.place_nm, seed.node_id), ', ' ORDER BY seed.place_nm)
    INTO conflict_names
    FROM seed_key_places AS seed
    JOIN public.trail_node AS node ON node.node_id = seed.node_id
    WHERE node.place_id IS NOT NULL
      AND NOT EXISTS (
          SELECT 1 FROM public.key_place AS place
          WHERE place.place_id = node.place_id
            AND place.mountain_id = 7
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
    7, dataset.dataset_id, seed.place_nm, seed.place_type_cd,
    node.geom, seed.verify_status_cd, 'Y'
FROM seed_key_places AS seed
JOIN public.trail_node AS node ON node.node_id = seed.node_id
CROSS JOIN LATERAL (
    SELECT dataset_id FROM public.source_dataset
    WHERE dataset_nm = 'ORDA 청계산 주요지점' AND data_ver = 'v1'
) AS dataset
WHERE NOT EXISTS (
    SELECT 1 FROM public.key_place AS existing
    WHERE existing.mountain_id = 7 AND existing.place_nm = seed.place_nm
);

UPDATE public.trail_node AS node
SET place_id = place.place_id
FROM seed_key_places AS seed
JOIN public.key_place AS place
  ON place.mountain_id = 7 AND place.place_nm = seed.place_nm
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
    WHERE place.mountain_id = 7
      AND place.dataset_id = (
          SELECT dataset_id FROM public.source_dataset
          WHERE dataset_nm = 'ORDA 청계산 주요지점' AND data_ver = 'v1'
      );

    SELECT COUNT(*) INTO linked_count
    FROM seed_key_places AS seed
    JOIN public.trail_node AS node ON node.node_id = seed.node_id
    JOIN public.key_place AS place
      ON place.place_id = node.place_id
     AND place.mountain_id = 7
     AND place.place_nm = seed.place_nm;

    IF place_count <> 8 OR linked_count <> 8 THEN
        RAISE EXCEPTION '청계산 key_place 검증 실패: place %, node 연결 %', place_count, linked_count;
    END IF;
END
$$;

COMMIT;

WITH components AS (
    SELECT component, node
    FROM pgr_connectedComponents(
        'SELECT edge_id AS id, source_node_id AS source, target_node_id AS target, '
        'length_m::float8 AS cost FROM public.trail_edge '
        'WHERE mountain_id = 7 AND pass_yn = ''Y'''
    )
)
SELECT
    mountain.mountain_nm,
    place.place_id,
    place.place_type_cd,
    place.place_nm,
    place.verify_status_cd,
    node.node_id,
    component.component AS component_no,
    round(ST_X(ST_Transform(node.geom, 4326))::numeric, 7) AS longitude,
    round(ST_Y(ST_Transform(node.geom, 4326))::numeric, 7) AS latitude
FROM public.key_place AS place
JOIN public.mountain AS mountain ON mountain.mountain_id = place.mountain_id
JOIN public.trail_node AS node ON node.place_id = place.place_id
LEFT JOIN components AS component ON component.node = node.node_id
WHERE place.dataset_id = (
    SELECT dataset_id FROM public.source_dataset
    WHERE dataset_nm = 'ORDA 청계산 주요지점' AND data_ver = 'v1'
)
ORDER BY place.place_type_cd, place.place_nm;
