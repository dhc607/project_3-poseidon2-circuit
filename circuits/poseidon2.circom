include "sbox.circom";

// Poseidon2哈希算法电路实现
// 参数配置: (n, t, d) = (256, 3, 5)
// n: 输出哈希长度(比特)
// t: 状态大小(rate + capacity) = 3
// d: S盒指数 = 5

// 有限域素数 p = 2^256 - 2^32 - 2^9 - 2^8 - 2^7 - 2^6 - 2^4 - 1
// 这是用于256位哈希的标准素数
constant P = 21888242871839275222246405745257275088548364400416034343698204186575808495617;

// 轮常量 - 实际应用中应使用规范的轮常量
// 参考文档: https://eprint.iacr.org/2023/323.pdf 中的Table 1
constant ROUND_CONSTANTS = [
    0x0000000000000000000000000000000000000000000000000000000000000001,
    0x0000000000000000000000000000000000000000000000000000000000000002,
    0x0000000000000000000000000000000000000000000000000000000000000003,
    0x0000000000000000000000000000000000000000000000000000000000000004,
    0x0000000000000000000000000000000000000000000000000000000000000005,
    0x0000000000000000000000000000000000000000000000000000000000000006,
    0x0000000000000000000000000000000000000000000000000000000000000007,
    0x0000000000000000000000000000000000000000000000000000000000000008,
    0x0000000000000000000000000000000000000000000000000000000000000009,
    0x000000000000000000000000000000000000000000000000000000000000000a,
    0x000000000000000000000000000000000000000000000000000000000000000b,
    0x000000000000000000000000000000000000000000000000000000000000000c,
    0x000000000000000000000000000000000000000000000000000000000000000d,
    0x000000000000000000000000000000000000000000000000000000000000000e,
    0x000000000000000000000000000000000000000000000000000000000000000f,
    0x0000000000000000000000000000000000000000000000000000000000000010,
    0x0000000000000000000000000000000000000000000000000000000000000011,
    0x0000000000000000000000000000000000000000000000000000000000000012,
    0x0000000000000000000000000000000000000000000000000000000000000013,
    0x0000000000000000000000000000000000000000000000000000000000000014,
    0x0000000000000000000000000000000000000000000000000000000000000015,
    0x0000000000000000000000000000000000000000000000000000000000000016,
    0x0000000000000000000000000000000000000000000000000000000000000017,
    0x0000000000000000000000000000000000000000000000000000000000000018,
    0x0000000000000000000000000000000000000000000000000000000000000019,
    0x000000000000000000000000000000000000000000000000000000000000001a,
    0x000000000000000000000000000000000000000000000000000000000000001b,
    0x000000000000000000000000000000000000000000000000000000000000001c,
    0x000000000000000000000000000000000000000000000000000000000000001d,
    0x000000000000000000000000000000000000000000000000000000000000001e,
    0x000000000000000000000000000000000000000000000000000000000000001f,
    0x0000000000000000000000000000000000000000000000000000000000000020,
];

// 线性混合层矩阵 - 参考Poseidon2规范
constant M = [
    [1, 1, 1],
    [1, 0, 0],
    [0, 1, 0]
];

// 轮数配置 (R_f, R_p) = (8, 4) 对于t=3
// 参考文档Table 1
constant FULL_ROUNDS = 8;    // 完整轮数
constant PARTIAL_ROUNDS = 4; // 部分轮数
constant HALF_FULL_ROUNDS = FULL_ROUNDS / 2;
constant TOTAL_ROUNDS = FULL_ROUNDS + PARTIAL_ROUNDS;

// 添加轮常量组件
template AddRoundConstants(stateSize, round) {
    signal input state[stateSize];
    signal output out[stateSize];
    
    for (var i = 0; i < stateSize; i++) {
        var c = ROUND_CONSTANTS[round * stateSize + i];
        out[i] <== (state[i] + c) % P;
    }
}

