import EgLaw.Labour

/-!
# Checks on the Labour Law
-/

namespace EgLaw.Labour

/-- The smallest raise is exactly 3% of the insured wage, for every wage. -/
theorem raise_is_3_percent (wage : Nat) : minimumRaise wage * 100 = millimes wage * 3 := by
  simp only [minimumRaise, minimumRaiseRate, Rate.of, millimes]; omega

/-- On an insured wage of 10,000 pounds, the raise is at least 300 pounds. -/
example : minimumRaise 10000 = millimes 300 := by decide

/-- Six days of eight hours is exactly the weekly limit. -/
example : withinHours [8, 8, 8, 8, 8, 8, 0] = true := by decide

/-- A week must have seven days. -/
example : withinHours [8, 8, 8, 8, 8, 8] = false := by decide

/-- Eight hours on all seven days breaks the weekly limit, though every day is within it. -/
theorem seven_full_days_too_many : withinHours [8, 8, 8, 8, 8, 8, 8] = false := by decide

/-- Everyone with a year's leave gets at least 15 days. -/
theorem at_least_15_days (w : Worker) : annualLeaveDays w ≥ 15 := by
  unfold annualLeaveDays
  dsimp only
  repeat' split
  all_goals omega

/-- Listed dangerous, unhealthy or remote work always adds exactly 7 days. -/
theorem hazardous_adds_7 (w : Worker) :
    annualLeaveDays { w with listedRiskyWork := true } =
      annualLeaveDays { w with listedRiskyWork := false } + 7 := by
  simp [annualLeaveDays]

/-- Ten full years of service give at least 30 days. -/
theorem ten_years_30_days (w : Worker) (h : w.fullYears ≥ 10) : annualLeaveDays w ≥ 30 := by
  unfold annualLeaveDays
  dsimp only
  repeat' split
  all_goals omega

end EgLaw.Labour

namespace EgLaw.Labour

/-- Either side may end a contract with no end date with three months' written notice. -/
theorem either_side_three_months (side : Side) :
    mayEndContract true ⟨side, true, 3⟩ = true := by
  cases side <;> decide

/-- Two months is not enough, spoken notice is not enough, and a contract with an end date is
not ended this way. -/
theorem notice_must_be_written_and_three_months (side : Side) :
    mayEndContract true ⟨side, true, 2⟩ = false ∧ mayEndContract true ⟨side, false, 3⟩ = false ∧
      mayEndContract false ⟨side, true, 3⟩ = false := by
  cases side <;> decide

end EgLaw.Labour
