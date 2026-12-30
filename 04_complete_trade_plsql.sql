-- 04_complete_trade_plsql.sql
-- APEX 거래 완료 처리 페이지 Dynamic Action의 Execute Server-side Code용 예시 (로그인 필수, APP_USER = member_id)

DECLARE
    v_item_id TRADE.item_id%TYPE;
BEGIN
    SAVEPOINT market_action;
    IF :P20_FINAL_PRICE IS NULL OR NOT REGEXP_LIKE(:P20_FINAL_PRICE, '^[0-9]{1,12}$') THEN
        raise_application_error(-20005, '12자리 이하의 원 단위 정수가 필요합니다.');
    END IF;
    SELECT item_id
    INTO v_item_id
    FROM TRADE
    WHERE trade_id = :P20_TRADE_ID AND seller_id = :APP_USER
      AND trade_status = '예약중' AND reserved_at > SYSDATE - 2;

    UPDATE TRADE
    SET trade_status = '거래완료',
        final_price = TO_NUMBER(:P20_FINAL_PRICE),
        completed_at = SYSDATE
    WHERE trade_id = :P20_TRADE_ID AND seller_id = :APP_USER AND trade_status = '예약중' AND reserved_at > SYSDATE - 2;
    IF SQL%ROWCOUNT <> 1 THEN
        raise_application_error(-20006, '예약이 만료되었거나 상태가 변경되었습니다.');
    END IF;

    UPDATE ITEM
    SET item_status = '거래완료'
    WHERE item_id = v_item_id AND seller_id = :APP_USER AND item_status = '예약중';
    IF SQL%ROWCOUNT <> 1 THEN
        raise_application_error(-20007, '물품 상태를 확인하세요.');
    END IF;

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        ROLLBACK TO market_action;
        raise_application_error(
            -20002,
            '완료 가능한 본인 거래가 없습니다.'
        );
    WHEN OTHERS THEN
        ROLLBACK TO market_action;
        RAISE;
END;
