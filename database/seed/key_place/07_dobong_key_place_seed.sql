-- 도봉산 key_place Seed: 최종 21개
-- 출발/도착 구분 없이 상호 선택하며, 정확한 장소점이 아니면 방면/인근으로 표시한다.
BEGIN;
SELECT pg_advisory_xact_lock(5179, 8);

DO $$
BEGIN
 IF (SELECT COUNT(*) FROM public.mountain WHERE mountain_id=8 AND mountain_nm='도봉산') <> 1 THEN
  RAISE EXCEPTION '도봉산(mountain_id 8)을 찾을 수 없습니다.';
 END IF;
END $$;

INSERT INTO public.source_dataset
(dataset_nm,origin_cd,data_type_cd,provider_nm,source_url,collect_de,data_ver,dataset_desc)
VALUES ('ORDA 도봉산 주요지점','TEAM','PLACE','ORDA',NULL,CURRENT_DATE,'v1',
'도봉산 최종 주요지점 21개. 확정 노드, 원천 trail_spot 최근접성, 활성 네트워크 연결을 검증.')
ON CONFLICT (dataset_nm,data_ver) DO NOTHING;

DO $$
BEGIN
 IF (SELECT COUNT(*) FROM public.source_dataset WHERE dataset_nm='ORDA 도봉산 주요지점' AND data_ver='v1') <> 1 THEN
  RAISE EXCEPTION '도봉산 source_dataset은 정확히 1개여야 합니다.';
 END IF;
 IF EXISTS (SELECT 1 FROM public.source_dataset WHERE dataset_nm='ORDA 도봉산 주요지점' AND data_ver='v1'
  AND (origin_cd,data_type_cd,provider_nm) IS DISTINCT FROM ('TEAM'::varchar,'PLACE'::varchar,'ORDA'::varchar)) THEN
  RAISE EXCEPTION '도봉산 source_dataset 메타데이터가 충돌합니다.';
 END IF;
END $$;

CREATE TEMP TABLE seed_key_places(
 seed_key varchar(40) PRIMARY KEY, place_nm varchar(120) NOT NULL UNIQUE,
 place_type_cd varchar(20) NOT NULL, node_id bigint NOT NULL UNIQUE,
 verify_status_cd varchar(20) NOT NULL, expected_spot_id bigint NOT NULL UNIQUE,
 expected_distance_m float8 NOT NULL, distance_tolerance_m float8 NOT NULL, note text NOT NULL
) ON COMMIT DROP;

INSERT INTO seed_key_places VALUES
    ('N1703', '도봉탐방지원센터(도봉산역·공영주차장) 방면', 'ENTRANCE', 1703, 'UNVERIFIED', 3395, 0.00, 0.10, '확정 node 1703; 원천 spot 3395 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1777', '원도봉탐방지원센터(망월사역) 방면', 'ENTRANCE', 1777, 'UNVERIFIED', 3378, 0.00, 0.10, '확정 node 1777; 원천 spot 3378 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1808', '회룡탐방지원센터(회룡역) 방면', 'ENTRANCE', 1808, 'UNVERIFIED', 3368, 0.00, 0.10, '확정 node 1808; 원천 spot 3368 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1644', '우이암(우이·무수골 방향) 인근', 'ENTRANCE', 1644, 'UNVERIFIED', 3203, 0.00, 0.10, '확정 node 1644; 원천 spot 3203 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1753', '신선대·자운봉 인근', 'SUMMIT', 1753, 'UNVERIFIED', 3256, 0.00, 0.10, '확정 node 1753; 원천 spot 3256 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1750', '만장봉·선인봉 인근', 'SUMMIT', 1750, 'UNVERIFIED', 3265, 0.00, 0.10, '확정 node 1750; 원천 spot 3265 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1818', '오봉 인근', 'SUMMIT', 1818, 'UNVERIFIED', 3189, 0.00, 0.10, '확정 node 1818; 원천 spot 3189 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1847', '도봉산 북서측 등산로 시작점 1', 'ENTRANCE', 1847, 'UNVERIFIED', 3177, 0.00, 0.10, '확정 node 1847; 원천 spot 3177 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1839', '도봉산 서측 등산로 시작점', 'ENTRANCE', 1839, 'UNVERIFIED', 3176, 0.00, 0.10, '확정 node 1839; 원천 spot 3176 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1846', '도봉산 북서측 등산로 시작점 2', 'ENTRANCE', 1846, 'UNVERIFIED', 3180, 0.00, 0.10, '확정 node 1846; 원천 spot 3180 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1798', '도봉산 북측 등산로 시작점', 'ENTRANCE', 1798, 'UNVERIFIED', 3404, 0.00, 0.10, '확정 node 1798; 원천 spot 3404 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1812', '도봉산 북동측 등산로 시작점 1', 'ENTRANCE', 1812, 'UNVERIFIED', 3393, 0.00, 0.10, '확정 node 1812; 원천 spot 3393 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1803', '도봉산 북동측 등산로 시작점 2', 'ENTRANCE', 1803, 'UNVERIFIED', 3402, 0.00, 0.10, '확정 node 1803; 원천 spot 3402 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1857', '도봉산 동측 등산로 시작점 1', 'ENTRANCE', 1857, 'UNVERIFIED', 3403, 0.00, 0.10, '확정 node 1857; 원천 spot 3403 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1759', '도봉산 동측 등산로 시작점 2', 'ENTRANCE', 1759, 'UNVERIFIED', 3392, 0.00, 0.10, '확정 node 1759; 원천 spot 3392 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1721', '도봉산 동측 등산로 시작점 3', 'ENTRANCE', 1721, 'UNVERIFIED', 3394, 0.00, 0.10, '확정 node 1721; 원천 spot 3394 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1684', '도봉산 남동측 등산로 시작점 1', 'ENTRANCE', 1684, 'UNVERIFIED', 3397, 0.00, 0.10, '확정 node 1684; 원천 spot 3397 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1632', '도봉산 남서측 등산로 시작점 1', 'ENTRANCE', 1632, 'UNVERIFIED', 3197, 0.00, 0.10, '확정 node 1632; 원천 spot 3197 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1627', '도봉산 남서측 등산로 시작점 2', 'ENTRANCE', 1627, 'UNVERIFIED', 3217, 0.00, 0.10, '확정 node 1627; 원천 spot 3217 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1655', '도봉산 남동측 등산로 시작점 2', 'ENTRANCE', 1655, 'UNVERIFIED', 3336, 0.00, 0.10, '확정 node 1655; 원천 spot 3336 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1648', '도봉산 남측 등산로 시작점', 'ENTRANCE', 1648, 'UNVERIFIED', 3305, 0.00, 0.10, '확정 node 1648; 원천 spot 3305 기준 최근접 검증. 비일치 장소는 방면/인근 표기.');

