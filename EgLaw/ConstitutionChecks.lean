import EgLaw.Constitution
import EgLaw.IncomeTaxChecks

/-!
# Checks on the Constitution, and on the income tax against it
-/

namespace EgLaw.Constitution

/-- The four spending floors add up to at least 10% of national income. -/
theorem floors_add_up_to_10_percent : totalSpendingFloor = 10 := by decide

/-- Article 38 asks for several bands: the income tax scale has seven, and each band's rate
is higher than the one before it. -/
theorem income_tax_has_rising_bands :
    IncomeTax.scale.length = 7 ∧
      (IncomeTax.scale.map (·.rate.perThousand)) = [0, 100, 150, 200, 225, 250, 275] := by
  decide

/-- Article 38 asks for tax that rises with what people can pay: under the income tax law,
more income never means less tax. (This is weaker than the share taken always rising.) -/
theorem income_tax_never_falls {a b : Nat} (h : a ≤ b) : IncomeTax.tax a ≤ IncomeTax.tax b :=
  IncomeTax.tax_never_falls h

end EgLaw.Constitution
