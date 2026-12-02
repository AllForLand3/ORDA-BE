-- 인왕산 key_place Seed: 최종 14개
-- 출발/도착 구분 없이 상호 선택하며, 정확한 장소점이 아니면 방면/인근으로 표시한다.
BEGIN;
SELECT pg_advisory_xact_lock(5179, 9);

DO $$
BEGIN
 IF (SELECT COUNT(*) FROM public.mountain WHERE mountain_id=9 AND mountain_nm='인왕산') <> 1 THEN
  RAISE EXCEPTION '인왕산(mountain_id 9)을 찾을 수 없습니다.';
 END IF;
END $$;

INSERT INTO public.source_dataset
(dataset_nm,origin_cd,data_type_cd,provider_nm,source_url,collect_de,data_ver,dataset_desc)
VALUES ('ORDA 인왕산 주요지점','TEAM','PLACE','ORDA',NULL,CURRENT_DATE,'v1',
'인왕산 최종 주요지점 14개. 확정 노드, 원천 trail_spot 최근접성, 활성 네트워크 연결을 검증.')
ON CONFLICT (dataset_nm,data_ver) DO NOTHING;

DO $$
BEGIN
 IF (SELECT COUNT(*) FROM public.source_dataset WHERE dataset_nm='ORDA 인왕산 주요지점' AND data_ver='v1') <> 1 THEN
  RAISE EXCEPTION '인왕산 source_dataset은 정확히 1개여야 합니다.';
 END IF;
 IF EXISTS (SELECT 1 FROM public.source_dataset WHERE dataset_nm='ORDA 인왕산 주요지점' AND data_ver='v1'
  AND (origin_cd,data_type_cd,provider_nm) IS DISTINCT FROM ('TEAM'::varchar,'PLACE'::varchar,'ORDA'::varchar)) THEN
  RAISE EXCEPTION '인왕산 source_dataset 메타데이터가 충돌합니다.';
 END IF;
END $$;

CREATE TEMP TABLE seed_key_places(
 seed_key varchar(40) PRIMARY KEY, place_nm varchar(120) NOT NULL UNIQUE,
 place_type_cd varchar(20) NOT NULL, node_id bigint NOT NULL UNIQUE,
 verify_status_cd varchar(20) NOT NULL, expected_spot_id bigint NOT NULL UNIQUE,
 expected_distance_m float8 NOT NULL, distance_tolerance_m float8 NOT NULL, note text NOT NULL
) ON COMMIT DROP;

INSERT INTO seed_key_places VALUES
    ('N1861', '윤동주문학관(창의문) 방면', 'ENTRANCE', 1861, 'UNVERIFIED', 3498, 0.00, 0.10, '확정 node 1861; 원천 spot 3498 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1911', '홍지문(홍제역 방면)', 'ENTRANCE', 1911, 'UNVERIFIED', 3451, 0.00, 0.10, '확정 node 1911; 원천 spot 3451 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1875', '인왕산 정상', 'SUMMIT', 1875, 'VERIFIED', 3457, 0.00, 0.05, '확정 node 1875; 원천 spot 3457 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1925', '범바위 인근', 'VIEW', 1925, 'UNVERIFIED', 3455, 0.00, 0.10, '확정 node 1925; 원천 spot 3455 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1910', '홍지문 북측 등산로 시작점', 'ENTRANCE', 1910, 'UNVERIFIED', 3434, 0.00, 0.10, '확정 node 1910; 원천 spot 3434 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1898', '홍제3동 북측 등산로 시작점', 'ENTRANCE', 1898, 'UNVERIFIED', 3427, 0.00, 0.10, '확정 node 1898; 원천 spot 3427 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1897', '홍제3동 쌈지공원 방면', 'ENTRANCE', 1897, 'UNVERIFIED', 3428, 0.00, 0.10, '확정 node 1897; 원천 spot 3428 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1890', '독립문역·홍제동 방면', 'ENTRANCE', 1890, 'UNVERIFIED', 3435, 0.00, 0.10, '확정 node 1890; 원천 spot 3435 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1929', '부암동주민센터 방면', 'ENTRANCE', 1929, 'UNVERIFIED', 3493, 0.00, 0.10, '확정 node 1929; 원천 spot 3493 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1867', '윤웅렬별서 방면', 'ENTRANCE', 1867, 'UNVERIFIED', 3486, 0.00, 0.10, '확정 node 1867; 원천 spot 3486 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1931', '해맞이동산 방면', 'ENTRANCE', 1931, 'UNVERIFIED', 3494, 0.00, 0.10, '확정 node 1931; 원천 spot 3494 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1916', '수성동계곡 방면', 'ENTRANCE', 1916, 'UNVERIFIED', 3483, 0.00, 0.10, '확정 node 1916; 원천 spot 3483 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1927', '사직공원(경복궁역) 방면', 'ENTRANCE', 1927, 'UNVERIFIED', 3482, 0.00, 0.10, '확정 node 1927; 원천 spot 3482 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1924', '기차바위 인근', 'VIEW', 1924, 'UNVERIFIED', 3456, 0.00, 0.10, '확정 node 1924; 원천 spot 3456 기준 최근접 검증. 비일치 장소는 방면/인근 표기.');

