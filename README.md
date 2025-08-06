# Poseidon2哈希算法的Circom实现

本项目使用Circom语言实现了Poseidon2哈希算法的零知识证明电路，并使用Groth16证明系统生成和验证证明。

## 项目概述

Poseidon2是一种基于 sponge 结构的密码学哈希算法，专为零知识证明场景设计。与SHA系列等传统哈希算法相比，Poseidon2在零知识证明电路中具有更高的效率，所需的约束数量显著减少。

本项目实现了参数为(n, t, d) = (256, 3, 5)的Poseidon2哈希电路，其中：
- n = 256: 输出哈希值的位数
- t = 3: 状态大小（rate + capacity）
- d = 5: S盒中使用的指数

电路设计遵循以下原则：
- 公开输入：Poseidon2哈希值
- 隐私输入：哈希原象（两个输入值）
- 使用Groth16算法生成证明

## 环境要求

- Node.js (v14+) 和 npm
- Circom (v2.0.0+)
- snarkjs (v0.7.0+)
- Python (v3.7+) 用于测试

## 安装依赖

1. 安装Circom和snarkjs：npm install -g circom snarkjs
2. 安装项目依赖：npm install
3. 安装Python依赖：pip install -r requirements.txt
## 使用方法

### 1. 编译电路
bash scripts/compile.sh
该脚本将：
- 编译Circom电路
- 准备见证生成代码
- 下载powersOfTau文件
- 生成zkey文件
- 导出验证密钥

### 2. 生成和验证证明

使用以下命令生成证明（以输入123和456为例）：bash scripts/generate_proof.sh 123 456
该脚本将：
- 生成输入文件
- 计算预期的哈希值
- 生成见证
- 生成证明
- 验证证明

### 3. 运行测试
python -m unittest test/test_poseidon2.py -v
## 项目结构

- `circuits/`: Circom电路代码
  - `sbox.circom`: S盒实现
  - `poseidon2.circom`: Poseidon2哈希算法实现
  - `main.circom`: 主电路，将哈希结果作为公开输入
- `scripts/`: 辅助脚本
  - `compile.sh`: 编译电路
  - `generate_proof.sh`: 生成和验证证明
- `test/`: 测试代码
- `docs/`: 说明文档

## 参考资料

1. Poseidon2哈希算法: https://eprint.iacr.org/2023/323.pdf
2. Circom文档: https://docs.circom.io/
3. Circom库: https://github.com/iden3/circomlib    
