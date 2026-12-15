-- =====================================================
-- Facility Duplicate Seed
-- 신규 9개 산 편의시설 중복 처리
--
-- 원천 데이터는 삭제하지 않으며,
-- 동일 산 내 중복 시설을 대표 시설에 연결한다.
--
-- PARKING: 7건
-- TOILET:  7건
-- =====================================================

BEGIN;

DO $$
DECLARE
    pair RECORD;
    representative_id BIGINT;
    duplicate_id BIGINT;
    existing_dup_id BIGINT;
    updated_count INTEGER := 0;
BEGIN
    FOR pair IN
        SELECT *
        FROM (
            VALUES
                -- 불암산 주차장
                (
                    '불암산', 'PARKING',
                    'buram:3990000:222-1-000034',
                    'buram:B552094:222-1-000034'
                ),

                -- 수락산 주차장
                (
                    '수락산', 'PARKING',
                    'surak:3990000:222-1-000010',
                    'surak:B552094:222-1-000010'
                ),
                (
                    '수락산', 'PARKING',
                    'surak:3990000:222-1-000011',
                    'surak:B552094:222-1-000011'
                ),
                (
                    '수락산', 'PARKING',
                    'surak:3990000:222-1-000014',
                    'surak:B552094:222-1-000014'
                ),
                (
                    '수락산', 'PARKING',
                    'surak:3990000:222-1-000015',
                    'surak:B552094:222-1-000015'
                ),
                (
                    '수락산', 'PARKING',
                    'surak:3990000:222-2-000023',
                    'surak:B552094:222-2-000023'
                ),
                (
                    '수락산', 'PARKING',
                    'surak:3990000:222-2-000024',
                    'surak:B552094:222-2-000024'
                ),

                -- 북한산 화장실
                (
                    '북한산', 'TOILET',
                    'bukhan:292547',
                    'bukhan:292555'
                ),

                -- 인왕산 화장실
                (
                    '인왕산', 'TOILET',
                    'inwang:292547',
                    'inwang:292555'
                ),
                (
                    '인왕산', 'TOILET',
                    'inwang:289692',
                    'inwang:292521'
                ),

                -- 아차산 화장실
                (
                    '아차산', 'TOILET',
                    'acha:291429',
                    'acha:291430'
                ),
                (
                    '아차산', 'TOILET',
                    'acha:290919',
                    'acha:290920'
                ),

                -- 용마산 화장실
                (
                    '용마산', 'TOILET',
                    'yongma:290919',
                    'yongma:290920'
                ),

                -- 청계산 화장실
                (
                    '청계산', 'TOILET',
                    'cheonggye:b7c19ced8075aadfba3a7264f4072ad1',
                    'cheonggye:e6a29cac2d52d9815f598e230c264cd2'
                )
        ) AS mapping (
            mountain_nm,
            fac_type_cd,
            representative_src_id,
            duplicate_src_id
        )
    LOOP
        -- 대표 시설 조회
        SELECT f.facility_id
        INTO STRICT representative_id
        FROM public.facility f
        JOIN public.mountain m
            ON m.mountain_id = f.mountain_id
        WHERE m.mountain_nm = pair.mountain_nm
          AND f.fac_type_cd = pair.fac_type_cd
          AND f.src_fac_id = pair.representative_src_id
          AND f.dup_of_facility_id IS NULL
          AND f.verify_status_cd <> 'REJECTED';

        -- 중복 시설 조회
        SELECT
            f.facility_id,
            f.dup_of_facility_id
        INTO STRICT
            duplicate_id,
            existing_dup_id
        FROM public.facility f
        JOIN public.mountain m
            ON m.mountain_id = f.mountain_id
        WHERE m.mountain_nm = pair.mountain_nm
          AND f.fac_type_cd = pair.fac_type_cd
          AND f.src_fac_id = pair.duplicate_src_id
          AND f.verify_status_cd <> 'REJECTED';

        -- 자기 참조 방지
        IF representative_id = duplicate_id THEN
            RAISE EXCEPTION
                'Self-reference is not allowed: %',
                duplicate_id;
        END IF;

        -- 기존 중복 연결 덮어쓰기 방지
        IF existing_dup_id IS NOT NULL
           AND existing_dup_id <> representative_id THEN
            RAISE EXCEPTION
                'Conflicting duplicate mapping: %',
                duplicate_id;
        END IF;

        -- 연쇄 중복 참조 방지
        IF EXISTS (
            SELECT 1
            FROM public.facility
            WHERE dup_of_facility_id = duplicate_id
        ) THEN
            RAISE EXCEPTION
                'Facility is already a representative: %',
                duplicate_id;
        END IF;

        -- 동일한 연결이 이미 존재하면 건너뛴다.
        IF existing_dup_id IS NULL THEN
            UPDATE public.facility
            SET dup_of_facility_id = representative_id
            WHERE facility_id = duplicate_id;

            updated_count := updated_count + 1;
        END IF;
    END LOOP;

    RAISE NOTICE
        'Facility duplicate mapping completed: % rows updated',
        updated_count;
END $$;

COMMIT;