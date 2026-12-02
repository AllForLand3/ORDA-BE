-- 청계산 key_place Seed: 최종 15개
-- 출발/도착 구분 없이 상호 선택하며, 정확한 장소점이 아니면 방면/인근으로 표시한다.
BEGIN;
SELECT pg_advisory_xact_lock(5179, 7);

DO $$
BEGIN
 IF (SELECT COUNT(*) FROM public.mountain WHERE mountain_id=7 AND mountain_nm='청계산') <> 1 THEN
  RAISE EXCEPTION '청계산(mountain_id 7)을 찾을 수 없습니다.';
 END IF;
END $$;

INSERT INTO public.source_dataset
(dataset_nm,origin_cd,data_type_cd,provider_nm,source_url,collect_de,data_ver,dataset_desc)
VALUES ('ORDA 청계산 주요지점','TEAM','PLACE','ORDA',NULL,CURRENT_DATE,'v1',
'청계산 최종 주요지점 15개. 확정 노드, 원천 trail_spot 최근접성, 활성 네트워크 연결을 검증.')
ON CONFLICT (dataset_nm,data_ver) DO NOTHING;

DO $$
BEGIN
 IF (SELECT COUNT(*) FROM public.source_dataset WHERE dataset_nm='ORDA 청계산 주요지점' AND data_ver='v1') <> 1 THEN
  RAISE EXCEPTION '청계산 source_dataset은 정확히 1개여야 합니다.';
 END IF;
 IF EXISTS (SELECT 1 FROM public.source_dataset WHERE dataset_nm='ORDA 청계산 주요지점' AND data_ver='v1'
  AND (origin_cd,data_type_cd,provider_nm) IS DISTINCT FROM ('TEAM'::varchar,'PLACE'::varchar,'ORDA'::varchar)) THEN
  RAISE EXCEPTION '청계산 source_dataset 메타데이터가 충돌합니다.';
 END IF;
END $$;

CREATE TEMP TABLE seed_key_places(
 seed_key varchar(40) PRIMARY KEY, place_nm varchar(120) NOT NULL UNIQUE,
 place_type_cd varchar(20) NOT NULL, node_id bigint NOT NULL UNIQUE,
 verify_status_cd varchar(20) NOT NULL, expected_spot_id bigint NOT NULL UNIQUE,
 expected_distance_m float8 NOT NULL, distance_tolerance_m float8 NOT NULL, note text NOT NULL
) ON COMMIT DROP;

INSERT INTO seed_key_places VALUES
    ('N1580', '청계사 입구 방면', 'ENTRANCE', 1580, 'UNVERIFIED', 3132, 0.00, 0.10, '확정 node 1580; 원천 spot 3132 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1615', '서울대공원 방면', 'ENTRANCE', 1615, 'UNVERIFIED', 3095, 0.00, 0.10, '확정 node 1615; 원천 spot 3095 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1539', '청계산 매봉', 'SUMMIT', 1539, 'VERIFIED', 3148, 0.00, 0.05, '확정 node 1539; 원천 spot 3148 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1542', '석기봉 인근', 'SUMMIT', 1542, 'UNVERIFIED', 2917, 2.71, 0.25, '확정 node 1542; 원천 spot 2917 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1551', '이수봉 인근', 'SUMMIT', 1551, 'UNVERIFIED', 2997, 12.40, 0.25, '확정 node 1551; 원천 spot 2997 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1531', '국사봉 인근', 'SUMMIT', 1531, 'UNVERIFIED', 3027, 14.30, 0.25, '확정 node 1531; 원천 spot 3027 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1559', '혈읍재 인근', 'ETC', 1559, 'UNVERIFIED', 3144, 0.00, 0.10, '확정 node 1559; 원천 spot 3144 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1585', '과천 매봉 인근', 'SUMMIT', 1585, 'UNVERIFIED', 3114, 0.00, 0.10, '확정 node 1585; 원천 spot 3114 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1566', '청계산 북측 등산로 시작점', 'ENTRANCE', 1566, 'UNVERIFIED', 3143, 0.00, 0.10, '확정 node 1566; 원천 spot 3143 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1604', '과천 북측 등산로 시작점', 'ENTRANCE', 1604, 'UNVERIFIED', 3121, 0.00, 0.10, '확정 node 1604; 원천 spot 3121 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1603', '과천 북서측 등산로 시작점', 'ENTRANCE', 1603, 'UNVERIFIED', 3119, 0.00, 0.10, '확정 node 1603; 원천 spot 3119 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1601', '서울대공원 배드민턴장 방면', 'ENTRANCE', 1601, 'UNVERIFIED', 3105, 0.00, 0.10, '확정 node 1601; 원천 spot 3105 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1548', '청계산 동북측 등산로 시작점', 'ENTRANCE', 1548, 'UNVERIFIED', 3175, 0.00, 0.10, '확정 node 1548; 원천 spot 3175 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1544', '청계산 동측 등산로 시작점', 'ENTRANCE', 1544, 'UNVERIFIED', 3171, 0.00, 0.10, '확정 node 1544; 원천 spot 3171 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1575', '청계산 남측 등산로 시작점', 'ENTRANCE', 1575, 'UNVERIFIED', 3142, 0.00, 0.10, '확정 node 1575; 원천 spot 3142 기준 최근접 검증. 비일치 장소는 방면/인근 표기.');

