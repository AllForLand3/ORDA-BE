-- 수락산 key_place Seed: 최종 21개
-- 출발/도착 구분 없이 상호 선택하며, 정확한 장소점이 아니면 방면/인근으로 표시한다.
BEGIN;
SELECT pg_advisory_xact_lock(5179, 10);

DO $$
BEGIN
 IF (SELECT COUNT(*) FROM public.mountain WHERE mountain_id=10 AND mountain_nm='수락산') <> 1 THEN
  RAISE EXCEPTION '수락산(mountain_id 10)을 찾을 수 없습니다.';
 END IF;
END $$;

INSERT INTO public.source_dataset
(dataset_nm,origin_cd,data_type_cd,provider_nm,source_url,collect_de,data_ver,dataset_desc)
VALUES ('ORDA 수락산 주요지점','TEAM','PLACE','ORDA',NULL,CURRENT_DATE,'v1',
'수락산 최종 주요지점 21개. 확정 노드, 원천 trail_spot 최근접성, 활성 네트워크 연결을 검증.')
ON CONFLICT (dataset_nm,data_ver) DO NOTHING;

DO $$
BEGIN
 IF (SELECT COUNT(*) FROM public.source_dataset WHERE dataset_nm='ORDA 수락산 주요지점' AND data_ver='v1') <> 1 THEN
  RAISE EXCEPTION '수락산 source_dataset은 정확히 1개여야 합니다.';
 END IF;
 IF EXISTS (SELECT 1 FROM public.source_dataset WHERE dataset_nm='ORDA 수락산 주요지점' AND data_ver='v1'
  AND (origin_cd,data_type_cd,provider_nm) IS DISTINCT FROM ('TEAM'::varchar,'PLACE'::varchar,'ORDA'::varchar)) THEN
  RAISE EXCEPTION '수락산 source_dataset 메타데이터가 충돌합니다.';
 END IF;
END $$;

CREATE TEMP TABLE seed_key_places(
 seed_key varchar(40) PRIMARY KEY, place_nm varchar(120) NOT NULL UNIQUE,
 place_type_cd varchar(20) NOT NULL, node_id bigint NOT NULL UNIQUE,
 verify_status_cd varchar(20) NOT NULL, expected_spot_id bigint NOT NULL UNIQUE,
 expected_distance_m float8 NOT NULL, distance_tolerance_m float8 NOT NULL, note text NOT NULL
) ON COMMIT DROP;

INSERT INTO seed_key_places VALUES
    ('N2084', '수락산역(수락골·벽운계곡) 방면', 'ENTRANCE', 2084, 'UNVERIFIED', 3856, 0.00, 0.10, '확정 node 2084; 원천 spot 3856 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N2048', '수락산역(노원골) 방면', 'ENTRANCE', 2048, 'UNVERIFIED', 3803, 0.00, 0.10, '확정 node 2048; 원천 spot 3803 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N2069', '불암산역(동막골) 방면', 'ENTRANCE', 2069, 'UNVERIFIED', 3861, 0.00, 0.10, '확정 node 2069; 원천 spot 3861 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N2075', '수락산 정상', 'SUMMIT', 2075, 'VERIFIED', 3817, 0.00, 0.05, '확정 node 2075; 원천 spot 3817 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N2036', '도솔봉 인근', 'SUMMIT', 2036, 'UNVERIFIED', 3828, 0.00, 0.10, '확정 node 2036; 원천 spot 3828 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1965', '기차바위 인근', 'VIEW', 1965, 'UNVERIFIED', 3549, 0.00, 0.10, '확정 node 1965; 원천 spot 3549 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N2073', '철모바위', 'VIEW', 2073, 'UNVERIFIED', 3815, 0.00, 0.05, '확정 node 2073; 원천 spot 3815 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N2078', '치마바위 정상', 'VIEW', 2078, 'UNVERIFIED', 3824, 0.00, 0.05, '확정 node 2078; 원천 spot 3824 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N2079', '수락산장 인근', 'ETC', 2079, 'UNVERIFIED', 3773, 5.99, 0.25, '확정 node 2079; 원천 spot 3773 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N2003', '흥국사 인근', 'ETC', 2003, 'UNVERIFIED', 3611, 60.46, 0.25, '확정 node 2003; 원천 spot 3611 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N2028', '내원암 인근', 'ETC', 2028, 'UNVERIFIED', 3762, 151.90, 0.25, '확정 node 2028; 원천 spot 3762 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N2002', '의정부 북서측 등산로 시작점', 'ENTRANCE', 2002, 'UNVERIFIED', 3503, 0.00, 0.10, '확정 node 2002; 원천 spot 3503 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N2000', '의정부 북측 등산로 시작점', 'ENTRANCE', 2000, 'UNVERIFIED', 3532, 0.00, 0.10, '확정 node 2000; 원천 spot 3532 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N2001', '수락산 북동측 등산로 시작점', 'ENTRANCE', 2001, 'UNVERIFIED', 3551, 0.00, 0.10, '확정 node 2001; 원천 spot 3551 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1973', '장암동 방면 등산로 시작점', 'ENTRANCE', 1973, 'UNVERIFIED', 3514, 0.00, 0.10, '확정 node 1973; 원천 spot 3514 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1952', '수락산 서측 등산로 시작점', 'ENTRANCE', 1952, 'UNVERIFIED', 3504, 0.00, 0.10, '확정 node 1952; 원천 spot 3504 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N2009', '청학동 동측 등산로 시작점', 'ENTRANCE', 2009, 'UNVERIFIED', 3591, 0.00, 0.10, '확정 node 2009; 원천 spot 3591 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N2086', '별내 남측 등산로 시작점', 'ENTRANCE', 2086, 'UNVERIFIED', 3848, 0.00, 0.10, '확정 node 2086; 원천 spot 3848 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N2033', '덕릉고개 방면 등산로 시작점', 'ENTRANCE', 2033, 'UNVERIFIED', 3819, 0.00, 0.10, '확정 node 2033; 원천 spot 3819 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N2083', '수락산 남서측 등산로 시작점', 'ENTRANCE', 2083, 'UNVERIFIED', 3808, 0.00, 0.10, '확정 node 2083; 원천 spot 3808 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N2060', '수락산 남측 등산로 시작점', 'ENTRANCE', 2060, 'UNVERIFIED', 3806, 0.00, 0.10, '확정 node 2060; 원천 spot 3806 기준 최근접 검증. 비일치 장소는 방면/인근 표기.');

