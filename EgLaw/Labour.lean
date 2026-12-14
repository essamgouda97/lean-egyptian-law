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

/-- Article 12: a raise is due one year after hiring, or after the last raise was due. -/
def monthsBetweenRaises : Nat := 12

/-- Article 117: the most hours of actual work in a day. -/
def maxHoursPerDay : Nat := 8

/-- Article 117: the most hours of actual work in a week. -/
def maxHoursPerWeek : Nat := 48

/-- Article 117: whether a week of actual working hours, one number for each of its seven days,
keeps to both limits. Meal and rest breaks are not counted as working hours. -/
def withinHours (week : List Nat) : Bool :=
  week.length == 7 && week.all (· ≤ maxHoursPerDay) && week.sum ≤ maxHoursPerWeek

/-- The facts Article 124 looks at. `fullYears` counts complete years of service with one
employer or more, so it is 0 during the first year. `listedRiskyWork` is work that is
dangerous, harmful to health or in a remote area, as listed by a decision of the minister. -/
structure Worker where
  fullYears : Nat
  age : Nat
  disabilityOrDwarfism : Bool
  listedRiskyWork : Bool
  deriving Repr

/-- Article 124: days of paid leave in a year of service. Public holidays and weekly rest
days are not counted as leave days. Each case is a floor, so the largest one that applies
counts. -/
def annualLeaveDays (w : Worker) : Nat :=
  let days :=
    if w.disabilityOrDwarfism then 45
    else if w.fullYears ≥ 10 ∨ w.age > 50 then 30
    else if w.fullYears ≥ 1 then 21
    else 15
  days + if w.listedRiskyWork then 7 else 0

/-- Article 156: months of written notice needed to end a contract with no end date. -/
def noticeMonths : Nat := 3

/-- The two sides of a work contract. -/
inductive Side
  | employer
  | worker
  deriving Repr, DecidableEq

/-- Notice that one side gives the other before ending the contract. -/
structure Notice where
  givenBy : Side
  inWriting : Bool
  monthsBefore : Nat
  deriving Repr

/-- Article 156: either side may end a contract with no end date if it tells the other side
in writing three months before the end. Notice given earlier also meets this. The limits in
Article 165 are not written here yet. -/
def mayEndContract (openEnded : Bool) (notice : Notice) : Bool :=
  openEnded && notice.inWriting && notice.monthsBefore ≥ noticeMonths

end EgLaw.Labour
