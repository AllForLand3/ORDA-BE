-- 북한산 key_place Seed
--
-- 공개 위치에서 가장 가까운 북한산 trail_node를 사용한다.
-- 구기·비봉탐방지원센터는 서로 다른 최단 노드이므로 각각의 방면 지점으로 분리한다.
-- 칼바위능선은 하나의 점이 아닌 선형 코스이므로 임의 대표 노드를 만들지 않는다.
-- 모든 지점은 출발/도착 구분 없이 같은 key_place 목록에서 상호 선택할 수 있다.

BEGIN;

DO $$
BEGIN
    IF (SELECT COUNT(*) FROM public.mountain WHERE mountain_id = 5 AND mountain_nm = '북한산') <> 1 THEN
        RAISE EXCEPTION '북한산(mountain_id 5)을 찾을 수 없습니다.';
    END IF;
END
$$;

SELECT pg_advisory_xact_lock(5179, 5);

INSERT INTO public.source_dataset (
    dataset_nm, origin_cd, data_type_cd, provider_nm, source_url,
    collect_de, data_ver, dataset_desc
)
VALUES (
    'ORDA 북한산 주요지점', 'TEAM', 'PLACE', 'ORDA',
    'https://main.knps.or.kr/front/portal/visit/parkMap.do?parkId=121500',
    DATE '2026-12-01', 'v1',
    '백운대·북한산성·구기·비봉·불광·정릉 방향 출발지와 백운대, 원효봉, 의상봉, 문수봉, 비봉, 사모바위, 족두리봉, 대남문, 보국문. 국립공원 공식 안내와 공개 위치 및 현재 DB 최단 노드 검증 결과를 반영.'
)
ON CONFLICT (dataset_nm, data_ver) DO NOTHING;