DO $$
DECLARE invalid text;
BEGIN
 IF (SELECT COUNT(*) FROM seed_key_places) <> 21 THEN RAISE EXCEPTION '수락산 Seed는 21개여야 합니다.'; END IF;
 WITH checked AS (
  SELECT s.*,n.mountain_id node_mountain_id,p.mountain_id spot_mountain_id,
   ST_Distance(n.geom,p.geom) actual_distance_m,
   (SELECT x.node_id FROM public.trail_node x WHERE x.mountain_id=10
    ORDER BY ST_Distance(x.geom,p.geom),x.node_id LIMIT 1) nearest_node_id,
   (SELECT COUNT(*) FROM public.trail_edge e WHERE e.mountain_id=10 AND e.pass_yn='Y'
    AND s.node_id IN(e.source_node_id,e.target_node_id)) active_edge_count
  FROM seed_key_places s
  LEFT JOIN public.trail_node n ON n.node_id=s.node_id
  LEFT JOIN public.trail_spot p ON p.spot_id=s.expected_spot_id
 )
 SELECT string_agg(format('%s(node %s, nearest %s, distance %sm)',place_nm,node_id,nearest_node_id,
  round(actual_distance_m::numeric,2)),', ' ORDER BY place_nm) INTO invalid
 FROM checked WHERE node_mountain_id IS DISTINCT FROM 10::bigint OR spot_mountain_id IS DISTINCT FROM 10::bigint
  OR nearest_node_id IS DISTINCT FROM node_id OR abs(actual_distance_m-expected_distance_m)>distance_tolerance_m
  OR active_edge_count=0;
 IF invalid IS NOT NULL THEN RAISE EXCEPTION '수락산 최근접 노드/원천 지점 검증 실패: %',invalid; END IF;
END $$;

CREATE TEMP TABLE seed_components ON COMMIT DROP AS
SELECT component,node FROM pgr_connectedComponents(
 'SELECT edge_id AS id, source_node_id AS source, target_node_id AS target, length_m::float8 AS cost '
 || 'FROM public.trail_edge WHERE mountain_id=10 AND pass_yn=''Y''');

DO $$
DECLARE ref_component bigint; invalid text;
BEGIN
 SELECT component INTO ref_component FROM seed_components WHERE node=2075;
 SELECT string_agg(s.node_id::text,', ' ORDER BY s.node_id) INTO invalid
 FROM seed_key_places s LEFT JOIN seed_components c ON c.node=s.node_id
 WHERE c.component IS DISTINCT FROM ref_component;
 IF ref_component IS NULL OR invalid IS NOT NULL THEN
  RAISE EXCEPTION '수락산 활성 네트워크 연결 실패: 기준 %, 미연결 %',ref_component,invalid;
 END IF;
END $$;