DO $$
DECLARE invalid text;
BEGIN
 IF (SELECT COUNT(*) FROM seed_key_places) <> 21 THEN RAISE EXCEPTION '도봉산 Seed는 21개여야 합니다.'; END IF;
 WITH checked AS (
  SELECT s.*,n.mountain_id node_mountain_id,p.mountain_id spot_mountain_id,
   ST_Distance(n.geom,p.geom) actual_distance_m,
   (SELECT x.node_id FROM public.trail_node x WHERE x.mountain_id=8
    ORDER BY ST_Distance(x.geom,p.geom),x.node_id LIMIT 1) nearest_node_id,
   (SELECT COUNT(*) FROM public.trail_edge e WHERE e.mountain_id=8 AND e.pass_yn='Y'
    AND s.node_id IN(e.source_node_id,e.target_node_id)) active_edge_count
  FROM seed_key_places s
  LEFT JOIN public.trail_node n ON n.node_id=s.node_id
  LEFT JOIN public.trail_spot p ON p.spot_id=s.expected_spot_id
 )
 SELECT string_agg(format('%s(node %s, nearest %s, distance %sm)',place_nm,node_id,nearest_node_id,
  round(actual_distance_m::numeric,2)),', ' ORDER BY place_nm) INTO invalid
 FROM checked WHERE node_mountain_id IS DISTINCT FROM 8::bigint OR spot_mountain_id IS DISTINCT FROM 8::bigint
  OR nearest_node_id IS DISTINCT FROM node_id OR abs(actual_distance_m-expected_distance_m)>distance_tolerance_m
  OR active_edge_count=0;
 IF invalid IS NOT NULL THEN RAISE EXCEPTION '도봉산 최근접 노드/원천 지점 검증 실패: %',invalid; END IF;
END $$;

CREATE TEMP TABLE seed_components ON COMMIT DROP AS
SELECT component,node FROM pgr_connectedComponents(
 'SELECT edge_id AS id, source_node_id AS source, target_node_id AS target, length_m::float8 AS cost '
 || 'FROM public.trail_edge WHERE mountain_id=8 AND pass_yn=''Y''');

DO $$
DECLARE ref_component bigint; invalid text;
BEGIN
 SELECT component INTO ref_component FROM seed_components WHERE node=1753;
 SELECT string_agg(s.node_id::text,', ' ORDER BY s.node_id) INTO invalid
 FROM seed_key_places s LEFT JOIN seed_components c ON c.node=s.node_id
 WHERE c.component IS DISTINCT FROM ref_component;
 IF ref_component IS NULL OR invalid IS NOT NULL THEN
  RAISE EXCEPTION '도봉산 활성 네트워크 연결 실패: 기준 %, 미연결 %',ref_component,invalid;
 END IF;
END $$;

