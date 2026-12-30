-- 03_approve_request_plsql.sql
-- APEX 구매 요청 승인 페이지 Dynamic Action의 Execute Server-side Code용 예시 (로그인 필수, APP_USER = member_id)

DECLARE
    v_item_id     PURCHASE_REQUEST.item_id%TYPE;
    v_buyer_id    PURCHASE_REQUEST.buyer_id%TYPE;
    v_seller_id   ITEM.seller_id%TYPE;
BEGIN
    SAVEPOINT market_action;
    SELECT pr.item_id,
           pr.buyer_id,
           i.seller_id
    INTO v_item_id,
         v_buyer_id,
         v_seller_id
    FROM PURCHASE_REQUEST pr
    JOIN ITEM i
      ON pr.item_id = i.item_id
    WHERE pr.request_id = :P19_REQUEST_ID
      AND pr.request_status = '대기'
      AND i.seller_id = :APP_USER
      AND pr.buyer_id <> i.seller_id
      AND i.item_status = '판매중';

    -- 물품을 먼저 확보해 같은 물품의 승인 요청을 직렬화합니다.
    UPDATE ITEM SET item_status = '예약중'
    WHERE item_id = v_item_id AND seller_id = v_seller_id
      AND item_status = '판매중';
    IF SQL%ROWCOUNT <> 1 THEN
        raise_application_error(-20003, '물품 상태가 변경되었습니다.');
    END IF;

    UPDATE PURCHASE_REQUEST
    SET request_status = '승인',
        approved_at = SYSDATE
    WHERE request_id = :P19_REQUEST_ID AND item_id = v_item_id
      AND buyer_id = v_buyer_id AND request_status = '대기';
    IF SQL%ROWCOUNT <> 1 THEN
        raise_application_error(-20004, '구매 요청 상태가 변경되었습니다.');
    END IF;

    UPDATE PURCHASE_REQUEST SET request_status = '거절'
    WHERE item_id = v_item_id
      AND request_id <> :P19_REQUEST_ID AND request_status = '대기';

    INSERT INTO TRADE (
        item_id,
        request_id,
        seller_id,
        buyer_id,
        trade_status,
        reserved_at
    )
    VALUES (
        v_item_id,
        :P19_REQUEST_ID,
        v_seller_id,
        v_buyer_id,
        '예약중',
        SYSDATE
    );

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        ROLLBACK TO market_action;
        raise_application_error(
            -20001,
            '승인 가능한 본인 물품의 요청이 없습니다.'
        );
    WHEN OTHERS THEN
        ROLLBACK TO market_action;
        RAISE;
END;
