-- APEX 관리자 전용 보고서. 세션 사용자가 관리자가 아니면 결과를 반환하지 않는다.
SELECT i.category, COUNT(*) AS deals, SUM(t.final_price) AS total_price,
       ROUND(AVG(t.final_price)) AS avg_price
FROM trade t JOIN item i ON i.item_id = t.item_id
WHERE t.trade_status = '거래완료'
  AND EXISTS (SELECT 1 FROM tp_member WHERE member_id = :APP_USER AND member_role = 'ADMIN')
GROUP BY i.category
ORDER BY total_price DESC, i.category;

SELECT seller_id, COUNT(*) AS deals, SUM(final_price) AS total_price,
       DENSE_RANK() OVER (ORDER BY SUM(final_price) DESC) AS sales_rank
FROM trade
WHERE trade_status = '거래완료'
  AND EXISTS (SELECT 1 FROM tp_member WHERE member_id = :APP_USER AND member_role = 'ADMIN')
GROUP BY seller_id
ORDER BY sales_rank, seller_id;
