// S盒实现，用于Poseidon2哈希算法
// 实现S(x) = x^5 mod p，其中p是有限域的素数

template SBox(p) {
    signal input in;
    signal output out;
    
    // 分步计算x^5 = x * x * x * x * x
    signal x2;  // x^2
    signal x3;  // x^3 = x^2 * x
    signal x4;  // x^4 = x^3 * x
    signal x5;  // x^5 = x^4 * x
    
    x2 <== in * in;
    x3 <== x2 * in;
    x4 <== x3 * in;
    x5 <== x4 * in;
    
    // 确保结果在有限域内
    out <== x5 % p;
    out === out % p;
}

// 恒等S盒，用于特定轮次
template IdentitySBox() {
    signal input in;
    signal output out;
    
    out <== in;
    out === in;
}
