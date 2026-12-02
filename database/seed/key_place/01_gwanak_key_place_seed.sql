
BEGIN;

-- =====================================================
-- 1. 주요지점 데이터셋 등록
-- =====================================================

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
    '관악산 대표 출발지, 정상 및 주요 경유지'
)
ON CONFLICT DO NOTHING;


-- =====================================================
-- 2. 주요지점과 기존 trail_node 매핑
-- =====================================================

CREATE TEMP TABLE seed_key_places (
    place_nm VARCHAR(100) NOT NULL,
    place_type_cd VARCHAR(20) NOT NULL,
    node_id BIGINT NOT NULL,
    PRIMARY KEY (place_nm),
    UNIQUE (node_id)
) ON COMMIT DROP;

INSERT INTO seed_key_places (
    place_nm,
    place_type_cd,
    node_id
)
VALUES
    -- 출발지 (4)
    ('관악산공원 방면 등산로 시작점', 'ENTRANCE', 637),
    ('과천향교 방면 등산로 시작점', 'ENTRANCE', 568),
    ('사당역·관음사 방면 등산로 시작점', 'ENTRANCE', 650),
    ('서울대 건설환경종합연구소 방면 시작점', 'ENTRANCE', 740),

    -- 정상 (1)
    ('연주대', 'SUMMIT', 593),

    -- 주요 경유지 (3)
    ('국기봉', 'ETC', 6),
    ('연주암', 'ETC', 581),
    ('정경백바위', 'ETC', 577),

    -- 조망 지점 (2)
    ('마당바위', 'VIEW', 26),
    ('거북바위', 'VIEW', 4);


-- =====================================================
-- 3. 매핑 데이터 검증
-- =====================================================

DO $$
DECLARE
    v_mountain_id BIGINT;
    v_dataset_id BIGINT;
BEGIN
    SELECT mountain_id
    INTO STRICT v_mountain_id
    FROM public.mountain
    WHERE mountain_nm = '관악산';

    SELECT dataset_id
    INTO STRICT v_dataset_id
    FROM public.source_dataset
    WHERE dataset_nm = 'ORDA 관악산 주요지점'
      AND data_ver = 'v1';

    -- 해당 노드가 관악산에 존재하는지 확인
    IF EXISTS (
        SELECT 1
        FROM seed_key_places s
        LEFT JOIN public.trail_node n
            ON n.node_id = s.node_id
           AND n.mountain_id = v_mountain_id
        WHERE n.node_id IS NULL
    ) THEN
        RAISE EXCEPTION
            '관악산에 존재하지 않는 node_id가 포함되어 있습니다.';
    END IF;

    -- 모든 노드는 활성화된 통행 가능 간선에 연결되어 있어야 함
    IF EXISTS (
        SELECT 1
        FROM seed_key_places s
        WHERE NOT EXISTS (
            SELECT 1
            FROM public.trail_edge e
            WHERE e.mountain_id = v_mountain_id
              AND e.pass_yn = 'Y'
              AND (e.source_node_id = s.node_id OR e.target_node_id = s.node_id)
        )
    ) THEN
        RAISE EXCEPTION
            '활성 통행 가능 간선에 연결되지 않은 관악산 node_id가 포함되어 있습니다.';
    END IF;

    -- 기존 노드가 다른 주요지점에 연결되어 있는지 확인
    IF EXISTS (
        SELECT 1
        FROM seed_key_places s
        JOIN public.trail_node n
            ON n.node_id = s.node_id
        LEFT JOIN public.key_place k
            ON k.place_id = n.place_id
        WHERE n.place_id IS NOT NULL
          AND (k.place_id IS NULL
           OR k.mountain_id IS DISTINCT FROM v_mountain_id
           OR k.place_nm IS DISTINCT FROM s.place_nm
           OR k.place_type_cd IS DISTINCT FROM s.place_type_cd)
    ) THEN
        RAISE EXCEPTION
            '이미 다른 주요지점에 연결된 노드가 있습니다.';
    END IF;

    -- 같은 이름의 주요지점이 다른 노드에 연결되어 있는지 확인
    IF EXISTS (
        SELECT 1
        FROM seed_key_places s
        JOIN public.key_place k
            ON k.mountain_id = v_mountain_id
           AND k.place_nm = s.place_nm
        JOIN public.trail_node n
            ON n.place_id = k.place_id
        WHERE n.node_id <> s.node_id
    ) THEN
        RAISE EXCEPTION
            '기존 주요지점과 새 노드 매핑이 일치하지 않습니다.';
    END IF;

    -- 동일 명칭의 주요지점이 여러 건 존재하는지 확인
    IF EXISTS (
        SELECT 1
        FROM public.key_place k
        JOIN seed_key_places s
            ON s.place_nm = k.place_nm
        WHERE k.mountain_id = v_mountain_id
        GROUP BY k.place_nm
        HAVING COUNT(*) > 1
    ) THEN
        RAISE EXCEPTION
            '동일한 이름의 주요지점이 중복 등록되어 있습니다.';
    END IF;

    -- 같은 이름의 기존 지점은 Seed 계약과 완전히 같을 때만 재사용
    IF EXISTS (
        SELECT 1
        FROM seed_key_places s
        JOIN public.trail_node n
            ON n.node_id = s.node_id
           AND n.mountain_id = v_mountain_id
        JOIN public.key_place k
            ON k.mountain_id = v_mountain_id
           AND k.place_nm = s.place_nm
        WHERE k.dataset_id IS DISTINCT FROM v_dataset_id
           OR k.place_type_cd IS DISTINCT FROM s.place_type_cd
           OR k.verify_status_cd IS DISTINCT FROM 'UNVERIFIED'
           OR k.use_yn IS DISTINCT FROM 'Y'
           OR k.geom IS NULL
           OR ST_IsEmpty(k.geom)
           OR NOT ST_Equals(k.geom, n.geom)
    ) THEN
        RAISE EXCEPTION
            '기존 관악산 주요지점의 데이터셋, 유형, 검수 상태, 활성 상태 또는 좌표가 Seed와 다릅니다.';
    END IF;