DO $$
DECLARE invalid text;
BEGIN
 IF (SELECT COUNT(*) FROM seed_key_places) <> 15 THEN RAISE EXCEPTION '청계산 Seed는 15개여야 합니다.'; END IF;
 WITH checked AS (
  SELECT s.*,n.mountain_id node_mountain_id,p.mountain_id spot_mountain_id,
   ST_Distance(n.geom,p.geom) actual_distance_m,
   (SELECT x.node_id FROM public.trail_node x WHERE x.mountain_id=7
    ORDER BY ST_Distance(x.geom,p.geom),x.node_id LIMIT 1) nearest_node_id,
   (SELECT COUNT(*) FROM public.trail_edge e WHERE e.mountain_id=7 AND e.pass_yn='Y'
    AND s.node_id IN(e.source_node_id,e.target_node_id)) active_edge_count
  FROM seed_key_places s
  LEFT JOIN public.trail_node n ON n.node_id=s.node_id
  LEFT JOIN public.trail_spot p ON p.spot_id=s.expected_spot_id
 )
 SELECT string_agg(format('%s(node %s, nearest %s, distance %sm)',place_nm,node_id,nearest_node_id,
  round(actual_distance_m::numeric,2)),', ' ORDER BY place_nm) INTO invalid
 FROM checked WHERE node_mountain_id IS DISTINCT FROM 7::bigint OR spot_mountain_id IS DISTINCT FROM 7::bigint
  OR nearest_node_id IS DISTINCT FROM node_id OR abs(actual_distance_m-expected_distance_m)>distance_tolerance_m
  OR active_edge_count=0;
 IF invalid IS NOT NULL THEN RAISE EXCEPTION '청계산 최근접 노드/원천 지점 검증 실패: %',invalid; END IF;
END $$;

CREATE TEMP TABLE seed_components ON COMMIT DROP AS
SELECT component,node FROM pgr_connectedComponents(
 'SELECT edge_id AS id, source_node_id AS source, target_node_id AS target, length_m::float8 AS cost '
 || 'FROM public.trail_edge WHERE mountain_id=7 AND pass_yn=''Y''');

DO $$
DECLARE ref_component bigint; invalid text;
BEGIN
 SELECT component INTO ref_component FROM seed_components WHERE node=1531;
 SELECT string_agg(s.node_id::text,', ' ORDER BY s.node_id) INTO invalid
 FROM seed_key_places s LEFT JOIN seed_components c ON c.node=s.node_id
 WHERE c.component IS DISTINCT FROM ref_component;
 IF ref_component IS NULL OR invalid IS NOT NULL THEN
  RAISE EXCEPTION '청계산 활성 네트워크 연결 실패: 기준 %, 미연결 %',ref_component,invalid;
 END IF;
END $$;

DO $$
DECLARE conflicts text;
BEGIN
 SELECT string_agg(s.place_nm,', ' ORDER BY s.place_nm) INTO conflicts
 FROM seed_key_places s JOIN public.key_place k ON k.mountain_id=7 AND k.place_nm=s.place_nm
 LEFT JOIN public.trail_node n ON n.node_id=s.node_id AND n.place_id=k.place_id
 GROUP BY s.place_nm,s.place_type_cd
 HAVING COUNT(k.place_id)<>1 OR bool_or(n.node_id IS NULL)
  OR bool_or(k.place_type_cd IS DISTINCT FROM s.place_type_cd)
  OR bool_or(k.verify_status_cd IS DISTINCT FROM s.verify_status_cd)
  OR bool_or(k.use_yn IS DISTINCT FROM 'Y');
 IF conflicts IS NOT NULL THEN RAISE EXCEPTION '청계산 기존 이름/노드 충돌: %',conflicts; END IF;
 SELECT string_agg(s.node_id::text,', ' ORDER BY s.node_id) INTO conflicts
 FROM seed_key_places s JOIN public.trail_node n ON n.node_id=s.node_id
 JOIN public.key_place k ON k.place_id=n.place_id
 WHERE k.mountain_id IS DISTINCT FROM 7::bigint OR k.place_nm IS DISTINCT FROM s.place_nm
  OR k.place_type_cd IS DISTINCT FROM s.place_type_cd;
 IF conflicts IS NOT NULL THEN RAISE EXCEPTION '청계산 trail_node.place_id 충돌: %',conflicts; END IF;
