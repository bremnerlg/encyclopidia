# Discrete mathematics, number theory, probability: core results (spot-checked with SymPy)
Compute concrete answers with pyrun (see the SymPy recipes card), then confirm with math_check.

## Proof techniques
- Direct; contrapositive (prove not-Q => not-P); contradiction; cases; construction / counterexample.
- Induction: base case(s) + step P(k) => P(k+1); strong induction assumes P(1..k). State the hypothesis explicitly.
- Pigeonhole: n items in k boxes => some box has at least ceil(n/k) items.
- Invariants / monovariants (a quantity that never changes / only decreases); extremal principle (take a
  smallest counterexample); double counting (count one set two ways); bijections.
- Well-ordering; infinite descent; for "for all" claims check small cases with a script first.

## Counting
- Permutations P(n,k) = n!/(n-k)!; combinations C(n,k) = n!/(k!(n-k)!); with repetition C(n+k-1, k).
- Arrangements of a multiset: n!/(n1! n2! ...). Inclusion-exclusion: |A u B| = |A| + |B| - |A n B| (and so on).
- Derangements D_n = n! sum_{i=0..n} (-1)^i / i! (D_4 = 9, D_6 = 265). Catalan C_n = C(2n,n)/(n+1): 1,1,2,5,14,42,132.
- Stirling numbers of the 2nd kind S(n,k) = ways to split n labelled items into k non-empty groups (S(5,2) = 15).
- Binomial theorem: (a+b)^n = sum C(n,k) a^k b^(n-k); sum_k C(n,k) = 2^n.

## Recurrences and algorithms
- Linear homogeneous recurrence: solve the characteristic equation; distinct roots r_i => a_n = sum c_i r_i^n;
  a double root r => (c1 + c2 n) r^n. Fit constants to the initial values (or use sp.rsolve).
- Master theorem for T(n) = a T(n/b) + f(n), with c = log_b(a): f = O(n^(c-e)) => Theta(n^c);
  f = Theta(n^c) => Theta(n^c log n); f = Omega(n^(c+e)) with regularity => Theta(f(n)).

## Graph theory
- Handshake lemma: sum of degrees = 2|E|. A tree on n vertices has n-1 edges; there are n^(n-2) labelled trees
  (Cayley), i.e. K_n has n^(n-2) spanning trees (K_4: 16). Kirchhoff: spanning trees = any cofactor of the Laplacian.
- Euler circuit iff connected and every degree is even (Euler path: exactly 0 or 2 odd vertices).
- Planar connected graph: V - E + F = 2, and E <= 3V - 6 (V >= 3). Bipartite iff no odd cycle.

## Number theory
- Division algorithm, gcd via Euclid; Bezout: gcd(a,b) = ax + by for some integers x, y.
- Fermat: a^(p-1) = 1 (mod p) for prime p not dividing a. Euler: a^phi(n) = 1 (mod n) when gcd(a,n) = 1.
- phi is multiplicative; phi(p^k) = p^k - p^(k-1) (phi(81) = 54). Wilson: (p-1)! = -1 (mod p).
- The order of a modulo n divides phi(n). (Z/nZ)* is cyclic iff n = 1, 2, 4, p^k or 2p^k (odd prime p).
- Chinese remainder theorem: pairwise coprime moduli => unique solution modulo their product.

## Abstract algebra basics
- Lagrange: the order of a subgroup (and of any element) divides |G|. Groups of prime order are cyclic.
- Homomorphism kernel is a normal subgroup; first isomorphism theorem G/ker f = im f.
- A ring/field: Z/nZ is a field iff n is prime.

## Probability
- P(A u B) = P(A) + P(B) - P(A n B); conditional P(A|B) = P(A n B)/P(B); Bayes P(A|B) = P(B|A)P(A)/P(B).
- Expectation is linear (always); Var(X) = E[X^2] - E[X]^2; independent X, Y: Var(X+Y) = Var X + Var Y.
- Binomial(n,p): mean np, variance np(1-p). Poisson(lambda): mean = variance = lambda.
  Geometric (trials until first success): mean 1/p. Uniform(a,b): mean (a+b)/2, variance (b-a)^2/12.
- Normal: about 68 / 95 / 99.7 % within 1 / 2 / 3 standard deviations; P(Z > 1.96) = 0.025.
- Markov: P(X >= a) <= E[X]/a (X >= 0). Chebyshev: P(|X - mu| >= k sigma) <= 1/k^2.
