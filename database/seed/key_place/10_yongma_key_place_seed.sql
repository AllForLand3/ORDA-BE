-- 용마산 key_place Seed: 최종 14개
-- 출발/도착 구분 없이 상호 선택하며, 정확한 장소점이 아니면 방면/인근으로 표시한다.
BEGIN;
SELECT pg_advisory_xact_lock(5179, 11);

DO $$
BEGIN
 IF (SELECT COUNT(*) FROM public.mountain WHERE mountain_id=11 AND mountain_nm='용마산') <> 1 THEN
  RAISE EXCEPTION '용마산(mountain_id 11)을 찾을 수 없습니다.';
 END IF;
END $$;

INSERT INTO public.source_dataset
(dataset_nm,origin_cd,data_type_cd,provider_nm,source_url,collect_de,data_ver,dataset_desc)
VALUES ('ORDA 용마산 주요지점','TEAM','PLACE','ORDA',NULL,CURRENT_DATE,'v1',
'용마산 최종 주요지점 14개. 확정 노드, 원천 trail_spot 최근접성, 활성 네트워크 연결을 검증.')
ON CONFLICT (dataset_nm,data_ver) DO NOTHING;

DO $$
BEGIN
 IF (SELECT COUNT(*) FROM public.source_dataset WHERE dataset_nm='ORDA 용마산 주요지점' AND data_ver='v1') <> 1 THEN
  RAISE EXCEPTION '용마산 source_dataset은 정확히 1개여야 합니다.';
 END IF;
 IF EXISTS (SELECT 1 FROM public.source_dataset WHERE dataset_nm='ORDA 용마산 주요지점' AND data_ver='v1'
  AND (origin_cd,data_type_cd,provider_nm) IS DISTINCT FROM ('TEAM'::varchar,'PLACE'::varchar,'ORDA'::varchar)) THEN
  RAISE EXCEPTION '용마산 source_dataset 메타데이터가 충돌합니다.';
 END IF;
END $$;

CREATE TEMP TABLE seed_key_places(
 seed_key varchar(40) PRIMARY KEY, place_nm varchar(120) NOT NULL UNIQUE,
 place_type_cd varchar(20) NOT NULL, node_id bigint NOT NULL UNIQUE,
 verify_status_cd varchar(20) NOT NULL, expected_spot_id bigint NOT NULL UNIQUE,
 expected_distance_m float8 NOT NULL, distance_tolerance_m float8 NOT NULL, note text NOT NULL
) ON COMMIT DROP;

INSERT INTO seed_key_places VALUES
    ('N2165', '용마산역 방면', 'ENTRANCE', 2165, 'UNVERIFIED', 3927, 0.00, 0.10, '확정 node 2165; 원천 spot 3927 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N2101', '사가정역(사가정공원) 방면', 'ENTRANCE', 2101, 'UNVERIFIED', 3990, 0.00, 0.10, '확정 node 2101; 원천 spot 3990 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N2169', '중곡역(긴고랑길) 방면', 'ENTRANCE', 2169, 'UNVERIFIED', 3962, 0.00, 0.10, '확정 node 2169; 원천 spot 3962 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N2095', '용마산3보루 인근', 'ETC', 2095, 'UNVERIFIED', 3981, 0.00, 0.10, '확정 node 2095; 원천 spot 3981 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N2105', '팔각정 인근 1', 'VIEW', 2105, 'UNVERIFIED', 3885, 4.12, 0.25, '확정 node 2105; 원천 spot 3885 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N2119', '팔각정 인근 2', 'VIEW', 2119, 'UNVERIFIED', 4015, 6.11, 0.25, '확정 node 2119; 원천 spot 4015 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N2113', '용마산 북측 등산로 시작점 1', 'ENTRANCE', 2113, 'UNVERIFIED', 3982, 0.00, 0.10, '확정 node 2113; 원천 spot 3982 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N2108', '용마산 북측 등산로 시작점 2', 'ENTRANCE', 2108, 'UNVERIFIED', 3972, 0.00, 0.10, '확정 node 2108; 원천 spot 3972 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N2106', '용마산 북서측 등산로 시작점', 'ENTRANCE', 2106, 'UNVERIFIED', 3960, 0.00, 0.10, '확정 node 2106; 원천 spot 3960 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N2109', '용마산 서측 등산로 시작점 1', 'ENTRANCE', 2109, 'UNVERIFIED', 3941, 0.00, 0.10, '확정 node 2109; 원천 spot 3941 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N2115', '용마산 서측 등산로 시작점 2', 'ENTRANCE', 2115, 'UNVERIFIED', 3950, 0.00, 0.10, '확정 node 2115; 원천 spot 3950 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N2128', '용마산 서측 등산로 시작점 3', 'ENTRANCE', 2128, 'UNVERIFIED', 3955, 0.00, 0.10, '확정 node 2128; 원천 spot 3955 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N2097', '용마산 남서측 등산로 시작점', 'ENTRANCE', 2097, 'UNVERIFIED', 3933, 0.00, 0.10, '확정 node 2097; 원천 spot 3933 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N2092', '용마산 남측 등산로 시작점', 'ENTRANCE', 2092, 'UNVERIFIED', 3928, 0.00, 0.10, '확정 node 2092; 원천 spot 3928 기준 최근접 검증. 비일치 장소는 방면/인근 표기.');

