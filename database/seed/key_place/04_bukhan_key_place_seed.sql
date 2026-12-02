-- 북한산 key_place Seed: 최종 22개
-- 출발/도착 구분 없이 상호 선택하며, 정확한 장소점이 아니면 방면/인근으로 표시한다.
BEGIN;
SELECT pg_advisory_xact_lock(5179, 5);

DO $$
BEGIN
 IF (SELECT COUNT(*) FROM public.mountain WHERE mountain_id=5 AND mountain_nm='북한산') <> 1 THEN
  RAISE EXCEPTION '북한산(mountain_id 5)을 찾을 수 없습니다.';
 END IF;
END $$;

INSERT INTO public.source_dataset
(dataset_nm,origin_cd,data_type_cd,provider_nm,source_url,collect_de,data_ver,dataset_desc)
VALUES ('ORDA 북한산 주요지점','TEAM','PLACE','ORDA',NULL,CURRENT_DATE,'v1',
'북한산 최종 주요지점 22개. 확정 노드, 원천 trail_spot 최근접성, 활성 네트워크 연결을 검증.')
ON CONFLICT (dataset_nm,data_ver) DO NOTHING;

DO $$
BEGIN
 IF (SELECT COUNT(*) FROM public.source_dataset WHERE dataset_nm='ORDA 북한산 주요지점' AND data_ver='v1') <> 1 THEN
  RAISE EXCEPTION '북한산 source_dataset은 정확히 1개여야 합니다.';
 END IF;
 IF EXISTS (SELECT 1 FROM public.source_dataset WHERE dataset_nm='ORDA 북한산 주요지점' AND data_ver='v1'
  AND (origin_cd,data_type_cd,provider_nm) IS DISTINCT FROM ('TEAM'::varchar,'PLACE'::varchar,'ORDA'::varchar)) THEN
  RAISE EXCEPTION '북한산 source_dataset 메타데이터가 충돌합니다.';
 END IF;
END $$;

CREATE TEMP TABLE seed_key_places(
 seed_key varchar(40) PRIMARY KEY, place_nm varchar(120) NOT NULL UNIQUE,
 place_type_cd varchar(20) NOT NULL, node_id bigint NOT NULL UNIQUE,
 verify_status_cd varchar(20) NOT NULL, expected_spot_id bigint NOT NULL UNIQUE,
 expected_distance_m float8 NOT NULL, distance_tolerance_m float8 NOT NULL, note text NOT NULL
) ON COMMIT DROP;

INSERT INTO seed_key_places VALUES
    ('N1096', '백운대탐방지원센터 방면', 'ENTRANCE', 1096, 'UNVERIFIED', 1676, 0.00, 0.10, '확정 node 1096; 원천 spot 1676 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1148', '북한산성탐방지원센터 방면', 'ENTRANCE', 1148, 'UNVERIFIED', 1534, 0.00, 0.10, '확정 node 1148; 원천 spot 1534 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1029', '구기탐방지원센터 방면', 'ENTRANCE', 1029, 'UNVERIFIED', 1562, 0.00, 0.10, '확정 node 1029; 원천 spot 1562 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1018', '비봉탐방지원센터 방면', 'ENTRANCE', 1018, 'UNVERIFIED', 1536, 0.00, 0.10, '확정 node 1018; 원천 spot 1536 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1124', '불광공원지킴터 방면', 'ENTRANCE', 1124, 'UNVERIFIED', 1507, 0.00, 0.10, '확정 node 1124; 원천 spot 1507 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1047', '정릉탐방지원센터 방면', 'ENTRANCE', 1047, 'UNVERIFIED', 1696, 0.00, 0.10, '확정 node 1047; 원천 spot 1696 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1190', '백운대 인근', 'SUMMIT', 1190, 'UNVERIFIED', 1632, 0.00, 0.10, '확정 node 1190; 원천 spot 1632 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1184', '원효봉 인근', 'SUMMIT', 1184, 'UNVERIFIED', 1584, 0.00, 0.10, '확정 node 1184; 원천 spot 1584 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1145', '의상봉·의상능선 인근', 'SUMMIT', 1145, 'UNVERIFIED', 1573, 0.00, 0.10, '확정 node 1145; 원천 spot 1573 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1157', '문수봉 인근', 'SUMMIT', 1157, 'UNVERIFIED', 1606, 0.00, 0.10, '확정 node 1157; 원천 spot 1606 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1033', '비봉 인근', 'SUMMIT', 1033, 'UNVERIFIED', 1551, 0.00, 0.10, '확정 node 1033; 원천 spot 1551 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1038', '사모바위 인근', 'VIEW', 1038, 'UNVERIFIED', 1567, 0.00, 0.10, '확정 node 1038; 원천 spot 1567 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1121', '족두리봉 인근', 'SUMMIT', 1121, 'UNVERIFIED', 1514, 0.00, 0.10, '확정 node 1121; 원천 spot 1514 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1043', '대남문 인근', 'ETC', 1043, 'UNVERIFIED', 1612, 0.00, 0.10, '확정 node 1043; 원천 spot 1612 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1062', '보국문 인근', 'ETC', 1062, 'UNVERIFIED', 1651, 0.00, 0.10, '확정 node 1062; 원천 spot 1651 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1240', '북한산 북측 등산로 시작점', 'ENTRANCE', 1240, 'UNVERIFIED', 1587, 0.00, 0.10, '확정 node 1240; 원천 spot 1587 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1237', '북한산 북서측 등산로 시작점', 'ENTRANCE', 1237, 'UNVERIFIED', 1566, 0.00, 0.10, '확정 node 1237; 원천 spot 1566 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1141', '북한산 서측 등산로 시작점', 'ENTRANCE', 1141, 'UNVERIFIED', 1512, 0.00, 0.10, '확정 node 1141; 원천 spot 1512 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1110', '북한산 북동측 등산로 시작점 1', 'ENTRANCE', 1110, 'UNVERIFIED', 1724, 0.00, 0.10, '확정 node 1110; 원천 spot 1724 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1093', '북한산 북동측 등산로 시작점 2', 'ENTRANCE', 1093, 'UNVERIFIED', 1723, 0.00, 0.10, '확정 node 1093; 원천 spot 1723 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1078', '북한산 동측 등산로 시작점', 'ENTRANCE', 1078, 'UNVERIFIED', 1713, 0.00, 0.10, '확정 node 1078; 원천 spot 1713 기준 최근접 검증. 비일치 장소는 방면/인근 표기.'),
    ('N1048', '북한산 남동측 등산로 시작점', 'ENTRANCE', 1048, 'UNVERIFIED', 1700, 0.00, 0.10, '확정 node 1048; 원천 spot 1700 기준 최근접 검증. 비일치 장소는 방면/인근 표기.');

