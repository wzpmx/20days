#!/bin/bash
BASE_URL=${1:-"http://localhost:8000"}
PASS=0
FAIL=0

echo "============================================================"
echo "  AI 推理服务接口测试"
echo "  服务地址: ${BASE_URL}"
echo "============================================================"
echo ""

test_case() {
    local name=$1
    local cmd=$2
    local expected=$3
    echo "----------------------------------------"
    echo "测试: ${name}"
    result=$(eval ${cmd} 2>&1)
    echo "请求: ${cmd}"
    echo "响应: ${result}"
    if echo "${result}" | grep -q "${expected}"; then
        echo "结果: ✅ 通过"
        PASS=$((PASS+1))
    else
        echo "结果: ❌ 失败 (期望包含: ${expected})"
        FAIL=$((FAIL+1))
    fi
    echo ""
}

test_case "1.健康检查接口" \
    "curl -s ${BASE_URL}/health" \
    '"status": "ok"'

test_case "2.模型信息接口" \
    "curl -s ${BASE_URL}/model/info" \
    '"model_name": "sentiment-classifier"'

test_case "3.GET单条推理(正面)" \
    "curl -s -G --data-urlencode 'text=这个产品很棒，我很满意' ${BASE_URL}/infer" \
    '"label": "正面"'

test_case "4.GET单条推理(负面)" \
    "curl -s -G --data-urlencode 'text=质量太差了，非常失望' ${BASE_URL}/infer" \
    '"label": "负面"'

test_case "5.POST单条推理(中性)" \
    "curl -s -X POST ${BASE_URL}/infer -H 'Content-Type: application/json' -d '{\"text\": \"今天天气一般般\"}'" \
    '"label": "中性"'

test_case "6.POST批量推理" \
    "curl -s -X POST ${BASE_URL}/infer/batch -H 'Content-Type: application/json' -d '{\"texts\": [\"很棒\", \"很差\", \"一般\"]}'" \
    '"count": 3'

test_case "7.缺少参数返回400" \
    "curl -s -o /dev/null -w '%{http_code}' '${BASE_URL}/infer?text='" \
    '400'

test_case "8.不存在接口返回404" \
    "curl -s -o /dev/null -w '%{http_code}' ${BASE_URL}/nonexistent" \
    '404'

echo "============================================================"
echo "  测试总结: 通过 ${PASS} 项, 失败 ${FAIL} 项"
if [ ${FAIL} -eq 0 ]; then
    echo "  结果: ✅ 全部测试通过"
else
    echo "  结果: ❌ 存在失败用例，请检查"
fi
echo "============================================================"
