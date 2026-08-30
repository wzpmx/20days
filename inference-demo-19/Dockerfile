# ============================================================
# AI 情感推理服务 - Dockerfile
# 基础镜像: python:3.9-slim (轻量级)
# ============================================================

FROM python:3.9-slim

# 设置维护者信息
LABEL maintainer="FAE-Delivery"
LABEL project="ai-inference-demo"
LABEL version="v1.0.0"
LABEL description="AI 情感推理服务 - 端到端交付项目"

# 设置环境变量
ENV APP_DIR=/app
ENV MODEL_VERSION=v1.0.0
ENV SERVICE_PORT=8000
ENV PYTHONUNBUFFERED=1

# 设置工作目录
WORKDIR /app

# 复制依赖文件并安装（利用缓存层）
COPY app/requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt -i https://pypi.tuna.tsinghua.edu.cn/simple

# 复制应用代码
COPY app/ .

# 暴露服务端口
EXPOSE 8000

# 健康检查
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD python -c "import urllib.request; urllib.request.urlopen('http://localhost:8000/health')" || exit 1

# 容器启动命令
CMD ["python", "infer_server.py"]
