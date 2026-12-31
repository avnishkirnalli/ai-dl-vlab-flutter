/// Forward and backward values for the MA-6 computational graph:
/// u = w * x, z = u + b, e = z - y, L = e^2.
class Ma6GraphState {
  final double x;
  final double w;
  final double b;
  final double y;
  final double u;
  final double z;
  final double e;
  final double loss;

  // Backward gradients (dL / d*).
  final double dLdL;
  final double dLde;
  final double dLdz;
  final double dLdu;
  final double dLdb;
  final double dLdw;
  final double dLdx;

  const Ma6GraphState({
    required this.x,
    required this.w,
    required this.b,
    required this.y,
    required this.u,
    required this.z,
    required this.e,
    required this.loss,
    required this.dLdL,
    required this.dLde,
    required this.dLdz,
    required this.dLdu,
    required this.dLdb,
    required this.dLdw,
    required this.dLdx,
  });
}

/// Evaluates the exact MA-6 forward and backward pass matching
/// `AI-DL-Virtual-Lab/components/simulations/ma6/index.tsx`.
Ma6GraphState ma6Evaluate({
  required double x,
  required double w,
  required double b,
  required double y,
}) {
  final u = w * x;
  final z = u + b;
  final e = z - y;
  final loss = e * e;

  const dLdL = 1.0;
  final dLde = 2 * e;
  final dLdz = dLde * 1;
  final dLdu = dLdz * 1;
  final dLdb = dLdz * 1;
  final dLdw = dLdu * x;
  final dLdx = dLdu * w;

  return Ma6GraphState(
    x: x,
    w: w,
    b: b,
    y: y,
    u: u,
    z: z,
    e: e,
    loss: loss,
    dLdL: dLdL,
    dLde: dLde,
    dLdz: dLdz,
    dLdu: dLdu,
    dLdb: dLdb,
    dLdw: dLdw,
    dLdx: dLdx,
  );
}

/// Applies one gradient descent update to (w, b).
({double w, double b}) ma6GradientStep({
  required Ma6GraphState graph,
  required double learningRate,
}) {
  return (
    w: double.parse((graph.w - learningRate * graph.dLdw).toStringAsFixed(3)),
    b: double.parse((graph.b - learningRate * graph.dLdb).toStringAsFixed(3)),
  );
}