DO $$
DECLARE invalid text;
BEGIN
 IF (SELECT COUNT(*) FROM seed_key_places) <> 22 THEN RAISE EXCEPTION '북한산 Seed는 22개여야 합니다.'; END IF;
 WITH checked AS (
  SELECT s.*,n.mountain_id node_mountain_id,p.mountain_id spot_mountain_id,
   ST_Distance(n.geom,p.geom) actual_distance_m,
   (SELECT x.node_id FROM public.trail_node x WHERE x.mountain_id=5
    ORDER BY ST_Distance(x.geom,p.geom),x.node_id LIMIT 1) nearest_node_id,
   (SELECT COUNT(*) FROM public.trail_edge e WHERE e.mountain_id=5 AND e.pass_yn='Y'
    AND s.node_id IN(e.source_node_id,e.target_node_id)) active_edge_count
  FROM seed_key_places s
  LEFT JOIN public.trail_node n ON n.node_id=s.node_id
  LEFT JOIN public.trail_spot p ON p.spot_id=s.expected_spot_id
 )
 SELECT string_agg(format('%s(node %s, nearest %s, distance %sm)',place_nm,node_id,nearest_node_id,
  round(actual_distance_m::numeric,2)),', ' ORDER BY place_nm) INTO invalid
 FROM checked WHERE node_mountain_id IS DISTINCT FROM 5::bigint OR spot_mountain_id IS DISTINCT FROM 5::bigint
  OR nearest_node_id IS DISTINCT FROM node_id OR abs(actual_distance_m-expected_distance_m)>distance_tolerance_m
  OR active_edge_count=0;
 IF invalid IS NOT NULL THEN RAISE EXCEPTION '북한산 최근접 노드/원천 지점 검증 실패: %',invalid; END IF;
END $$;

CREATE TEMP TABLE seed_components ON COMMIT DROP AS
SELECT component,node FROM pgr_connectedComponents(
 'SELECT edge_id AS id, source_node_id AS source, target_node_id AS target, length_m::float8 AS cost '
 || 'FROM public.trail_edge WHERE mountain_id=5 AND pass_yn=''Y''');

DO $$
DECLARE ref_component bigint; invalid text;
BEGIN
 SELECT component INTO ref_component FROM seed_components WHERE node=1190;
 SELECT string_agg(s.node_id::text,', ' ORDER BY s.node_id) INTO invalid
 FROM seed_key_places s LEFT JOIN seed_components c ON c.node=s.node_id
 WHERE c.component IS DISTINCT FROM ref_component;
 IF ref_component IS NULL OR invalid IS NOT NULL THEN
  RAISE EXCEPTION '북한산 활성 네트워크 연결 실패: 기준 %, 미연결 %',ref_component,invalid;
 END IF;
END $$;