DO $$
DECLARE conflicts text;
BEGIN
 SELECT string_agg(s.place_nm,', ' ORDER BY s.place_nm) INTO conflicts
 FROM seed_key_places s JOIN public.key_place k ON k.mountain_id=8 AND k.place_nm=s.place_nm
 LEFT JOIN public.trail_node n ON n.node_id=s.node_id AND n.place_id=k.place_id
 GROUP BY s.place_nm,s.place_type_cd
 HAVING COUNT(k.place_id)<>1 OR bool_or(n.node_id IS NULL)
  OR bool_or(k.place_type_cd IS DISTINCT FROM s.place_type_cd)
  OR bool_or(k.verify_status_cd IS DISTINCT FROM s.verify_status_cd)
  OR bool_or(k.use_yn IS DISTINCT FROM 'Y');
 IF conflicts IS NOT NULL THEN RAISE EXCEPTION '도봉산 기존 이름/노드 충돌: %',conflicts; END IF;
 SELECT string_agg(s.node_id::text,', ' ORDER BY s.node_id) INTO conflicts
 FROM seed_key_places s JOIN public.trail_node n ON n.node_id=s.node_id
 JOIN public.key_place k ON k.place_id=n.place_id
 WHERE k.mountain_id IS DISTINCT FROM 8::bigint OR k.place_nm IS DISTINCT FROM s.place_nm
  OR k.place_type_cd IS DISTINCT FROM s.place_type_cd;
 IF conflicts IS NOT NULL THEN RAISE EXCEPTION '도봉산 trail_node.place_id 충돌: %',conflicts; END IF;
END $$;

UPDATE public.key_place k SET
 dataset_id=d.dataset_id,place_type_cd=s.place_type_cd,geom=n.geom
FROM seed_key_places s JOIN public.trail_node n ON n.node_id=s.node_id
CROSS JOIN (SELECT dataset_id FROM public.source_dataset
 WHERE dataset_nm='ORDA 도봉산 주요지점' AND data_ver='v1') d
WHERE k.mountain_id=8 AND k.place_nm=s.place_nm;

INSERT INTO public.key_place(mountain_id,dataset_id,place_nm,place_type_cd,geom,verify_status_cd,use_yn)
SELECT 8,d.dataset_id,s.place_nm,s.place_type_cd,n.geom,s.verify_status_cd,'Y'
FROM seed_key_places s JOIN public.trail_node n ON n.node_id=s.node_id
CROSS JOIN (SELECT dataset_id FROM public.source_dataset
 WHERE dataset_nm='ORDA 도봉산 주요지점' AND data_ver='v1') d
WHERE NOT EXISTS(SELECT 1 FROM public.key_place k WHERE k.mountain_id=8 AND k.place_nm=s.place_nm);

UPDATE public.trail_node n SET place_id=k.place_id
FROM seed_key_places s JOIN public.key_place k ON k.mountain_id=8 AND k.place_nm=s.place_nm
WHERE n.node_id=s.node_id AND n.mountain_id=8 AND n.place_id IS DISTINCT FROM k.place_id;

UPDATE public.key_place k SET use_yn='N'
WHERE k.mountain_id=8 AND k.use_yn='Y'
 AND k.dataset_id=(SELECT dataset_id FROM public.source_dataset WHERE dataset_nm='ORDA 도봉산 주요지점' AND data_ver='v1')
 AND EXISTS(SELECT 1 FROM public.trail_node n WHERE n.place_id=k.place_id AND n.mountain_id=8)
 AND NOT EXISTS(SELECT 1 FROM seed_key_places s JOIN public.trail_node n ON n.node_id=s.node_id WHERE n.place_id=k.place_id);

DO $$
DECLARE selected_count int; active_count int;
BEGIN
 SELECT COUNT(*) INTO selected_count FROM seed_key_places s
 JOIN public.trail_node n ON n.node_id=s.node_id AND n.mountain_id=8
 JOIN public.key_place k ON k.place_id=n.place_id AND k.mountain_id=8 AND k.place_nm=s.place_nm
  AND k.place_type_cd=s.place_type_cd AND k.verify_status_cd=s.verify_status_cd AND k.use_yn='Y'
  AND ST_Distance(k.geom,n.geom)<=0.001;
 SELECT COUNT(*) INTO active_count FROM public.key_place k WHERE k.mountain_id=8 AND k.use_yn='Y'
  AND k.dataset_id=(SELECT dataset_id FROM public.source_dataset WHERE dataset_nm='ORDA 도봉산 주요지점' AND data_ver='v1')
  AND k.verify_status_cd<>'REJECTED' AND EXISTS(SELECT 1 FROM public.trail_node n WHERE n.place_id=k.place_id AND n.mountain_id=8);
 IF selected_count<>21 OR active_count<>21 THEN
  RAISE EXCEPTION '도봉산 최종 검증 실패: 선택 %, 활성 % (기대 21)',selected_count,active_count;
 END IF;
END $$;
COMMIT;

SELECT n.node_id,k.place_nm,k.place_type_cd,k.verify_status_cd,k.use_yn
FROM public.trail_node n JOIN public.key_place k ON k.place_id=n.place_id
WHERE n.mountain_id=8 AND k.use_yn='Y'
ORDER BY k.place_type_cd,k.place_nm;
