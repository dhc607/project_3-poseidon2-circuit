#!/bin/bash

# 确保目录存在
mkdir -p build

# 编译电路
echo "编译电路..."
circom circuits/main.circom --r1cs --wasm --sym -o build/

# 生成见证计算代码
echo "生成见证计算代码..."
cd build/main_js || exit
npm install
cd ../..

# 下载powersOfTau
echo "下载powersOfTau..."
if [ ! -f "build/powersOfTau28_hez_final_15.ptau" ]; then
    wget https://hermez.s3-eu-west-1.amazonaws.com/powersOfTau28_hez_final_15.ptau -O build/powersOfTau28_hez_final_15.ptau
fi

# 生成zkey
echo "生成zkey..."
snarkjs groth16 setup build/main.r1cs build/powersOfTau28_hez_final_15.ptau build/main_0000.zkey

# 贡献到zkey（仅用于测试）
echo "贡献到zkey..."
snarkjs zkey contribute build/main_0000.zkey build/main_final.zkey --name="First contribution" -v -e="random text"

# 导出验证密钥
echo "导出验证密钥..."
snarkjs zkey export verificationkey build/main_final.zkey build/verification_key.json

echo "编译完成！"
