-- Oracle SQL Developer 스크립트 실행용. 호출자가 커밋을 결정한다.
CREATE OR REPLACE PROCEDURE expire_reservations AS
    cutoff CONSTANT DATE := SYSDATE - 2;
BEGIN
    SAVEPOINT before_expiry;
    FOR r IN (
        SELECT trade_id, item_id, request_id FROM trade
        WHERE trade_status = '예약중' AND reserved_at <= cutoff
        ORDER BY trade_id
        FOR UPDATE SKIP LOCKED
    ) LOOP
        UPDATE trade SET trade_status = '예약취소'
        WHERE trade_id = r.trade_id AND trade_status = '예약중'
          AND reserved_at <= cutoff;
        IF SQL%ROWCOUNT = 1 THEN
            UPDATE purchase_request SET request_status = '만료'
            WHERE request_id = r.request_id AND item_id = r.item_id AND request_status = '승인';
            IF SQL%ROWCOUNT <> 1 THEN
                raise_application_error(-20008, '승인 요청 불일치');
            END IF;
            UPDATE item SET item_status = '판매중'
            WHERE item_id = r.item_id AND item_status = '예약중';
            IF SQL%ROWCOUNT <> 1 THEN
                raise_application_error(-20009, '물품 상태 불일치');
            END IF;
        END IF;
    END LOOP;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK TO before_expiry;
        RAISE;
END;
/
-- 선택 사항: 아래 작업은 비활성 상태로 등록된다. CREATE JOB 권한 필요.
BEGIN
    DBMS_SCHEDULER.CREATE_JOB(
        job_name => 'MARKET_EXPIRE_48H',
        job_type => 'PLSQL_BLOCK',
        job_action => 'BEGIN expire_reservations; COMMIT; END;',
        repeat_interval => 'FREQ=MINUTELY;INTERVAL=1',
        enabled => FALSE,
        auto_drop => FALSE
    );
END;
/
