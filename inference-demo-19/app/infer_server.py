#!/usr/bin/env python3
"""
AI 情感推理服务 - 端到端交付项目
功能：提供 HTTP 接口，对输入文本做情感分析
"""
from http.server import HTTPServer, BaseHTTPRequestHandler
import json
import os
import time

# 模型配置
MODEL_CONFIG = {
    "model_name": "sentiment-classifier",
    "model_version": os.environ.get("MODEL_VERSION", "v1.0.0"),
    "framework": "Python-Standard-Library",
    "labels": ["正面", "负面", "中性"],
    "port": int(os.environ.get("SERVICE_PORT", "8000"))
}

def infer(text):
    """情感推理逻辑"""
    positive_words = ["好", "棒", "喜欢", "优秀", "满意", "开心", "不错", "推荐"]
    negative_words = ["差", "烂", "讨厌", "糟糕", "失望", "难过", "垃圾", "坑"]
    score = 0
    matched_pos = [w for w in positive_words if w in text]
    matched_neg = [w for w in negative_words if w in text]
    score = len(matched_pos) - len(matched_neg)

    if score > 0:
        label = "正面"
        confidence = min(0.95, 0.6 + score * 0.1)
    elif score < 0:
        label = "负面"
        confidence = min(0.95, 0.6 + abs(score) * 0.1)
    else:
        label = "中性"
        confidence = 0.5

    return {
        "text": text,
        "label": label,
        "confidence": round(confidence, 4),
        "score": score,
        "matched_positive": matched_pos,
        "matched_negative": matched_neg,
        "model": MODEL_CONFIG["model_name"],
        "model_version": MODEL_CONFIG["model_version"]
    }

class InferHandler(BaseHTTPRequestHandler):
    def _send_json(self, status_code, data):
        body = json.dumps(data, ensure_ascii=False).encode("utf-8")
        self.send_response(status_code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("X-Model-Name", MODEL_CONFIG["model_name"])
        self.send_header("X-Model-Version", MODEL_CONFIG["model_version"])
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        from urllib.parse import urlparse, parse_qs
        parsed = urlparse(self.path)

        if parsed.path == "/health":
            self._send_json(200, {"status": "ok", "model_loaded": True, "timestamp": time.time()})
        elif parsed.path == "/model/info":
            self._send_json(200, MODEL_CONFIG)
        elif parsed.path == "/infer":
            params = parse_qs(parsed.query)
            text = params.get("text", [""])[0]
            if not text:
                self._send_json(400, {"error": "缺少 text 参数", "code": 400})
                return
            t0 = time.time()
            result = infer(text)
            result["inference_time_ms"] = round((time.time() - t0) * 1000, 2)
            self._send_json(200, result)
        else:
            self._send_json(404, {"error": "接口不存在", "path": self.path, "code": 404})

    def do_POST(self):
        from urllib.parse import urlparse
        parsed = urlparse(self.path)
        content_length = int(self.headers.get("Content-Length", 0))
        body = self.rfile.read(content_length)

        if parsed.path == "/infer":
            try:
                data = json.loads(body)
                text = data.get("text", "")
                if not text:
                    self._send_json(400, {"error": "缺少 text 字段", "code": 400})
                    return
                t0 = time.time()
                result = infer(text)
                result["inference_time_ms"] = round((time.time() - t0) * 1000, 2)
                self._send_json(200, result)
            except json.JSONDecodeError:
                self._send_json(400, {"error": "JSON 格式错误", "code": 400})
        elif parsed.path == "/infer/batch":
            try:
                data = json.loads(body)
                texts = data.get("texts", [])
                if not isinstance(texts, list) or len(texts) == 0:
                    self._send_json(400, {"error": "texts 必须是非空数组", "code": 400})
                    return
                t0 = time.time()
                results = [infer(t) for t in texts]
                self._send_json(200, {
                    "count": len(results),
                    "total_time_ms": round((time.time() - t0) * 1000, 2),
                    "results": results
                })
            except json.JSONDecodeError:
                self._send_json(400, {"error": "JSON 格式错误", "code": 400})
        else:
            self._send_json(404, {"error": "接口不存在", "path": self.path, "code": 404})

    def log_message(self, format, *args):
        print(f"[{self.command}] {args[0]} -> {self.path}")

if __name__ == "__main__":
    port = MODEL_CONFIG["port"]
    server = HTTPServer(("0.0.0.0", port), InferHandler)
    print("=" * 60)
    print(f"  AI 情感推理服务启动成功")
    print(f"  模型: {MODEL_CONFIG['model_name']} v{MODEL_CONFIG['model_version']}")
    print(f"  监听: 0.0.0.0:{port}")
    print(f"  接口: GET /health, GET /model/info, GET/POST /infer, POST /infer/batch")
    print("=" * 60)
    server.serve_forever()
