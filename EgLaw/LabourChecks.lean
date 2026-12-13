import EgLaw.Labour

/-!
# Checks on the Labour Law
-/

namespace EgLaw.Labour

/-- On an insured wage of 10,000 pounds, the raise is at least 300 pounds. -/
example : minimumRaise 10000 = millimes 300 := by decide

/-- Six days of eight hours is exactly the weekly limit. -/
example : withinHours [8, 8, 8, 8, 8, 8, 0] = true := by decide

/-- Eight hours on all seven days breaks the weekly limit, though every day is within it. -/
theorem seven_full_days_too_many : withinHours [8, 8, 8, 8, 8, 8, 8] = false := by decide

/-- After the first full year, everyone gets at least 15 days of paid leave. -/
theorem at_least_15_days (w : Worker) : annualLeaveDays w ≥ 15 := by
  unfold annualLeaveDays
  dsimp only
  repeat' split
  all_goals omega

/-- Hazardous work always adds exactly 7 days. -/
theorem hazardous_adds_7 (w : Worker) :
    annualLeaveDays { w with hazardousWork := true } =
      annualLeaveDays { w with hazardousWork := false } + 7 := by
  simp [annualLeaveDays]

/-- Ten full years of service give at least 30 days. -/
theorem ten_years_30_days (w : Worker) (h : w.yearsOfService ≥ 10) : annualLeaveDays w ≥ 30 := by
  unfold annualLeaveDays
  dsimp only
  repeat' split
  all_goals omega

end EgLaw.Labour
