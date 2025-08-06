import os
import json
import subprocess
import unittest
from pycryptodome.math.numbertheory import inverse

# 定义Poseidon2参数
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


# S盒函数
def sbox(x):
    return pow(x, 5, P)


# Python实现的Poseidon2哈希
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


class TestPoseidon2(unittest.TestCase):
    """测试Poseidon2哈希电路"""

    @classmethod
    def setUpClass(cls):
        """在所有测试前编译电路"""
        # 确保build目录存在
        os.makedirs("build", exist_ok=True)

        # 编译电路
        print("正在编译电路...")
        result = subprocess.run(
            ["bash", "scripts/compile.sh"],
            capture_output=True,
            text=True
        )
        if result.returncode != 0:
            print("编译错误输出:")
            print(result.stderr)
            raise Exception("电路编译失败")

    def test_hash_consistency(self):
        """测试Python实现与电路实现的一致性"""
        # 测试用例
        test_cases = [
            (123, 456),
            (0, 0),
            (1, 2),
            (987654321, 123456789)
        ]

        for a, b in test_cases:
            with self.subTest(a=a, b=b):
                # 计算Python实现的哈希
                expected_hash = poseidon2_hash([a, b])
                print(f"测试用例 ({a}, {b}): 预期哈希 = {expected_hash}")

                # 使用电路生成证明并验证
                result = subprocess.run(
                    ["bash", "scripts/generate_proof.sh", str(a), str(b)],
                    capture_output=True,
                    text=True
                )

                # 检查是否成功
                self.assertEqual(result.returncode, 0,
                                 f"生成证明失败: {result.stderr}")

                # 检查验证结果
                self.assertIn("OK", result.stdout,
                              "证明验证失败")

                # 检查公开输出是否正确
                with open("build/public.json", "r") as f:
                    public_output = json.load(f)
                    self.assertEqual(len(public_output), 1)
                    self.assertEqual(int(public_output[0]), expected_hash)


if __name__ == "__main__":
    unittest.main()
