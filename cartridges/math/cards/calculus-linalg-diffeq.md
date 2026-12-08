# Calculus, analysis, linear algebra, differential equations: core results
For any concrete computation use pyrun + SymPy (integrate, limit, series, dsolve, Matrix) and confirm with math_check.

## Limits, continuity, derivatives
- Standard limits: sin x / x -> 1, tan x / x -> 1, (1 + 1/n)^n -> e, (e^x - 1)/x -> 1, ln(1+x)/x -> 1 (x -> 0).
- L'Hopital applies to 0/0 or inf/inf forms only. epsilon-delta: lim_{x->a} f = L iff for every e > 0 there is
  d > 0 with 0 < |x - a| < d => |f(x) - L| < e.
- Rules: product (uv)' = u'v + uv'; quotient (u/v)' = (u'v - uv')/v^2; chain (f(g))' = f'(g) g'.
- Mean value theorem: f(b) - f(a) = f'(c)(b - a) for some c in (a, b) (f continuous on [a,b], differentiable inside).

## Integration
- Substitution; by parts: integral u dv = uv - integral v du (int_0^pi x sin x dx = pi); partial fractions;
  trig substitution (sqrt(a^2 - x^2): x = a sin t). Fundamental theorem: d/dx int_a^x f = f(x).
- Improper integrals: int_1^inf x^(-p) dx converges iff p > 1; int_0^1 x^(-p) dx converges iff p < 1.

## Series
- Geometric: sum_{n>=0} r^n = 1/(1-r) for |r| < 1. p-series sum 1/n^p converges iff p > 1 (sum 1/n^2 = pi^2/6).
- Tests: nth-term (terms must -> 0), comparison / limit comparison, ratio (|a_{n+1}/a_n| -> L < 1 converges),
  root, integral test, alternating series test (decreasing terms -> 0 => converges).
- Taylor at 0: e^x = sum x^n/n!; sin x = x - x^3/3! + x^5/5! - ...; cos x = 1 - x^2/2! + x^4/4! - ...;
  ln(1+x) = x - x^2/2 + x^3/3 - ... (|x| <= 1, x != -1); 1/(1-x) = sum x^n (|x| < 1); (1+x)^a = sum C(a,n) x^n.
- Telescoping: sum 1/(n(n+2)) = (1/2) sum (1/n - 1/(n+2)) = 3/4.

## Multivariable and vector calculus
- Gradient points to steepest ascent; directional derivative D_u f = grad f . u (u unit).
- Critical points: grad f = 0; second-derivative test with D = f_xx f_yy - f_xy^2: D > 0 and f_xx > 0 minimum,
  D > 0 and f_xx < 0 maximum, D < 0 saddle, D = 0 inconclusive.
- Lagrange multipliers: extremes of f subject to g = c satisfy grad f = lambda grad g.
- Green: circulation of F around C = double integral of (Q_x - P_y). Stokes: line integral of F = flux of curl F.
  Divergence theorem: flux of F through a closed surface = triple integral of div F.

## Linear algebra
- For an n x n matrix A these are equivalent: invertible; det A != 0; rank n; Ax = 0 only for x = 0;
  0 is not an eigenvalue; columns are a basis.
- Rank-nullity: rank A + dim null A = number of columns.
- det(AB) = det A det B; det(A^T) = det A; det(cA) = c^n det A; a row swap flips the sign; triangular: product of
  the diagonal. Cofactor expansion along any row/column.
- Eigen: trace = sum of eigenvalues, det = product (with multiplicity). Diagonalizable iff n independent
  eigenvectors (always if n distinct eigenvalues). Real symmetric => real eigenvalues, orthogonal eigenvectors
  (spectral theorem). Cayley-Hamilton: A satisfies its characteristic polynomial (Axler LADR 8.29).
- Projection of b onto a: (a.b / a.a) a; least squares: solve A^T A x = A^T b. Gram-Schmidt orthonormalizes.

## Ordinary differential equations
- Separable: dy/dx = g(x) h(y) => integral dy/h(y) = integral g(x) dx (y' = -y/2, y(0) = 4 => y = 4 e^(-x/2)).
- First-order linear y' + p(x) y = q(x): integrating factor mu = e^(int p); (mu y)' = mu q.
- Second-order constant coefficients a y'' + b y' + c y = 0: roots of a r^2 + b r + c = 0:
  distinct real => c1 e^(r1 x) + c2 e^(r2 x); double r => (c1 + c2 x) e^(rx);
  complex alpha +- i beta => e^(alpha x)(c1 cos beta x + c2 sin beta x)  (r^2 + 2r + 5: -1 +- 2i).
- Non-homogeneous: general = homogeneous + particular (undetermined coefficients / variation of parameters).
- Laplace transforms: L{1} = 1/s, L{e^(at)} = 1/(s - a), L{t^n} = n!/s^(n+1), L{sin bt} = b/(s^2 + b^2),
  L{cos bt} = s/(s^2 + b^2), L{y'} = sY - y(0), L{y''} = s^2 Y - s y(0) - y'(0).
