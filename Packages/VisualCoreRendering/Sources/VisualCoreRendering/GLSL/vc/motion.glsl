// vc/motion.glsl — VisualCore GLSL library: two motions of a vertex stage (feature R04-F05 T-R04F05-014; research D8;
// contracts/shaders.md §P4). The port of VertexMotion.Move and VertexMotion.Twist (VisualCoreShaderSource), term by
// term and with the same rest conditions: at rest the input itself is returned. The arguments come from a checked
// `Move` or `Twist`: unit axis, turn = (cosine, sine) from the CPU, growth 1e-3 … 1e3, rate within 1e3 of 0. Normals
// going in are unit vectors (a zero normal is undefined in vc_motionTwistNormal); `p` there is the unmoved position.
// Keep |rate * height| below 100. Apply a twist first and a move second. The inverses exist on the CPU only. GPU
// parity with the CPU twin is 2/255 per 8-bit channel. Cost: a few products per call; the twist adds one sine and one
// cosine, its normal one more square root. Deterministic on one GPU. No includes.
#ifndef VC_MOTION_GLSL
#define VC_MOTION_GLSL
// v turned about the unit axis; turn = (cosine, sine).
highp vec3 vc_motionTurned(highp vec3 v, highp vec3 axis, highp vec2 turn) {
    return v * turn.x + cross(axis, v) * turn.y + axis * (dot(axis, v) * (1.0 - turn.x));
}
highp vec3 vc_motionMove(highp vec3 p, highp vec3 centre, highp vec3 axis, highp vec2 turn, highp float growth,
                         highp vec3 shift) {
    if (turn == vec2(1.0, 0.0) && growth == 1.0 && shift == vec3(0.0)) { return p; }
    return centre + vc_motionTurned(p - centre, axis, turn) * growth + shift;
}
highp vec3 vc_motionMoveNormal(highp vec3 n, highp vec3 axis, highp vec2 turn) {
    if (turn == vec2(1.0, 0.0)) { return n; }
    return vc_motionTurned(n, axis, turn);
}
highp vec3 vc_motionTwist(highp vec3 p, highp vec3 centre, highp vec3 axis, highp float rate) {
    if (rate == 0.0) { return p; }
    highp vec3 q = p - centre;
    highp float angle = rate * dot(axis, q);
    return centre + vc_motionTurned(q, axis, vec2(cos(angle), sin(angle)));
}
highp vec3 vc_motionTwistNormal(highp vec3 n, highp vec3 p, highp vec3 centre, highp vec3 axis, highp float rate) {
    if (rate == 0.0) { return n; }
    highp vec3 q = p - centre;
    highp float angle = rate * dot(axis, q);
    highp vec3 u = cross(axis, q) * rate;
    highp vec3 m = n - axis * dot(u, n);
    return normalize(vc_motionTurned(m, axis, vec2(cos(angle), sin(angle))));
}
#endif