DO $$
DECLARE invalid text;
BEGIN
 IF (SELECT COUNT(*) FROM seed_key_places) <> 14 THEN RAISE EXCEPTION '인왕산 Seed는 14개여야 합니다.'; END IF;
 WITH checked AS (
  SELECT s.*,n.mountain_id node_mountain_id,p.mountain_id spot_mountain_id,
   ST_IsEmpty(p.geom) spot_geom_empty,
   ST_Distance(n.geom,p.geom) actual_distance_m,
   (SELECT x.node_id FROM public.trail_node x WHERE x.mountain_id=9
    ORDER BY ST_Distance(x.geom,p.geom),x.node_id LIMIT 1) nearest_node_id,
   (SELECT COUNT(*) FROM public.trail_edge e WHERE e.mountain_id=9 AND e.pass_yn='Y'
    AND s.node_id IN(e.source_node_id,e.target_node_id)) active_edge_count
  FROM seed_key_places s
  LEFT JOIN public.trail_node n ON n.node_id=s.node_id
  LEFT JOIN public.trail_spot p ON p.spot_id=s.expected_spot_id
 )
 SELECT string_agg(format('%s(node %s, nearest %s, distance %sm)',place_nm,node_id,nearest_node_id,
  round(actual_distance_m::numeric,2)),', ' ORDER BY place_nm) INTO invalid
 FROM checked WHERE node_mountain_id IS DISTINCT FROM 9::bigint OR spot_mountain_id IS DISTINCT FROM 9::bigint
  OR spot_geom_empty IS DISTINCT FROM false
  OR nearest_node_id IS DISTINCT FROM node_id OR abs(actual_distance_m-expected_distance_m)>distance_tolerance_m
  OR active_edge_count=0;
 IF invalid IS NOT NULL THEN RAISE EXCEPTION '인왕산 최근접 노드/원천 지점 검증 실패: %',invalid; END IF;
END $$;

CREATE TEMP TABLE seed_components ON COMMIT DROP AS
SELECT component,node FROM pgr_connectedComponents(
 'SELECT edge_id AS id, source_node_id AS source, target_node_id AS target, length_m::float8 AS cost '
 || 'FROM public.trail_edge WHERE mountain_id=9 AND pass_yn=''Y''');

DO $$
DECLARE ref_component bigint; invalid text;
BEGIN
 SELECT component INTO ref_component FROM seed_components WHERE node=1875;
 SELECT string_agg(s.node_id::text,', ' ORDER BY s.node_id) INTO invalid
 FROM seed_key_places s LEFT JOIN seed_components c ON c.node=s.node_id
 WHERE c.component IS DISTINCT FROM ref_component;
 IF ref_component IS NULL OR invalid IS NOT NULL THEN
  RAISE EXCEPTION '인왕산 활성 네트워크 연결 실패: 기준 %, 미연결 %',ref_component,invalid;
 END IF;
END $$;

DO $$
DECLARE conflicts text;
BEGIN
 SELECT string_agg(s.place_nm,', ' ORDER BY s.place_nm) INTO conflicts
 FROM seed_key_places s JOIN public.key_place k ON k.mountain_id=9 AND k.place_nm=s.place_nm
 LEFT JOIN public.trail_node n ON n.node_id=s.node_id AND n.place_id=k.place_id
 GROUP BY s.place_nm,s.place_type_cd
 HAVING COUNT(k.place_id)<>1 OR bool_or(n.node_id IS NULL)
  OR bool_or(k.place_type_cd IS DISTINCT FROM s.place_type_cd)
  OR bool_or(k.verify_status_cd IS DISTINCT FROM s.verify_status_cd)
  OR bool_or(k.use_yn IS DISTINCT FROM 'Y');
 IF conflicts IS NOT NULL THEN RAISE EXCEPTION '인왕산 기존 이름/노드 충돌: %',conflicts; END IF;
 SELECT string_agg(s.node_id::text,', ' ORDER BY s.node_id) INTO conflicts
 FROM seed_key_places s JOIN public.trail_node n ON n.node_id=s.node_id
 JOIN public.key_place k ON k.place_id=n.place_id
 WHERE k.mountain_id IS DISTINCT FROM 9::bigint OR k.place_nm IS DISTINCT FROM s.place_nm
  OR k.place_type_cd IS DISTINCT FROM s.place_type_cd;
 IF conflicts IS NOT NULL THEN RAISE EXCEPTION '인왕산 trail_node.place_id 충돌: %',conflicts; END IF;
