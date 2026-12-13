import EgLaw.Money

/-!
# Labour Law 14 of 2025: pay rises, hours, leave and notice

The law took effect on 1 September 2025.
-/

namespace EgLaw.Labour

open EgLaw

/-- Article 12: the yearly raise is at least 3% of the insured wage. -/
def minimumRaiseRate : Rate := ⟨30⟩

/-- Article 12: the smallest yearly raise, in millimes, on an insured wage in pounds. -/
def minimumRaise (insuredWage : Nat) : Nat :=
  minimumRaiseRate.of insuredWage

/-- Article 117: the most hours of actual work in a day. -/
def maxHoursPerDay : Nat := 8

/-- Article 117: the most hours of actual work in a week. -/
def maxHoursPerWeek : Nat := 48

/-- Article 117: whether a week of working hours, one number per day, keeps to both limits.
Meal and rest breaks are not counted. -/
def withinHours (week : List Nat) : Bool :=
  week.all (· ≤ maxHoursPerDay) && week.sum ≤ maxHoursPerWeek

/-- The facts Article 124 looks at. -/
structure Worker where
  yearsOfService : Nat
  age : Nat
  hasDisability : Bool
  hazardousWork : Bool
  deriving Repr

/-- Article 124: days of paid leave a year, after a full first year with the employer.
Public holidays and weekly rest days are not counted. -/
def annualLeaveDays (w : Worker) : Nat :=
  let days :=
    if w.hasDisability then 45
    else if w.yearsOfService ≥ 10 ∨ w.age > 50 then 30
    else if w.yearsOfService ≥ 1 then 21
    else 15
  days + if w.hazardousWork then 7 else 0

/-- Article 156: months of written notice to end a contract with no end date. -/
def noticeMonths : Nat := 3

end EgLaw.Labour
