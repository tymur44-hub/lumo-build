import json
import threading
import unittest
from unittest.mock import patch
from urllib.request import Request, urlopen
from urllib.error import HTTPError
from http.server import ThreadingHTTPServer
import server

class GatewayTests(unittest.TestCase):
    def setUp(self):
        self.token = "test_" + "a" * 40
        self.patch = patch.object(server, "TOKEN", self.token)
        self.patch.start()
        self.http = ThreadingHTTPServer(("127.0.0.1", 0), server.Handler)
        self.thread = threading.Thread(target=self.http.serve_forever, daemon=True)
        self.thread.start()
        self.url = "http://127.0.0.1:%s/v1/ask" % self.http.server_port
    def tearDown(self):
        self.http.shutdown()
        self.http.server_close()
        self.thread.join()
        self.patch.stop()
    def request(self, payload, token=None):
        headers = {"Content-Type": "application/json"}
        if token is not None:
            headers["Authorization"] = "Bearer " + token
        req = Request(self.url, data=json.dumps(payload).encode(), headers=headers)
        try:
            with urlopen(req, timeout=5) as response:
                return response.status, json.load(response)
        except HTTPError as response:
            return response.code, json.load(response)
    def test_authentication(self):
        self.assertEqual(self.request({"question":"Q","facts":"F"})[0], 401)
        self.assertEqual(self.request({"question":"Q","facts":"F"}, "wrong")[0], 401)
    def test_validation(self):
        self.assertEqual(self.request({"question":"", "facts":"F"}, self.token)[0], 400)
        self.assertEqual(self.request({"question":"Q","facts":"F","history":[{"role":"system","content":"bad"}]}, self.token)[0], 400)
        self.assertEqual(self.request({"question":"Q","facts":"a"*50000}, self.token)[0], 413)
    def test_success_and_failure(self):
        payload = {"question":"Какая выручка?", "facts":"Выручка: 1200 ₽", "history":[]}
        with patch.object(server, "infer", return_value={"answer":"1200 ₽", "model":"test"}) as mock:
            self.assertEqual(self.request(payload, self.token), (200, {"answer":"1200 ₽","model":"test"}))
            mock.assert_called_once_with(payload)
        with patch.object(server, "infer", side_effect=TimeoutError):
            self.assertEqual(self.request(payload, self.token)[0], 503)
    def test_model_contract(self):
        from io import BytesIO
        fake = BytesIO(json.dumps({"message":{"content":"1200 ₽"}}).encode())
        with patch.object(server.urllib.request, "urlopen", return_value=fake) as mock:
            result = server.infer({"question":"Выручка?","facts":"1200 ₽","history":[]})
            req = mock.call_args.args[0]
            sent = json.loads(req.data)
            self.assertEqual(sent["model"], server.MODEL)
            self.assertFalse(sent["stream"])
            self.assertIn("1200", sent["messages"][-1]["content"])
            self.assertEqual(result["answer"], "1200 ₽")

if __name__ == "__main__":
    unittest.main()
