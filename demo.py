"""48시간을 기다리지 않고 메모리 DB에서 만료와 재거래를 재현합니다."""
from market import approve, complete, connect, initialize, request_purchase


def show(db, label):
    print(label)
    print('물품', db.execute('SELECT item_status FROM item').fetchone()[0])
    print('요청', db.execute('SELECT request_id, request_status FROM purchase_request ORDER BY request_id').fetchall())
    print('거래', db.execute('SELECT trade_id, trade_status, final_price FROM trade ORDER BY trade_id').fetchall())


if __name__ == '__main__':
    db = connect(':memory:')
    initialize(db)
    approve(db, 'seller', 1)
    show(db, '1. 첫 구매자 예약')
    db.execute("UPDATE trade SET reserved_at=datetime('now','-48 hours')")
    req = request_purchase(db, 'buyer2', 1, 8000)
    show(db, '2. 48시간 경과 후 새 구매 요청')
    complete(db, 'seller', approve(db, 'seller', req), 8000)
    show(db, '3. 두 번째 구매자에게 판매')
    db.close()
