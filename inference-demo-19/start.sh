#!/bin/bash
# ============================================================
# AI 推理服务一键启动脚本
# 用法: bash start.sh
# ============================================================

IMAGE_NAME="ai-inference-demo"
IMAGE_TAG="v1.0.0"
CONTAINER_NAME="ai-inference-service"
HOST_PORT=8000
CONTAINER_PORT=8000

echo "============================================================"
echo "  AI 推理服务启动脚本"
echo "============================================================"

# 1. 检查 Docker 是否运行
echo "[1/4] 检查 Docker 服务状态..."
if ! docker info &> /dev/null; then
    echo "  错误: Docker 服务未运行，请先启动 Docker"
    exit 1
fi
echo "  Docker 服务正常"

# 2. 构建镜像（如果不存在）
echo "[2/4] 检查/构建 Docker 镜像..."
if docker image inspect ${IMAGE_NAME}:${IMAGE_TAG} &> /dev/null; then
    echo "  镜像已存在: ${IMAGE_NAME}:${IMAGE_TAG}，跳过构建"
else
    echo "  开始构建镜像: ${IMAGE_NAME}:${IMAGE_TAG}..."
    docker build -t ${IMAGE_NAME}:${IMAGE_TAG} .
    if [ $? -ne 0 ]; then
        echo "  错误: 镜像构建失败"
        exit 1
    fi
    echo "  镜像构建成功"
fi

# 3. 停止旧容器（如果存在）
echo "[3/4] 清理旧容器..."
if docker ps -a --format '{{.Names}}' | grep -q "^${CONTAINER_NAME}$"; then
    echo "  停止并删除旧容器: ${CONTAINER_NAME}"
    docker rm -f ${CONTAINER_NAME}
else
    echo "  无旧容器，跳过"
fi

# 4. 启动新容器
echo "[4/4] 启动推理服务容器..."
docker run -d \
    --name ${CONTAINER_NAME} \
    -p ${HOST_PORT}:${CONTAINER_PORT} \
    -e MODEL_VERSION=v1.0.0 \
    -e SERVICE_PORT=8000 \
    --restart unless-stopped \
    ${IMAGE_NAME}:${IMAGE_TAG}

if [ $? -ne 0 ]; then
    echo "  错误: 容器启动失败"
    exit 1
fi

echo ""
echo "============================================================"
echo "  服务启动成功!"
echo "  容器名: ${CONTAINER_NAME}"
echo "  镜像:   ${IMAGE_NAME}:${IMAGE_TAG}"
echo "  访问地址: http://localhost:${HOST_PORT}"
echo "  健康检查: http://localhost:${HOST_PORT}/health"
echo "  模型信息: http://localhost:${HOST_PORT}/model/info"
echo "  推理接口: http://localhost:${HOST_PORT}/infer?text=你好"
echo "============================================================"
echo ""
echo "等待服务启动..."
sleep 3
echo "健康检查结果:"
curl -s http://localhost:${HOST_PORT}/health
echo ""
