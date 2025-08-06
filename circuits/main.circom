include "poseidon2.circom";

// 主电路: 验证隐私输入的哈希值等于公开输入
template Main() {
    // 公开输入: 预期的哈希结果
    signal public input expectedHash;
    // 隐私输入: 哈希原象 (两个元素)
    signal private input inputs[2];
    
    // 计算哈希
    component poseidon = Poseidon2Hash();
    poseidon.inputs[0] <== inputs[0];
    poseidon.inputs[1] <== inputs[1];
    
    // 约束: 计算的哈希必须等于公开输入的哈希
    poseidon.hash === expectedHash;
}

// 实例化主电路
component main = Main();