DO $$
BEGIN
    IF (
        SELECT COUNT(*) FROM public.source_dataset
        WHERE dataset_nm = 'ORDA 북한산 주요지점' AND data_ver = 'v1'
    ) <> 1 THEN
        RAISE EXCEPTION '북한산 주요지점 source_dataset은 정확히 1개여야 합니다.';
    END IF;

    IF EXISTS (
        SELECT 1 FROM public.source_dataset
        WHERE dataset_nm = 'ORDA 북한산 주요지점'
          AND data_ver = 'v1'
          AND (origin_cd, data_type_cd, provider_nm)
              IS DISTINCT FROM ('TEAM'::varchar, 'PLACE'::varchar, 'ORDA'::varchar)
    ) THEN
        RAISE EXCEPTION '기존 북한산 주요지점 source_dataset 메타데이터가 충돌합니다.';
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
    ('BAEGUNDAE_CENTER', '백운대탐방지원센터 방면', 'ENTRANCE', 1096,
     126.9912921, 37.6581513, 51.95, 0.50,
     '백운대탐방지원센터 공개 위치에서 북한산 node 1096이 최단.'),
    ('BUKHANSANSEONG_CENTER', '북한산성탐방지원센터 방면', 'ENTRANCE', 1148,
     126.9496150, 37.6550853, 36.45, 0.50,
     '북한산성탐방지원센터 공개 위치에서 북한산 node 1148이 최단.'),
    ('GUGI_CENTER', '구기탐방지원센터 방면', 'ENTRANCE', 1029,
     126.9617186, 37.6163189, 467.36, 0.50,
     '구기탐방지원센터 공개 위치에서 북한산 node 1029가 최단. 현재 네트워크와 거리가 있어 검토 필요.'),
    ('BIBONG_CENTER', '비봉탐방지원센터 방면', 'ENTRANCE', 1018,
     126.9535640, 37.6184406, 312.38, 0.50,
     '비봉탐방지원센터 공개 위치에서 북한산 node 1018이 최단. 현재 네트워크와 거리가 있어 검토 필요.'),
    ('BULGWANG_CENTER', '불광공원지킴터 방면', 'ENTRANCE', 1124,
     126.9362380, 37.6231162, 192.24, 0.50,
     '사용자가 지칭한 불광탐방지원센터를 공식·공개 자료의 불광공원지킴터/불광사 방향으로 해석. 불광사 공개 위치에서 node 1124가 최단.'),
    ('JEONGNEUNG_CENTER', '정릉탐방지원센터 방면', 'ENTRANCE', 1047,
     126.9960890, 37.6191240, 62.73, 0.50,
     '정릉탐방지원센터 공개 위치에서 북한산 node 1047이 최단.'),
    ('BAEGUNDAE', '백운대 인근', 'SUMMIT', 1190,
     126.9780032, 37.6586301, 110.89, 0.50,
     '백운대 공개 위치에서 북한산 node 1190이 최단.'),
    ('WONHYOBONG', '원효봉 인근', 'SUMMIT', 1184,
     126.9648057, 37.6575457, 100.35, 0.50,
     '원효봉 공개 위치에서 북한산 node 1184가 최단.'),
    ('UISANGBONG', '의상봉·의상능선 인근', 'SUMMIT', 1145,
     126.9605663, 37.6481693, 7.77, 0.50,
     '의상봉 공개 위치에서 북한산 node 1145가 최단. 의상능선 코스의 이름 있는 시작 봉우리로 사용.'),
    ('MUNSUBONG', '문수봉 인근', 'SUMMIT', 1157,
     126.9716333, 37.6324277, 99.47, 0.50,
     '문수봉 공개 위치에서 북한산 node 1157이 최단.'),
    ('BIBONG', '비봉 인근', 'SUMMIT', 1033,
     126.9562534, 37.6256059, 167.56, 0.50,
     '비봉 공개 위치에서 북한산 node 1033이 최단.'),
    ('SAMOBAWI', '사모바위 인근', 'VIEW', 1038,
     126.9595960, 37.6281040, 22.10, 0.50,
     '사모바위 공개 위치에서 북한산 node 1038이 최단.'),
    ('JOKDURIBONG', '족두리봉 인근', 'SUMMIT', 1121,
     126.9429592, 37.6179598, 71.86, 0.50,
     '족두리봉 공개 위치에서 북한산 node 1121이 최단.'),
    ('DAENAMMUN', '대남문 인근', 'ETC', 1043,
     126.9744274, 37.6319139, 4.10, 0.50,
     '대남문 공개 위치에서 북한산 node 1043이 최단.'),
    ('BOGUKMUN', '보국문 인근', 'ETC', 1062,
     126.9828630, 37.6359562, 6.59, 0.50,
     '보국문 공개 위치에서 북한산 node 1062가 최단.');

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
                   WHERE nearest.mountain_id = 5
                   ORDER BY ST_Distance(
                                nearest.geom,
                                ST_Transform(ST_SetSRID(ST_MakePoint(seed.anchor_lon, seed.anchor_lat), 4326), 5179)
                            ), nearest.node_id
                   LIMIT 1
               ) AS nearest_node_id,
               (
                   SELECT COUNT(*) FROM public.trail_edge AS edge
                   WHERE edge.mountain_id = 5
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
    WHERE mountain_id IS DISTINCT FROM 5::bigint
       OR nearest_node_id IS DISTINCT FROM node_id
       OR abs(actual_distance_m - expected_distance_m) > distance_tolerance_m
       OR active_edge_count = 0;

    IF invalid_names IS NOT NULL THEN
        RAISE EXCEPTION '북한산 최단 노드 검증 실패: %', invalid_names;
    END IF;
END
$$;

-- 선택한 모든 지점은 현재 북한산 주 연결요소에 있어야 한다.
DO $$
DECLARE
    invalid_components text;
BEGIN
    WITH components AS (
        SELECT component, node
        FROM pgr_connectedComponents(
            'SELECT edge_id AS id, source_node_id AS source, target_node_id AS target, '
            'length_m::float8 AS cost FROM public.trail_edge '
            'WHERE mountain_id = 5 AND pass_yn = ''Y'''
        )
    )
    SELECT string_agg(seed.place_nm, ', ' ORDER BY seed.place_nm)
    INTO invalid_components
    FROM seed_key_places AS seed
    LEFT JOIN components AS component ON component.node = seed.node_id
    WHERE component.component IS DISTINCT FROM 1014::bigint;

    IF invalid_components IS NOT NULL THEN
        RAISE EXCEPTION '북한산 주 연결요소(component 1014)에서 벗어난 지점: %', invalid_components;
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
      ON existing.mountain_id = 5 AND existing.place_nm = seed.place_nm
    LEFT JOIN public.trail_node AS expected_node
      ON expected_node.node_id = seed.node_id AND expected_node.place_id = existing.place_id
    WHERE expected_node.node_id IS NULL
       OR existing.place_type_cd IS DISTINCT FROM seed.place_type_cd
       OR existing.verify_status_cd IS DISTINCT FROM 'UNVERIFIED'::varchar
       OR existing.use_yn IS DISTINCT FROM 'Y'::bpchar
       OR ST_Distance(existing.geom, expected_node.geom) > 0.001;

    IF conflict_names IS NOT NULL THEN
        RAISE EXCEPTION '기존 북한산 key_place와 충돌: %', conflict_names;
    END IF;

    SELECT string_agg(format('%s(node %s)', seed.place_nm, seed.node_id), ', ' ORDER BY seed.place_nm)
    INTO conflict_names
    FROM seed_key_places AS seed
    JOIN public.trail_node AS node ON node.node_id = seed.node_id
    WHERE node.place_id IS NOT NULL
      AND NOT EXISTS (
          SELECT 1 FROM public.key_place AS place
          WHERE place.place_id = node.place_id
            AND place.mountain_id = 5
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
    5, dataset.dataset_id, seed.place_nm, seed.place_type_cd,
    node.geom, 'UNVERIFIED', 'Y'
FROM seed_key_places AS seed
JOIN public.trail_node AS node ON node.node_id = seed.node_id
CROSS JOIN LATERAL (
    SELECT dataset_id FROM public.source_dataset
    WHERE dataset_nm = 'ORDA 북한산 주요지점' AND data_ver = 'v1'
) AS dataset
WHERE NOT EXISTS (
    SELECT 1 FROM public.key_place AS existing
    WHERE existing.mountain_id = 5 AND existing.place_nm = seed.place_nm
);

UPDATE public.trail_node AS node
SET place_id = place.place_id
FROM seed_key_places AS seed
JOIN public.key_place AS place
  ON place.mountain_id = 5 AND place.place_nm = seed.place_nm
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
    WHERE place.mountain_id = 5
      AND place.dataset_id = (
          SELECT dataset_id FROM public.source_dataset
          WHERE dataset_nm = 'ORDA 북한산 주요지점' AND data_ver = 'v1'
      );

    SELECT COUNT(*) INTO linked_count
    FROM seed_key_places AS seed
    JOIN public.trail_node AS node ON node.node_id = seed.node_id
    JOIN public.key_place AS place
      ON place.place_id = node.place_id
     AND place.mountain_id = 5
     AND place.place_nm = seed.place_nm;

    IF place_count <> 15 OR linked_count <> 15 THEN
        RAISE EXCEPTION '북한산 key_place 검증 실패: place %, node 연결 %', place_count, linked_count;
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
    WHERE dataset_nm = 'ORDA 북한산 주요지점' AND data_ver = 'v1'
)
ORDER BY place.place_type_cd, place.place_nm;
