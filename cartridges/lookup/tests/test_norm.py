"""Answer comparison must be right before the jury can be trusted: python -m tests.test_norm (from the lookup directory)."""
from lk import norm

CASES = [("1,642 m (5,387 ft)", "1,642 metres", True), ("1,642 m", "744.4 m", False), ("1642 m", "5,387 ft", True), ("−196 °C", "77 K", True),
         ("77.355 K (−195.795 °C)", "-196 °C", True), ("26 April 1986", "1986", True), ("26 April 1986", "14 June 1987", False),
         ("Marie Curie", "Marie Skłodowska-Curie", True), ("Curie", "Lovelace", None), ("about 2.65 million barns", "2,650,000 barns", True),
         ("299792458 m/s", "299,792,458 metres per second", True), ("299792458 m/s", "289792458 m/s", False), ("scurvy", "rickets", None),
         ("Uralic language family", "Uralic", True), ("400 KiB", "384 KiB", False), ("10,935 ± 6 meters", "10,994 m", True),
         ("Ouagadougou", "Bobo-Dioulasso", None), ("3.3 V", "5 V", False), ("20 mA", "0.02 A", True), ("40 mA", "12 mA", False), ("1903", "1911", False),
         ("1 MW", "1000 kW", True), ("5 mΩ", "5 MΩ", False), ("2 MV", "2000 kV", True)]


def check():
    bad = [(a, b, norm.same(a, b), w) for a, b, w in CASES if norm.same(a, b) != w]
    assert norm.quantities("Max. depth: 1,642 m (5,387 ft); 9.22×10^−6")[:2] == [(1642.0, "m", 4), (5387.0, "ft", 4)]
    assert norm.untraceable("Lake Baikal is 1,642 m deep, per Smith", ["Max. depth: 1,642 m", "Lake Baikal"]) == ["Smith"]
    return bad


def test_norm():
    bad = check()
    assert not bad, bad


def main():
    bad = check()
    for a, b, got, want in bad: print(f"FAIL same({a!r}, {b!r}) = {got}, expected {want}")
    print(f"{len(CASES) - len(bad)}/{len(CASES)} comparisons right")
    raise SystemExit(1 if bad else 0)


if __name__ == "__main__":
    main()