DO $$
DECLARE conflicts text;
BEGIN
 SELECT string_agg(s.place_nm,', ' ORDER BY s.place_nm) INTO conflicts
 FROM seed_key_places s JOIN public.key_place k ON k.mountain_id=5 AND k.place_nm=s.place_nm
 LEFT JOIN public.trail_node n ON n.node_id=s.node_id AND n.place_id=k.place_id
 GROUP BY s.place_nm,s.place_type_cd
 HAVING COUNT(k.place_id)<>1 OR bool_or(n.node_id IS NULL)
  OR bool_or(k.place_type_cd IS DISTINCT FROM s.place_type_cd)
  OR bool_or(k.verify_status_cd IS DISTINCT FROM s.verify_status_cd)
  OR bool_or(k.use_yn IS DISTINCT FROM 'Y');
 IF conflicts IS NOT NULL THEN RAISE EXCEPTION '북한산 기존 이름/노드 충돌: %',conflicts; END IF;
 SELECT string_agg(s.node_id::text,', ' ORDER BY s.node_id) INTO conflicts
 FROM seed_key_places s JOIN public.trail_node n ON n.node_id=s.node_id
 JOIN public.key_place k ON k.place_id=n.place_id
 WHERE k.mountain_id IS DISTINCT FROM 5::bigint OR k.place_nm IS DISTINCT FROM s.place_nm
  OR k.place_type_cd IS DISTINCT FROM s.place_type_cd;
 IF conflicts IS NOT NULL THEN RAISE EXCEPTION '북한산 trail_node.place_id 충돌: %',conflicts; END IF;
END $$;

UPDATE public.key_place k SET
 dataset_id=d.dataset_id,place_type_cd=s.place_type_cd,geom=n.geom
FROM seed_key_places s JOIN public.trail_node n ON n.node_id=s.node_id
CROSS JOIN (SELECT dataset_id FROM public.source_dataset
 WHERE dataset_nm='ORDA 북한산 주요지점' AND data_ver='v1') d
WHERE k.mountain_id=5 AND k.place_nm=s.place_nm;

INSERT INTO public.key_place(mountain_id,dataset_id,place_nm,place_type_cd,geom,verify_status_cd,use_yn)
SELECT 5,d.dataset_id,s.place_nm,s.place_type_cd,n.geom,s.verify_status_cd,'Y'
FROM seed_key_places s JOIN public.trail_node n ON n.node_id=s.node_id
CROSS JOIN (SELECT dataset_id FROM public.source_dataset
 WHERE dataset_nm='ORDA 북한산 주요지점' AND data_ver='v1') d
WHERE NOT EXISTS(SELECT 1 FROM public.key_place k WHERE k.mountain_id=5 AND k.place_nm=s.place_nm);

UPDATE public.trail_node n SET place_id=k.place_id
FROM seed_key_places s JOIN public.key_place k ON k.mountain_id=5 AND k.place_nm=s.place_nm
WHERE n.node_id=s.node_id AND n.mountain_id=5 AND n.place_id IS DISTINCT FROM k.place_id;

UPDATE public.key_place k SET use_yn='N'
WHERE k.mountain_id=5 AND k.use_yn='Y'
 AND k.dataset_id=(SELECT dataset_id FROM public.source_dataset WHERE dataset_nm='ORDA 북한산 주요지점' AND data_ver='v1')
 AND EXISTS(SELECT 1 FROM public.trail_node n WHERE n.place_id=k.place_id AND n.mountain_id=5)
 AND NOT EXISTS(SELECT 1 FROM seed_key_places s JOIN public.trail_node n ON n.node_id=s.node_id WHERE n.place_id=k.place_id);

DO $$
DECLARE selected_count int; active_count int;
BEGIN
 SELECT COUNT(*) INTO selected_count FROM seed_key_places s
 JOIN public.trail_node n ON n.node_id=s.node_id AND n.mountain_id=5
 JOIN public.key_place k ON k.place_id=n.place_id AND k.mountain_id=5 AND k.place_nm=s.place_nm
  AND k.place_type_cd=s.place_type_cd AND k.verify_status_cd=s.verify_status_cd AND k.use_yn='Y'
  AND ST_Distance(k.geom,n.geom)<=0.001;
 SELECT COUNT(*) INTO active_count FROM public.key_place k WHERE k.mountain_id=5 AND k.use_yn='Y'
  AND k.dataset_id=(SELECT dataset_id FROM public.source_dataset WHERE dataset_nm='ORDA 북한산 주요지점' AND data_ver='v1')
  AND k.verify_status_cd<>'REJECTED' AND EXISTS(SELECT 1 FROM public.trail_node n WHERE n.place_id=k.place_id AND n.mountain_id=5);
 IF selected_count<>22 OR active_count<>22 THEN
  RAISE EXCEPTION '북한산 최종 검증 실패: 선택 %, 활성 % (기대 22)',selected_count,active_count;
 END IF;
END $$;
COMMIT;

SELECT n.node_id,k.place_nm,k.place_type_cd,k.verify_status_cd,k.use_yn
FROM public.trail_node n JOIN public.key_place k ON k.place_id=n.place_id
WHERE n.mountain_id=5 AND k.use_yn='Y'
ORDER BY k.place_type_cd,k.place_nm;