END $$;

UPDATE public.key_place k SET
 dataset_id=d.dataset_id,place_type_cd=s.place_type_cd,geom=n.geom
FROM seed_key_places s JOIN public.trail_node n ON n.node_id=s.node_id
CROSS JOIN (SELECT dataset_id FROM public.source_dataset
 WHERE dataset_nm='ORDA 청계산 주요지점' AND data_ver='v1') d
WHERE k.mountain_id=7 AND k.place_nm=s.place_nm;

INSERT INTO public.key_place(mountain_id,dataset_id,place_nm,place_type_cd,geom,verify_status_cd,use_yn)
SELECT 7,d.dataset_id,s.place_nm,s.place_type_cd,n.geom,s.verify_status_cd,'Y'
FROM seed_key_places s JOIN public.trail_node n ON n.node_id=s.node_id
CROSS JOIN (SELECT dataset_id FROM public.source_dataset
 WHERE dataset_nm='ORDA 청계산 주요지점' AND data_ver='v1') d
WHERE NOT EXISTS(SELECT 1 FROM public.key_place k WHERE k.mountain_id=7 AND k.place_nm=s.place_nm);

UPDATE public.trail_node n SET place_id=k.place_id
FROM seed_key_places s JOIN public.key_place k ON k.mountain_id=7 AND k.place_nm=s.place_nm
WHERE n.node_id=s.node_id AND n.mountain_id=7 AND n.place_id IS DISTINCT FROM k.place_id;

UPDATE public.key_place k SET use_yn='N'
WHERE k.mountain_id=7 AND k.use_yn='Y'
 AND k.dataset_id=(SELECT dataset_id FROM public.source_dataset WHERE dataset_nm='ORDA 청계산 주요지점' AND data_ver='v1')
 AND EXISTS(SELECT 1 FROM public.trail_node n WHERE n.place_id=k.place_id AND n.mountain_id=7)
 AND NOT EXISTS(SELECT 1 FROM seed_key_places s JOIN public.trail_node n ON n.node_id=s.node_id WHERE n.place_id=k.place_id);

DO $$
DECLARE selected_count int; active_count int;
BEGIN
 SELECT COUNT(*) INTO selected_count FROM seed_key_places s
 JOIN public.trail_node n ON n.node_id=s.node_id AND n.mountain_id=7
 JOIN public.key_place k ON k.place_id=n.place_id AND k.mountain_id=7 AND k.place_nm=s.place_nm
  AND k.place_type_cd=s.place_type_cd AND k.verify_status_cd=s.verify_status_cd AND k.use_yn='Y'
  AND ST_Distance(k.geom,n.geom)<=0.001;
 SELECT COUNT(*) INTO active_count FROM public.key_place k WHERE k.mountain_id=7 AND k.use_yn='Y'
  AND k.dataset_id=(SELECT dataset_id FROM public.source_dataset WHERE dataset_nm='ORDA 청계산 주요지점' AND data_ver='v1')
  AND k.verify_status_cd<>'REJECTED' AND EXISTS(SELECT 1 FROM public.trail_node n WHERE n.place_id=k.place_id AND n.mountain_id=7);
 IF selected_count<>15 OR active_count<>15 THEN
  RAISE EXCEPTION '청계산 최종 검증 실패: 선택 %, 활성 % (기대 15)',selected_count,active_count;
 END IF;
END $$;
COMMIT;

SELECT n.node_id,k.place_nm,k.place_type_cd,k.verify_status_cd,k.use_yn
FROM public.trail_node n JOIN public.key_place k ON k.place_id=n.place_id
WHERE n.mountain_id=7 AND k.use_yn='Y'
ORDER BY k.place_type_cd,k.place_nm;
