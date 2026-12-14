import EgLaw.Money

/-!
# Income Tax Law 91 of 2005: tax on a person's yearly income

Article 8, as replaced by Law 7 of 2024, sets the tax on a person's net yearly income.
Article 13 lets every employee take a personal exemption off their pay first.

The scale has seven bands. People with a larger income lose the lowest bands: past
600,000 pounds the tax-free band goes, and each step up loses one more band, until past
1,200,000 pounds everything up to 1,200,000 is taxed at 25%.
-/

namespace EgLaw.IncomeTax

open EgLaw

/-- One band of the scale: income up to `upTo` pounds (no limit when `none`) is taxed at
`rate`, counting from where the band before it ended. -/
structure Band where
  upTo : Option Nat
  rate : Rate
  deriving Repr

/-- Article 8: the full scale. -/
def scale : List Band :=
  [ ⟨some 40000, ⟨0⟩⟩,
    ⟨some 55000, ⟨100⟩⟩,
    ⟨some 70000, ⟨150⟩⟩,
    ⟨some 200000, ⟨200⟩⟩,
    ⟨some 400000, ⟨225⟩⟩,
    ⟨some 1200000, ⟨250⟩⟩,
    ⟨none, ⟨275⟩⟩ ]

/-- Article 8: how many of the lowest bands a person loses, by their net yearly income
in pounds. The first band they keep then starts from zero. -/
def bandsLost (income : Nat) : Nat :=
  if income ≤ 600000 then 0
  else if income ≤ 700000 then 1
  else if income ≤ 800000 then 2
  else if income ≤ 900000 then 3
  else if income ≤ 1200000 then 4
  else 5

/-- The tax, in millimes, on `income` pounds under a list of bands, where the first band
starts at `floor` pounds. Subtraction on whole numbers stops at zero, so a band that starts
above the income adds nothing. -/
def taxOnBands (income : Nat) : Nat → List Band → Nat
  | _, [] => 0
  | floor, band :: rest =>
    let top := match band.upTo with
      | some limit => min income limit
      | none => income
    band.rate.of (top - floor) +
      match band.upTo with
      | some limit => taxOnBands income limit rest
      | none => 0

/-- Article 8: the tax, in millimes, on a net yearly income in pounds. The income is first
rounded down to a multiple of ten pounds. -/
def tax (income : Nat) : Nat :=
  let income := roundDown 10 income
  taxOnBands income 0 (scale.drop (bandsLost income))

/-- Article 13: the yearly personal exemption for an employee, in pounds. -/
def personalExemption : Nat := 20000

/-- The yearly tax, in millimes, on a salary of `pay` pounds a year after social insurance,
once the personal exemption is taken off. -/
def salaryTax (pay : Nat) : Nat :=
  tax (pay - personalExemption)

end EgLaw.IncomeTax