// 线性混合层组件
template MixLayer(stateSize) {
    signal input state[stateSize];
    signal output out[stateSize];
    
    for (var i = 0; i < stateSize; i++) {
        signal sum;
        sum <== 0;
        for (var j = 0; j < stateSize; j++) {
            sum <== (sum + M[i][j] * state[j]) % P;
        }
        out[i] <== sum;
    }
}

// 完整轮组件 - 所有元素都应用S盒
template FullRound(stateSize, round) {
    signal input state[stateSize];
    signal output out[stateSize];
    
    // 步骤1: 添加轮常量
    component arc = AddRoundConstants(stateSize, round);
    for (var i = 0; i < stateSize; i++) {
        arc.state[i] <== state[i];
    }
    
    // 步骤2: 应用S盒
    component sboxes[stateSize];
    for (var i = 0; i < stateSize; i++) {
        sboxes[i] = SBox(P);
        sboxes[i].in <== arc.out[i];
    }
    
    // 步骤3: 线性混合
    component mix = MixLayer(stateSize);
    for (var i = 0; i < stateSize; i++) {
        mix.state[i] <== sboxes[i].out;
    }
    
    // 输出结果
    for (var i = 0; i < stateSize; i++) {
        out[i] <== mix.out[i];
    }
}

// 部分轮组件 - 仅第一个元素应用S盒
template PartialRound(stateSize, round) {
    signal input state[stateSize];
    signal output out[stateSize];
    
    // 步骤1: 添加轮常量
    component arc = AddRoundConstants(stateSize, round);
    for (var i = 0; i < stateSize; i++) {
        arc.state[i] <== state[i];
    }
    
    // 步骤2: 仅对第一个元素应用S盒
    component sbox = SBox(P);
    sbox.in <== arc.out[0];
    
    signal afterSbox[stateSize];
    afterSbox[0] <== sbox.out;
    for (var i = 1; i < stateSize; i++) {
        afterSbox[i] <== arc.out[i];
    }
    
    // 步骤3: 线性混合
    component mix = MixLayer(stateSize);
    for (var i = 0; i < stateSize; i++) {
        mix.state[i] <== afterSbox[i];
    }
    
    // 输出结果
    for (var i = 0; i < stateSize; i++) {
        out[i] <== mix.out[i];
    }
}

// Poseidon2哈希函数主模板
template Poseidon2Hash() {
    // 输入: 2个隐私输入 (t=3, rate=2)
    signal private input inputs[2];
    // 输出: 哈希结果
    signal output hash;
    
    // 初始化状态: [0, input1, input2]
    signal state[3];
    state[0] <== 0;
    state[1] <== inputs[0] % P;
    state[2] <== inputs[1] % P;
    
    // 前半部分完整轮
    for (var r = 0; r < HALF_FULL_ROUNDS; r++) {
        component fr = FullRound(3, r);
        for (var i = 0; i < 3; i++) {
            fr.state[i] <== state[i];
        }
        for (var i = 0; i < 3; i++) {
            state[i] <== fr.out[i];
        }
    }
    
    // 部分轮
    for (var r = 0; r < PARTIAL_ROUNDS; r++) {
        component pr = PartialRound(3, HALF_FULL_ROUNDS + r);
        for (var i = 0; i < 3; i++) {
            pr.state[i] <== state[i];
        }
        for (var i = 0; i < 3; i++) {
            state[i] <== pr.out[i];
        }
    }
    
    // 后半部分完整轮
    for (var r = 0; r < HALF_FULL_ROUNDS; r++) {
        component fr = FullRound(3, HALF_FULL_ROUNDS + PARTIAL_ROUNDS + r);
        for (var i = 0; i < 3; i++) {
            fr.state[i] <== state[i];
        }
        for (var i = 0; i < 3; i++) {
            state[i] <== fr.out[i];
        }
    }
    
    // 输出状态的第一个元素作为哈希结果
    hash <== state[0];
}