DO $$
DECLARE invalid text;
BEGIN
 IF (SELECT COUNT(*) FROM seed_key_places) <> 14 THEN RAISE EXCEPTION '용마산 Seed는 14개여야 합니다.'; END IF;
 WITH checked AS (
  SELECT s.*,n.mountain_id node_mountain_id,p.mountain_id spot_mountain_id,
   ST_Distance(n.geom,p.geom) actual_distance_m,
   (SELECT x.node_id FROM public.trail_node x WHERE x.mountain_id=11
    ORDER BY ST_Distance(x.geom,p.geom),x.node_id LIMIT 1) nearest_node_id,
   (SELECT COUNT(*) FROM public.trail_edge e WHERE e.mountain_id=11 AND e.pass_yn='Y'
    AND s.node_id IN(e.source_node_id,e.target_node_id)) active_edge_count
  FROM seed_key_places s
  LEFT JOIN public.trail_node n ON n.node_id=s.node_id
  LEFT JOIN public.trail_spot p ON p.spot_id=s.expected_spot_id
 )
 SELECT string_agg(format('%s(node %s, nearest %s, distance %sm)',place_nm,node_id,nearest_node_id,
  round(actual_distance_m::numeric,2)),', ' ORDER BY place_nm) INTO invalid
 FROM checked WHERE node_mountain_id IS DISTINCT FROM 11::bigint OR spot_mountain_id IS DISTINCT FROM 11::bigint
  OR nearest_node_id IS DISTINCT FROM node_id OR abs(actual_distance_m-expected_distance_m)>distance_tolerance_m
  OR active_edge_count=0;
 IF invalid IS NOT NULL THEN RAISE EXCEPTION '용마산 최근접 노드/원천 지점 검증 실패: %',invalid; END IF;
END $$;

CREATE TEMP TABLE seed_components ON COMMIT DROP AS
SELECT component,node FROM pgr_connectedComponents(
 'SELECT edge_id AS id, source_node_id AS source, target_node_id AS target, length_m::float8 AS cost '
 || 'FROM public.trail_edge WHERE mountain_id=11 AND pass_yn=''Y''');

DO $$
DECLARE ref_component bigint; invalid text;
BEGIN
 SELECT component INTO ref_component FROM seed_components WHERE node=2165;
 SELECT string_agg(s.node_id::text,', ' ORDER BY s.node_id) INTO invalid
 FROM seed_key_places s LEFT JOIN seed_components c ON c.node=s.node_id
 WHERE c.component IS DISTINCT FROM ref_component;
 IF ref_component IS NULL OR invalid IS NOT NULL THEN
  RAISE EXCEPTION '용마산 활성 네트워크 연결 실패: 기준 %, 미연결 %',ref_component,invalid;
 END IF;
END $$;

DO $$
DECLARE conflicts text;
BEGIN
 SELECT string_agg(s.place_nm,', ' ORDER BY s.place_nm) INTO conflicts
 FROM seed_key_places s JOIN public.key_place k ON k.mountain_id=11 AND k.place_nm=s.place_nm
 LEFT JOIN public.trail_node n ON n.node_id=s.node_id AND n.place_id=k.place_id
 GROUP BY s.place_nm,s.place_type_cd
 HAVING COUNT(k.place_id)<>1 OR bool_or(n.node_id IS NULL)
  OR bool_or(k.place_type_cd IS DISTINCT FROM s.place_type_cd)
  OR bool_or(k.verify_status_cd IS DISTINCT FROM s.verify_status_cd)
  OR bool_or(k.use_yn IS DISTINCT FROM 'Y');
 IF conflicts IS NOT NULL THEN RAISE EXCEPTION '용마산 기존 이름/노드 충돌: %',conflicts; END IF;
 SELECT string_agg(s.node_id::text,', ' ORDER BY s.node_id) INTO conflicts
 FROM seed_key_places s JOIN public.trail_node n ON n.node_id=s.node_id
 JOIN public.key_place k ON k.place_id=n.place_id
 WHERE k.mountain_id IS DISTINCT FROM 11::bigint OR k.place_nm IS DISTINCT FROM s.place_nm
  OR k.place_type_cd IS DISTINCT FROM s.place_type_cd;
 IF conflicts IS NOT NULL THEN RAISE EXCEPTION '용마산 trail_node.place_id 충돌: %',conflicts; END IF;
