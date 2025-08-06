#!/bin/bash

# 检查参数
if [ $# -ne 2 ]; then
    echo "用法: $0 <input1> <input2>"
    echo "示例: $0 12345 67890"
    exit 1
fi

INPUT1=$1
INPUT2=$2

# 确保目录存在
mkdir -p build

# 生成输入文件
echo "生成输入文件..."
cat > build/input.json << EOF
{
    "inputs": [$INPUT1, $INPUT2],
    "expectedHash": 0
}
EOF

# 计算哈希值（作为expectedHash）
echo "计算预期哈希值..."
python3 - <<END
import json
from pycryptodome.math.numbertheory import inverse

# 定义参数
P = 21888242871839275222246405745257275088548364400416034343698204186575808495617
ROUND_CONSTANTS = [
    1, 2, 3, 4, 5, 6, 7, 8, 9, 10,
    11, 12, 13, 14, 15, 16, 17, 18, 19, 20,
    21, 22, 23, 24, 25, 26, 27, 28, 29, 30,
    31, 32, 33, 34, 35, 36, 37, 38, 39, 40,
    41, 42, 43, 44, 45, 46, 47, 48, 49, 50
]
M = [
    [1, 1, 1],
    [1, 0, 0],
    [0, 1, 0]
]
FULL_ROUNDS = 8
PARTIAL_ROUNDS = 4
TOTAL_ROUNDS = FULL_ROUNDS + PARTIAL_ROUNDS

# S盒函数
def sbox(x):
    return pow(x, 5, P)

# 计算Poseidon2哈希
def poseidon2_hash(inputs):
    state = [0, inputs[0] % P, inputs[1] % P]
    
    # 前半部分完整轮
    for r in range(FULL_ROUNDS // 2):
        # 添加轮常量
        for i in range(3):
            state[i] = (state[i] + ROUND_CONSTANTS[r * 3 + i]) % P
        # 应用S盒
        for i in range(3):
            state[i] = sbox(state[i])
        # 线性混合
        new_state = [0, 0, 0]
        for i in range(3):
            for j in range(3):
                new_state[i] = (new_state[i] + M[i][j] * state[j]) % P
        state = new_state
    
    # 部分轮
    for r in range(PARTIAL_ROUNDS):
        round_idx = FULL_ROUNDS // 2 + r
        # 添加轮常量
        for i in range(3):
            state[i] = (state[i] + ROUND_CONSTANTS[round_idx * 3 + i]) % P
        # 仅对第一个元素应用S盒
        state[0] = sbox(state[0])
        # 线性混合
        new_state = [0, 0, 0]
        for i in range(3):
            for j in range(3):
                new_state[i] = (new_state[i] + M[i][j] * state[j]) % P
        state = new_state
    
    # 后半部分完整轮
    for r in range(FULL_ROUNDS // 2):
        round_idx = FULL_ROUNDS // 2 + PARTIAL_ROUNDS + r
        # 添加轮常量
        for i in range(3):
            state[i] = (state[i] + ROUND_CONSTANTS[round_idx * 3 + i]) % P
        # 应用S盒
        for i in range(3):
            state[i] = sbox(state[i])
        # 线性混合
        new_state = [0, 0, 0]
        for i in range(3):
            for j in range(3):
                new_state[i] = (new_state[i] + M[i][j] * state[j]) % P
        state = new_state
    
    return state[0]

# 读取输入
with open('build/input.json', 'r') as f:
    input_data = json.load(f)

# 计算哈希
hash_result = poseidon2_hash(input_data['inputs'])

# 更新输入文件，设置expectedHash
input_data['expectedHash'] = hash_result
with open('build/input.json', 'w') as f:
    json.dump(input_data, f)

print(f"计算的哈希值: {hash_result}")
END

# 生成见证
echo "生成见证..."
node build/main_js/generate_witness.js build/main_js/main.wasm build/input.json build/witness.wtns

# 生成证明
echo "生成证明..."
snarkjs groth16 prove build/main_final.zkey build/witness.wtns build/proof.json build/public.json

# 验证证明
echo "验证证明..."
snarkjs groth16 verify build/verification_key.json build/public.json build/proof.json

echo "证明生成和验证完成！"
echo "证明文件: build/proof.json"
echo "公开输入: build/public.json"
