BEGIN;

-- 주요지점 데이터셋 등록
INSERT INTO public.source_dataset (
    dataset_nm,
    origin_cd,
    data_type_cd,
    provider_nm,
    collect_de,
    data_ver,
    dataset_desc
)
VALUES (
    'ORDA 관악산 주요지점',
    'TEAM',
    'PLACE',
    'ORDA',
    CURRENT_DATE,
    'v1',
    '관악산 대표 출발지 및 주요 봉우리'
)
ON CONFLICT DO NOTHING;

-- 등록할 주요지점과 기존 노드 매핑
CREATE TEMP TABLE seed_key_places (
    place_nm VARCHAR(100),
    place_type_cd VARCHAR(20),
    node_id BIGINT
) ON COMMIT DROP;

INSERT INTO seed_key_places VALUES
    ('관악산공원 방면 등산로 시작점', 'ENTRANCE', 637),
    ('과천향교 방면 등산로 시작점', 'ENTRANCE', 568),
    ('사당역·관음사 방면 등산로 시작점', 'ENTRANCE', 650),
    ('서울대 건설환경종합연구소 방면 시작점', 'ENTRANCE', 740),
    ('연주대', 'SUMMIT', 593),
    ('국기봉', 'ETC', 6);

-- 주요지점 등록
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
    m.mountain_id,
    d.dataset_id,
    s.place_nm,
    s.place_type_cd,
    n.geom,
    'UNVERIFIED',
    'Y'
FROM seed_key_places s
JOIN public.trail_node n
    ON n.node_id = s.node_id
JOIN public.mountain m
    ON m.mountain_id = n.mountain_id
JOIN public.source_dataset d
    ON d.dataset_nm = 'ORDA 관악산 주요지점'
WHERE m.mountain_nm = '관악산'
  AND NOT EXISTS (
      SELECT 1
      FROM public.key_place k
      WHERE k.mountain_id = m.mountain_id
        AND k.place_nm = s.place_nm
  );

-- 주요지점과 노드 연결
UPDATE public.trail_node n
SET place_id = k.place_id
FROM seed_key_places s
JOIN public.mountain m
    ON m.mountain_nm = '관악산'
JOIN public.key_place k
    ON k.mountain_id = m.mountain_id
   AND k.place_nm = s.place_nm
WHERE n.node_id = s.node_id
  AND n.mountain_id = m.mountain_id
  AND n.place_id IS NULL;

COMMIT;