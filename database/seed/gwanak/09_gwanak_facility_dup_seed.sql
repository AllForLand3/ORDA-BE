-- 관악산 주변 편의시설 중복 지정
--
-- 07 시드는 검수 전이라 dup_of_facility_id 를 비워 두었다. 이 파일은 검수로 확인한 중복만 지정한다.
-- 조회 API 는 dup_of_facility_id 가 있는 시설을 제외하므로 대표 시설 1건만 노출된다.
--
-- 확인 방법 (2026-12-07):
--   * 같은 유형 시설 중 30m 이내 쌍과, 같은 지번에 제공기관이 다른 주차장을 조회했다.
--   * 출처가 다른 데이터셋 사이(서울 화장실·경기 화장실·주차장)의 30m 이내 쌍은 없었다.
--
-- 중복으로 지정한 시설:
--   * 삼성 공영주차장 (서울특별시 금천구 시흥동 171-1, 주차구획 51면)
--     전국주차장정보표준데이터에 금천구시설관리공단(B551898)과 금천구(3170000)가 각각 제출했다.
--     지번·도로명주소·주차구획수·월정기권요금·부제가 같아 같은 주차장으로 본다.
--     데이터기준일자가 더 최신(2026-07-02)인 B551898:117-2-000011 을 대표로 둔다.
--
-- 중복으로 지정하지 않은 시설:
--   * 같은 좌표에 이름이 다른 시설(사당역·과천시청·별양동 노상주차장 등)은 서로 다른 실제 시설이다.
--     원천 좌표가 건물·주소 단위라 겹친 것이므로 위치 보정 대상이며 중복이 아니다.
--   * 같은 역 화장실 여러 행(사당역 등)은 연번이 다르고 일부는 설비 구성이 달라, 역 안의 서로 다른 화장실로 본다.
--   * 부림동 공영노외주차장 2건은 지번·주차구획수·관리번호가 달라 별개 주차장이다.
--
-- facility_id 는 DB마다 다를 수 있으므로 (dataset_nm, src_fac_id) 로 찾는다.
-- 다시 실행해도 결과가 같다.

BEGIN;

DO $$
DECLARE
    representative_count bigint;
    duplicate_count bigint;
BEGIN
    SELECT COUNT(*)
    INTO representative_count
    FROM public.facility AS f
    JOIN public.source_dataset AS d ON d.dataset_id = f.dataset_id
    JOIN public.mountain AS m ON m.mountain_id = f.mountain_id
    WHERE m.mountain_nm = '관악산'
      AND m.use_yn = 'Y'
      AND d.dataset_nm = 'molit:parking:15012896'
      AND f.src_fac_id = 'B551898:117-2-000011'
      AND f.fac_type_cd = 'PARKING'
      AND f.dup_of_facility_id IS NULL
      -- 대표가 검수 제외(REJECTED)이면 조회에서 두 시설이 모두 빠지므로 지정하지 않는다.
      AND f.verify_status_cd <> 'REJECTED';

    SELECT COUNT(*)
    INTO duplicate_count
    FROM public.facility AS f
    JOIN public.source_dataset AS d ON d.dataset_id = f.dataset_id
    JOIN public.mountain AS m ON m.mountain_id = f.mountain_id
    WHERE m.mountain_nm = '관악산'
      AND m.use_yn = 'Y'
      AND d.dataset_nm = 'molit:parking:15012896'
      AND f.src_fac_id = '3170000:117-2-000010'
      AND f.fac_type_cd = 'PARKING';

    IF representative_count <> 1 OR duplicate_count <> 1 THEN
        RAISE EXCEPTION
            '삼성 공영주차장 대표·중복 시설이 각각 1건이어야 합니다. 대표: %건, 중복: %건',
            representative_count, duplicate_count;
    END IF;
END
$$;

UPDATE public.facility AS dup
SET dup_of_facility_id = rep.facility_id
FROM public.facility AS rep,
     public.source_dataset AS d
WHERE d.dataset_nm = 'molit:parking:15012896'
  AND rep.dataset_id = d.dataset_id
  AND rep.src_fac_id = 'B551898:117-2-000011'
  AND dup.dataset_id = d.dataset_id
  AND dup.src_fac_id = '3170000:117-2-000010'
  AND dup.mountain_id = rep.mountain_id
  AND dup.dup_of_facility_id IS DISTINCT FROM rep.facility_id;

DO $$
DECLARE
    linked_count bigint;
    chained_count bigint;
BEGIN
    SELECT COUNT(*)
    INTO linked_count
    FROM public.facility AS dup
    JOIN public.facility AS rep ON rep.facility_id = dup.dup_of_facility_id
    JOIN public.source_dataset AS d ON d.dataset_id = dup.dataset_id
    WHERE d.dataset_nm = 'molit:parking:15012896'
      AND dup.src_fac_id = '3170000:117-2-000010'
      AND rep.src_fac_id = 'B551898:117-2-000011'
      AND rep.dup_of_facility_id IS NULL;

    -- 중복 시설이 다른 중복 시설을 가리키면 대표가 조회에서 사라지므로 막는다.
    SELECT COUNT(*)
    INTO chained_count
    FROM public.facility AS dup
    JOIN public.facility AS rep ON rep.facility_id = dup.dup_of_facility_id
    JOIN public.mountain AS m ON m.mountain_id = dup.mountain_id
    WHERE m.mountain_nm = '관악산'
      AND m.use_yn = 'Y'
      AND (rep.dup_of_facility_id IS NOT NULL OR rep.mountain_id <> dup.mountain_id);

    IF linked_count <> 1 OR chained_count <> 0 THEN
        RAISE EXCEPTION
            '관악산 시설 중복 지정 검증에 실패했습니다. 지정: %건, 잘못된 연결: %건',
            linked_count, chained_count;
    END IF;
END
$$;

COMMIT;