END $$;

UPDATE public.key_place k SET
 dataset_id=d.dataset_id,place_type_cd=s.place_type_cd,geom=n.geom
FROM seed_key_places s JOIN public.trail_node n ON n.node_id=s.node_id
CROSS JOIN (SELECT dataset_id FROM public.source_dataset
 WHERE dataset_nm='ORDA 인왕산 주요지점' AND data_ver='v1') d
WHERE k.mountain_id=9 AND k.place_nm=s.place_nm;

INSERT INTO public.key_place(mountain_id,dataset_id,place_nm,place_type_cd,geom,verify_status_cd,use_yn)
SELECT 9,d.dataset_id,s.place_nm,s.place_type_cd,n.geom,s.verify_status_cd,'Y'
FROM seed_key_places s JOIN public.trail_node n ON n.node_id=s.node_id
CROSS JOIN (SELECT dataset_id FROM public.source_dataset
 WHERE dataset_nm='ORDA 인왕산 주요지점' AND data_ver='v1') d
WHERE NOT EXISTS(SELECT 1 FROM public.key_place k WHERE k.mountain_id=9 AND k.place_nm=s.place_nm);

UPDATE public.trail_node n SET place_id=k.place_id
FROM seed_key_places s JOIN public.key_place k ON k.mountain_id=9 AND k.place_nm=s.place_nm
WHERE n.node_id=s.node_id AND n.mountain_id=9 AND n.place_id IS DISTINCT FROM k.place_id;

UPDATE public.key_place k SET use_yn='N'
WHERE k.mountain_id=9 AND k.use_yn='Y'
 AND k.dataset_id=(SELECT dataset_id FROM public.source_dataset WHERE dataset_nm='ORDA 인왕산 주요지점' AND data_ver='v1')
 AND EXISTS(SELECT 1 FROM public.trail_node n WHERE n.place_id=k.place_id AND n.mountain_id=9)
 AND NOT EXISTS(SELECT 1 FROM seed_key_places s JOIN public.trail_node n ON n.node_id=s.node_id WHERE n.place_id=k.place_id);

DO $$
DECLARE selected_count int; active_count int;
BEGIN
 SELECT COUNT(*) INTO selected_count FROM seed_key_places s
 JOIN public.trail_node n ON n.node_id=s.node_id AND n.mountain_id=9
 JOIN public.key_place k ON k.place_id=n.place_id AND k.mountain_id=9 AND k.place_nm=s.place_nm
  AND k.place_type_cd=s.place_type_cd AND k.verify_status_cd=s.verify_status_cd AND k.use_yn='Y'
  AND ST_Distance(k.geom,n.geom)<=0.001;
 SELECT COUNT(*) INTO active_count FROM public.key_place k WHERE k.mountain_id=9 AND k.use_yn='Y'
  AND k.dataset_id=(SELECT dataset_id FROM public.source_dataset WHERE dataset_nm='ORDA 인왕산 주요지점' AND data_ver='v1')
  AND k.verify_status_cd<>'REJECTED' AND EXISTS(SELECT 1 FROM public.trail_node n WHERE n.place_id=k.place_id AND n.mountain_id=9);
 IF selected_count<>14 OR active_count<>14 THEN
  RAISE EXCEPTION '인왕산 최종 검증 실패: 선택 %, 활성 % (기대 14)',selected_count,active_count;
 END IF;
END $$;
COMMIT;

SELECT n.node_id,k.place_nm,k.place_type_cd,k.verify_status_cd,k.use_yn
FROM public.trail_node n JOIN public.key_place k ON k.place_id=n.place_id
WHERE n.mountain_id=9 AND k.use_yn='Y'
ORDER BY k.place_type_cd,k.place_nm;