END
$$;


-- =====================================================
-- 4. key_place 등록
-- =====================================================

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
   AND d.data_ver = 'v1'
WHERE m.mountain_nm = '관악산'
  AND NOT EXISTS (
      SELECT 1
      FROM public.key_place k
      WHERE k.mountain_id = m.mountain_id
        AND k.place_nm = s.place_nm
  );


-- =====================================================
-- 5. trail_node.place_id 연결
-- =====================================================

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


-- =====================================================
-- 6. 최종 연결 검증
-- =====================================================

DO $$
DECLARE
    v_dataset_id BIGINT;
    v_selected_count INTEGER;
BEGIN
    SELECT dataset_id
    INTO STRICT v_dataset_id
    FROM public.source_dataset
    WHERE dataset_nm = 'ORDA 관악산 주요지점'
      AND data_ver = 'v1';

    IF EXISTS (
        SELECT 1
        FROM seed_key_places s
        LEFT JOIN public.trail_node n
            ON n.node_id = s.node_id
        LEFT JOIN public.key_place k
            ON k.place_id = n.place_id
        LEFT JOIN public.mountain m
            ON m.mountain_id = k.mountain_id
        WHERE k.place_id IS NULL
           OR k.place_nm IS DISTINCT FROM s.place_nm
           OR k.place_type_cd IS DISTINCT FROM s.place_type_cd
           OR m.mountain_nm IS DISTINCT FROM '관악산'
           OR k.dataset_id IS DISTINCT FROM v_dataset_id
           OR k.verify_status_cd IS DISTINCT FROM 'UNVERIFIED'
           OR k.use_yn IS DISTINCT FROM 'Y'
           OR k.geom IS NULL
           OR ST_IsEmpty(k.geom)
           OR NOT ST_Equals(k.geom, n.geom)
           OR NOT EXISTS (
               SELECT 1
               FROM public.trail_edge e
               WHERE e.mountain_id = n.mountain_id
                 AND e.pass_yn = 'Y'
                 AND (e.source_node_id = n.node_id OR e.target_node_id = n.node_id)
           )
    ) THEN
        RAISE EXCEPTION
            '관악산 주요지점 Seed 검증에 실패했습니다.';
    END IF;

    SELECT COUNT(*)
    INTO v_selected_count
    FROM seed_key_places s
    JOIN public.trail_node n
        ON n.node_id = s.node_id
    JOIN public.key_place k
        ON k.place_id = n.place_id;

    IF v_selected_count <> 10 THEN
        RAISE EXCEPTION
            '관악산 주요지점 Seed 개수 검증에 실패했습니다: % (기대 10)', v_selected_count;
    END IF;
END
$$;

COMMIT;