DO $$
DECLARE conflicts text;
BEGIN
 SELECT string_agg(s.place_nm,', ' ORDER BY s.place_nm) INTO conflicts
 FROM seed_key_places s JOIN public.key_place k ON k.mountain_id=10 AND k.place_nm=s.place_nm
 LEFT JOIN public.trail_node n ON n.node_id=s.node_id AND n.place_id=k.place_id
 GROUP BY s.place_nm,s.place_type_cd
 HAVING COUNT(k.place_id)<>1 OR bool_or(n.node_id IS NULL)
  OR bool_or(k.place_type_cd IS DISTINCT FROM s.place_type_cd)
  OR bool_or(k.verify_status_cd IS DISTINCT FROM s.verify_status_cd)
  OR bool_or(k.use_yn IS DISTINCT FROM 'Y');
 IF conflicts IS NOT NULL THEN RAISE EXCEPTION '수락산 기존 이름/노드 충돌: %',conflicts; END IF;
 SELECT string_agg(s.node_id::text,', ' ORDER BY s.node_id) INTO conflicts
 FROM seed_key_places s JOIN public.trail_node n ON n.node_id=s.node_id
 JOIN public.key_place k ON k.place_id=n.place_id
 WHERE k.mountain_id IS DISTINCT FROM 10::bigint OR k.place_nm IS DISTINCT FROM s.place_nm
  OR k.place_type_cd IS DISTINCT FROM s.place_type_cd;
 IF conflicts IS NOT NULL THEN RAISE EXCEPTION '수락산 trail_node.place_id 충돌: %',conflicts; END IF;
END $$;

UPDATE public.key_place k SET
 dataset_id=d.dataset_id,place_type_cd=s.place_type_cd,geom=n.geom
FROM seed_key_places s JOIN public.trail_node n ON n.node_id=s.node_id
CROSS JOIN (SELECT dataset_id FROM public.source_dataset
 WHERE dataset_nm='ORDA 수락산 주요지점' AND data_ver='v1') d
WHERE k.mountain_id=10 AND k.place_nm=s.place_nm;

INSERT INTO public.key_place(mountain_id,dataset_id,place_nm,place_type_cd,geom,verify_status_cd,use_yn)
SELECT 10,d.dataset_id,s.place_nm,s.place_type_cd,n.geom,s.verify_status_cd,'Y'
FROM seed_key_places s JOIN public.trail_node n ON n.node_id=s.node_id
CROSS JOIN (SELECT dataset_id FROM public.source_dataset
 WHERE dataset_nm='ORDA 수락산 주요지점' AND data_ver='v1') d
WHERE NOT EXISTS(SELECT 1 FROM public.key_place k WHERE k.mountain_id=10 AND k.place_nm=s.place_nm);

UPDATE public.trail_node n SET place_id=k.place_id
FROM seed_key_places s JOIN public.key_place k ON k.mountain_id=10 AND k.place_nm=s.place_nm
WHERE n.node_id=s.node_id AND n.mountain_id=10 AND n.place_id IS DISTINCT FROM k.place_id;

UPDATE public.key_place k SET use_yn='N'
WHERE k.mountain_id=10 AND k.use_yn='Y'
 AND k.dataset_id=(SELECT dataset_id FROM public.source_dataset WHERE dataset_nm='ORDA 수락산 주요지점' AND data_ver='v1')
 AND EXISTS(SELECT 1 FROM public.trail_node n WHERE n.place_id=k.place_id AND n.mountain_id=10)
 AND NOT EXISTS(SELECT 1 FROM seed_key_places s JOIN public.trail_node n ON n.node_id=s.node_id WHERE n.place_id=k.place_id);

DO $$
DECLARE selected_count int; active_count int;
BEGIN
 SELECT COUNT(*) INTO selected_count FROM seed_key_places s
 JOIN public.trail_node n ON n.node_id=s.node_id AND n.mountain_id=10
 JOIN public.key_place k ON k.place_id=n.place_id AND k.mountain_id=10 AND k.place_nm=s.place_nm
  AND k.place_type_cd=s.place_type_cd AND k.verify_status_cd=s.verify_status_cd AND k.use_yn='Y'
  AND ST_Distance(k.geom,n.geom)<=0.001;
 SELECT COUNT(*) INTO active_count FROM public.key_place k WHERE k.mountain_id=10 AND k.use_yn='Y'
  AND k.dataset_id=(SELECT dataset_id FROM public.source_dataset WHERE dataset_nm='ORDA 수락산 주요지점' AND data_ver='v1')
  AND k.verify_status_cd<>'REJECTED' AND EXISTS(SELECT 1 FROM public.trail_node n WHERE n.place_id=k.place_id AND n.mountain_id=10);
 IF selected_count<>21 OR active_count<>21 THEN
  RAISE EXCEPTION '수락산 최종 검증 실패: 선택 %, 활성 % (기대 21)',selected_count,active_count;
 END IF;
END $$;
COMMIT;

SELECT n.node_id,k.place_nm,k.place_type_cd,k.verify_status_cd,k.use_yn
FROM public.trail_node n JOIN public.key_place k ON k.place_id=n.place_id
WHERE n.mountain_id=10 AND k.use_yn='Y'
ORDER BY k.place_type_cd,k.place_nm;
