/* =========================================================
   05_user_view_queries.sql
   중고거래 플랫폼 - 사용자별 조회 및 동네 물품 검색 SQL
   ========================================================= */

/* 1. 회원별 등록 물품 조회 / 내 물품 목록
   - 판매자가 자신이 등록한 물품만 조회
   - 인증된 APEX 사용자: APP_USER
*/
SELECT
    item_id,
    seller_id,
    title,
    category,
    price,
    deal_place,
    item_status,
    registered_at
FROM item
WHERE seller_id = :APP_USER
ORDER BY registered_at DESC;

/* 2. 내가 받은 구매 요청
   - 판매자 입장에서 자신의 물품에 들어온 구매 요청만 조회
   - 인증된 APEX 사용자: APP_USER
*/
SELECT
    pr.request_id,
    pr.item_id,
    i.title AS item_title,
    pr.buyer_id,
    pr.request_price,
    pr.request_message,
    pr.request_status,
    pr.requested_at,
    pr.approved_at
FROM purchase_request pr
JOIN item i
  ON pr.item_id = i.item_id
WHERE i.seller_id = :APP_USER
ORDER BY pr.requested_at DESC;

/* 3. 내가 보낸 구매 요청
   - 구매자 입장에서 자신이 보낸 구매 요청만 조회
   - 인증된 APEX 사용자: APP_USER
*/
SELECT
    pr.request_id,
    pr.item_id,
    i.title AS item_title,
    i.seller_id,
    pr.request_price,
    pr.request_message,
    pr.request_status,
    pr.requested_at,
    pr.approved_at
FROM purchase_request pr
JOIN item i
  ON pr.item_id = i.item_id
WHERE pr.buyer_id = :APP_USER
ORDER BY pr.requested_at DESC;

/* 4. 내 거래 내역
   - 자신이 판매자 또는 구매자로 참여한 거래만 조회
   - 인증된 APEX 사용자: APP_USER
*/
SELECT
    t.trade_id,
    t.item_id,
    i.title AS item_title,
    t.request_id,
    t.seller_id,
    t.buyer_id,
    t.final_price,
    t.trade_status,
    t.reserved_at,
    t.completed_at
FROM trade t
JOIN item i
  ON t.item_id = i.item_id
WHERE t.seller_id = :APP_USER
   OR t.buyer_id = :APP_USER
ORDER BY t.reserved_at DESC;

/* 5. 내 채팅방
   - 자신이 판매자 또는 구매자로 참여한 채팅방만 조회
   - 인증된 APEX 사용자: APP_USER
*/
SELECT
    cr.room_id,
    cr.item_id,
    i.title AS item_title,
    cr.seller_id,
    cr.buyer_id,
    cr.created_at
FROM chat_room cr
JOIN item i
  ON cr.item_id = i.item_id
WHERE cr.seller_id = :APP_USER
   OR cr.buyer_id = :APP_USER
ORDER BY cr.created_at DESC;

/* 6. 내 채팅 메시지
   - 자신이 참여한 채팅방의 메시지만 조회
   - 인증된 APEX 사용자: APP_USER
*/
SELECT
    cm.message_id,
    cm.room_id,
    i.title AS item_title,
    cm.sender_id,
    cm.message_content,
    cm.sent_at,
    cm.is_read
FROM chat_message cm
JOIN chat_room cr
  ON cm.room_id = cr.room_id
JOIN item i
  ON cr.item_id = i.item_id
WHERE cr.seller_id = :APP_USER
   OR cr.buyer_id = :APP_USER
ORDER BY cm.sent_at DESC;

/* 7. 동네 물품 검색
   - 거래 희망 장소 키워드 기준으로 판매중 물품 조회
   - APEX Page Item: P15_AREA_KEYWORD
*/
SELECT
    item_id,
    seller_id,
    title,
    category,
    price,
    deal_place,
    item_status,
    registered_at
FROM item
WHERE item_status = '판매중'
  AND (
        :P15_AREA_KEYWORD IS NULL
        OR deal_place LIKE '%' || :P15_AREA_KEYWORD || '%'
      )
ORDER BY registered_at DESC;
