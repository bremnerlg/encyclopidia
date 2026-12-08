# Computing exact answers with SymPy / Z3 / NetworkX (every line ran with pyrun; outputs shown)
Program-aided maths: write a short script, run it with the pyrun tool, then check the final answer with math_check.
Start scripts with: `import sympy as sp` and `x, y, t, s, n, k = sp.symbols('x y t s n k')`.

## Algebra and equations
- `sp.solve(x**2 - 5*x + 6, x)` -> [2, 3];   systems: `sp.solve([x + y - 3, x - y - 1], [x, y])` -> {x: 2, y: 1}
- On an interval: `sp.solveset(sp.sin(x) - sp.Rational(1, 2), x, sp.Interval(0, 2*sp.pi))` -> {pi/6, 5*pi/6}
- Numeric root: `sp.nsolve(sp.cos(x) - x, x, 0.7)` -> 0.739085133215161
- `sp.factor(x**3 - 1)` -> (x - 1)*(x**2 + x + 1);  `sp.apart(1/(x**2 - 1))` partial fractions;
  `sp.simplify`, `sp.trigsimp`, `sp.expand`; `sp.nsimplify(0.333333333333)` -> 1/3; `sp.N(sp.pi, 30)`.
- Use `sp.Rational(1, 3)` (exact), not 1/3 (float).

## Calculus
- `sp.diff(x**3*sp.sin(x), x)` -> x**3*cos(x) + 3*x**2*sin(x)
- `sp.integrate(1/(1 + x**2), (x, 0, sp.oo))` -> pi/2 (omit limits for an antiderivative)
- `sp.limit(sp.sin(x)/x, x, 0)` -> 1;  `sp.series(sp.exp(x), x, 0, 4)` -> 1 + x + x**2/2 + x**3/6 + O(x**4)
- `sp.summation(1/k**2, (k, 1, sp.oo))` -> pi**2/6
- ODE: `f = sp.Function('f'); sp.dsolve(sp.Eq(f(x).diff(x, 2) + f(x), 0), f(x), ics={f(0): 0, f(x).diff(x).subs(x, 0): 1})`
  -> f(x) = sin(x)
- Recurrence: `a = sp.Function('a'); sp.rsolve(a(n) - a(n-1) - a(n-2), a(n), {a(0): 0, a(1): 1})` -> Binet formula
- Laplace: `sp.laplace_transform(sp.sin(2*t), t, s, noconds=True)` -> 2/(s**2 + 4);
  `sp.inverse_laplace_transform(1/(s + 1), s, t)` -> exp(-t)*Heaviside(t)

## Linear algebra
- `M = sp.Matrix([[2, 1], [1, 3]])`: `M.det()` -> 5, `M.inv()`, `M.eigenvals()` -> {5/2 - sqrt(5)/2: 1, 5/2 + sqrt(5)/2: 1},
  `M.eigenvects()`, `M.rank()`, `M.T`, `M.charpoly()`.
- `sp.Matrix([[1, 2, 3], [2, 4, 7]]).rref()` -> (Matrix([[1, 2, 0], [0, 0, 1]]), (0, 2)) (pivot columns 0 and 2)
- `sp.Matrix([[1, 2], [2, 4]]).nullspace()` -> [Matrix([-2, 1])]

## Number theory and combinatorics
- `sp.factorint(360)` -> {2: 3, 3: 2, 5: 1};  `sp.isprime(97)` -> True;  `sp.totient(36)` -> 12;  `sp.gcd`, `sp.lcm`
- Modular inverse: `pow(17, -1, 3120)` -> 2753;  fast power: `pow(3, 200, 50)` -> 1
  (3-argument pow needs Python ints: `pow(7, int(sp.totient(20)), 20)`, not a SymPy Integer exponent)
- CRT: `from sympy.ntheory.modular import crt; crt([3, 5, 7], [2, 3, 2])` -> (23, 105)  (x = 23 mod 105)
- Order / primitive root: `sp.n_order(2, 7)` -> 3;  `sp.primitive_root(7)` -> 3
- `sp.binomial(10, 3)` -> 120, `sp.factorial(6)` -> 720, `sp.subfactorial(4)` -> 9 (derangements),
  `sp.functions.combinatorial.numbers.stirling(5, 2)` -> 15, `sp.functions.combinatorial.numbers.partition(10)` -> 42

## Complex numbers, probability
- `sp.expand((1 + sp.I)**4)` -> -4;  `sp.Abs(3 + 4*sp.I)` -> 5;  `sp.arg(1 + sp.I)` -> pi/4
- `from sympy.stats import Normal, Binomial, P, E`: `P(Normal('X', 0, 1) > 1.96)` -> 0.024998;
  `B = Binomial('B', 10, sp.Rational(1, 2)); P(sp.Eq(B, 5))` -> 63/256, `E(B)` -> 5

## Graphs (NetworkX) and logic/search (Z3)
- `import networkx as nx`: shortest paths `nx.shortest_path_length(G, a, b, weight='weight')`, `nx.minimum_spanning_tree`,
  `nx.is_bipartite`, `nx.chromatic_number` is not built in (use Z3 or brute force).
- Spanning trees by Kirchhoff's theorem: `L = sp.Matrix(nx.laplacian_matrix(nx.complete_graph(4)).toarray()); L[1:, 1:].det()` -> 16
- Z3: `from z3 import Ints, Solver, sat; p, q = Ints('p q'); s = Solver(); s.add(p*q == 91, p > 1, q > 1, p < q); s.check(); s.model()` -> p = 7, q = 13

## Checking an answer
- Equality of two forms: math_check answer="3e^2" expected="3*exp(2)" -> EQUAL.
- Numerically test identities at random points before claiming them; for proofs, check small cases with a script.
