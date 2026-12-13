/-!
# Money

Amounts of income are whole pounds. Amounts of tax are whole millimes: the Egyptian pound
has 1,000 millimes, and every rate in the law is a whole number of parts per thousand, so
every tax is a whole number of millimes and no rounding is ever needed. Lean can then check
the arithmetic exactly.
-/

namespace EgLaw

/-- Round an amount of pounds down to a multiple of `step` pounds. -/
def roundDown (step n : Nat) : Nat := n / step * step

/-- A rate written in parts per thousand, so 22.5% is `⟨225⟩`. -/
structure Rate where
  perThousand : Nat
  deriving DecidableEq, Repr

/-- `rate` of an amount of pounds, in millimes. -/
def Rate.of (rate : Rate) (pounds : Nat) : Nat :=
  pounds * rate.perThousand

/-- `millimes 5` is five pounds, written in millimes. -/
def millimes (pounds : Nat) : Nat := pounds * 1000

end EgLaw