END $$;

UPDATE public.key_place k SET
 dataset_id=d.dataset_id,place_type_cd=s.place_type_cd,geom=n.geom
FROM seed_key_places s JOIN public.trail_node n ON n.node_id=s.node_id
CROSS JOIN (SELECT dataset_id FROM public.source_dataset
 WHERE dataset_nm='ORDA 용마산 주요지점' AND data_ver='v1') d
WHERE k.mountain_id=11 AND k.place_nm=s.place_nm;

INSERT INTO public.key_place(mountain_id,dataset_id,place_nm,place_type_cd,geom,verify_status_cd,use_yn)
SELECT 11,d.dataset_id,s.place_nm,s.place_type_cd,n.geom,s.verify_status_cd,'Y'
FROM seed_key_places s JOIN public.trail_node n ON n.node_id=s.node_id
CROSS JOIN (SELECT dataset_id FROM public.source_dataset
 WHERE dataset_nm='ORDA 용마산 주요지점' AND data_ver='v1') d
WHERE NOT EXISTS(SELECT 1 FROM public.key_place k WHERE k.mountain_id=11 AND k.place_nm=s.place_nm);

UPDATE public.trail_node n SET place_id=k.place_id
FROM seed_key_places s JOIN public.key_place k ON k.mountain_id=11 AND k.place_nm=s.place_nm
WHERE n.node_id=s.node_id AND n.mountain_id=11 AND n.place_id IS DISTINCT FROM k.place_id;

UPDATE public.key_place k SET use_yn='N'
WHERE k.mountain_id=11 AND k.use_yn='Y'
 AND k.dataset_id=(SELECT dataset_id FROM public.source_dataset WHERE dataset_nm='ORDA 용마산 주요지점' AND data_ver='v1')
 AND EXISTS(SELECT 1 FROM public.trail_node n WHERE n.place_id=k.place_id AND n.mountain_id=11)
 AND NOT EXISTS(SELECT 1 FROM seed_key_places s JOIN public.trail_node n ON n.node_id=s.node_id WHERE n.place_id=k.place_id);

DO $$
DECLARE selected_count int; active_count int;
BEGIN
 SELECT COUNT(*) INTO selected_count FROM seed_key_places s
 JOIN public.trail_node n ON n.node_id=s.node_id AND n.mountain_id=11
 JOIN public.key_place k ON k.place_id=n.place_id AND k.mountain_id=11 AND k.place_nm=s.place_nm
  AND k.place_type_cd=s.place_type_cd AND k.verify_status_cd=s.verify_status_cd AND k.use_yn='Y'
  AND ST_Distance(k.geom,n.geom)<=0.001;
 SELECT COUNT(*) INTO active_count FROM public.key_place k WHERE k.mountain_id=11 AND k.use_yn='Y'
  AND k.dataset_id=(SELECT dataset_id FROM public.source_dataset WHERE dataset_nm='ORDA 용마산 주요지점' AND data_ver='v1')
  AND k.verify_status_cd<>'REJECTED' AND EXISTS(SELECT 1 FROM public.trail_node n WHERE n.place_id=k.place_id AND n.mountain_id=11);
 IF selected_count<>14 OR active_count<>14 THEN
  RAISE EXCEPTION '용마산 최종 검증 실패: 선택 %, 활성 % (기대 14)',selected_count,active_count;
 END IF;
END $$;
COMMIT;

SELECT n.node_id,k.place_nm,k.place_type_cd,k.verify_status_cd,k.use_yn
FROM public.trail_node n JOIN public.key_place k ON k.place_id=n.place_id
WHERE n.mountain_id=11 AND k.use_yn='Y'
ORDER BY k.place_type_cd,k.place_nm;
