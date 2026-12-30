import tempfile, unittest, threading
from concurrent.futures import ThreadPoolExecutor
from market import connect,initialize,approve,complete,sqlite3

class MarketTests(unittest.TestCase):
    def setUp(self):
        folder=tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.path=folder.name+'/shop.db'
        self.db=connect(self.path)
        self.addCleanup(self.db.close)
        initialize(self.db)

    def status(self):
        return self.db.execute("SELECT item_status FROM item").fetchone()[0]

    def test_history(self):
        approve(self.db,'seller',2)
        self.assertEqual(self.db.execute("SELECT request_status FROM purchase_request ORDER BY request_id").fetchall(),[('거절',),('승인',)])
        self.assertEqual(self.status(),'예약중')

    def test_actor(self):
        with self.assertRaises(ValueError): approve(self.db,'buyer2',1)
        key=approve(self.db,'seller',1)
        with self.assertRaises(ValueError): complete(self.db,'buyer1',key,5)
        self.assertEqual(self.status(),'예약중')

    def test_amount(self):
        key=approve(self.db,'seller',1)
        for price in [None,-1,2.3,True,10**12]:
            with self.assertRaises(ValueError): complete(self.db,'seller',key,price)
        complete(self.db,'seller',key,0)
        self.assertEqual(self.status(),'거래완료')

    def test_duplicate(self):
        key=approve(self.db,'seller',1)
        with self.assertRaises(ValueError): approve(self.db,'seller',1)
        complete(self.db,'seller',key,9000)
        with self.assertRaises(ValueError): complete(self.db,'seller',key,10)
        self.assertEqual(self.db.execute("SELECT final_price FROM trade").fetchone()[0],9000)

    def test_rollback(self):
        self.db.execute("CREATE TRIGGER fail BEFORE INSERT ON trade BEGIN SELECT RAISE(ABORT,'fault'); END")
        with self.assertRaises(sqlite3.IntegrityError): approve(self.db,'seller',1)
        self.assertEqual(self.status(),'판매중')
        self.assertEqual(self.db.execute("SELECT count(*) FROM purchase_request WHERE request_status='대기'").fetchone()[0],2)

    def test_concurrent(self):
        barrier=threading.Barrier(2,timeout=5)
        def worker(request):
            conn=connect(self.path)
            try:
                barrier.wait()
                approve(conn,'seller',request)
                return True
            except ValueError:
                return False
            finally:
                conn.close()
        with ThreadPoolExecutor(2) as pool:
            self.assertEqual(sum(pool.map(worker,[1,2])),1)
        self.assertEqual(self.db.execute('SELECT count(*) FROM trade').fetchone()[0],1)


    def test_completion_rollback(self):
        key = approve(self.db, 'seller', 1)
        self.db.execute("CREATE TRIGGER fail BEFORE UPDATE ON item BEGIN SELECT RAISE(ABORT,'fault'); END")
        with self.assertRaises(sqlite3.IntegrityError):
            complete(self.db, 'seller', key, 9000)
        row = self.db.execute("SELECT trade_status, final_price, completed_at FROM trade").fetchone()
        self.assertEqual(row, ('예약중', None, None))
        self.assertEqual(self.status(), '예약중')

    def test_other_item_unchanged(self):
        self.db.execute("INSERT INTO item(item_id,seller_id,title,category,price) VALUES(2,'seller','SQL','도서',100)")
        self.db.execute("INSERT INTO purchase_request(item_id,buyer_id,request_price) VALUES(2,'buyer1',100)")
        approve(self.db, 'seller', 1)
        row = self.db.execute("SELECT item_status, request_status FROM item JOIN purchase_request USING(item_id) WHERE item_id=2").fetchone()
        self.assertEqual(row, ('판매중', '대기'))

    def test_self_purchase(self):
        self.db.execute("UPDATE purchase_request SET buyer_id='seller' WHERE request_id=1")
        with self.assertRaises(ValueError):
            approve(self.db, 'seller', 1)
        self.assertEqual(self.status(), '판매중')


if __name__ == '__main__':
    unittest.main()
