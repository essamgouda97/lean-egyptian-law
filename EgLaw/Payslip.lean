import EgLaw.Money
import EgLaw.IncomeTax
import EgLaw.Labour
import EgLaw.SocialInsurance

/-!
# A month's pay, worked out from the checked rules

This file adds no rule of its own. It chains the rules of the other files together, the way
a payslip does: the pension contribution (Social Insurance Law, Article 19), then the income
tax on what is left (Income Tax Law, Articles 8 and 13), and the rights that depend on the
wage, years of service and age (Labour Law, Articles 12 and 124). The calculator on
mizanmasr.com/law/ is tested against these definitions.

The one figure here that is not in a law's text is the highest wage that social insurance
contributions are charged on. The National Organization for Social Insurance sets it each
year under the law and its executive regulations.
-/

namespace EgLaw.Payslip

open EgLaw

/-- The year Law 148 of 2019 took effect (1 January 2020). Contributions rise every seven
full years from then (Article 19). -/
def socialInsuranceStart : Nat := 2020

/-- The highest monthly wage that contributions are charged on, by year, in pounds: 16,700
from 1 January 2026, as announced by the National Organization for Social Insurance on
30 November 2025. A year after the last one listed uses the last one listed. -/
def contributionWageCaps : List (Nat × Nat) := [(2026, 16700)]

/-- The cap for a year: the latest listed year that is not after it, or else the first. -/
def contributionWageCap (year : Nat) : Nat :=
  match (contributionWageCaps.filter (·.1 ≤ year)).getLast? with
  | some (_, cap) => cap
  | none => (contributionWageCaps.head?.map (·.2)).getD 0

/-- The wage contributions are charged on: the monthly wage, up to the year's cap. -/
def insuredWage (year wage : Nat) : Nat := min wage (contributionWageCap year)

/-- Full years since the law took effect, for any day in `year`. -/
def yearsInForce (year : Nat) : Nat := year - socialInsuranceStart

/-- The worker's own monthly pension contribution, in millimes (Article 19, with its rises). -/
def workerContribution (year wage : Nat) : Nat :=
  insuredWage year wage * SocialInsurance.workerRateAfter (yearsInForce year)

/-- The employer's monthly pension contribution for this worker, in millimes. -/
def employerContribution (year wage : Nat) : Nat :=
  insuredWage year wage * SocialInsurance.employerRateAfter (yearsInForce year)

/-- A year's pay after the worker's contributions, in whole pounds, rounded down. The income
tax law rounds down to ten pounds anyway, so this rounding never changes the tax. -/
def yearlyPayAfterContributions (year wage : Nat) : Nat :=
  12 * (millimes wage - workerContribution year wage) / 1000

/-- A month's income tax, in millimes: a twelfth of the year's salary tax, rounded down. -/
def monthlyTax (year wage : Nat) : Nat :=
  IncomeTax.salaryTax (yearlyPayAfterContributions year wage) / 12

/-- What is left of a month's wage after the worker's contribution and the income tax, in
millimes. -/
def takeHome (year wage : Nat) : Nat :=
  millimes wage - workerContribution year wage - monthlyTax year wage

/-- The smallest yearly raise, in millimes: 3% of the insured wage (Labour Law, Article 12). -/
def minimumRaise (year wage : Nat) : Nat :=
  Labour.minimumRaise (insuredWage year wage)

/-- Days of paid leave a year, for a worker with no disability and no listed risky work
(Labour Law, Article 124). -/
def leaveDays (fullYears age : Nat) : Nat :=
  Labour.annualLeaveDays ⟨fullYears, age, false, false⟩

/-- Contributions are never charged on more than the year's cap. -/
theorem insured_wage_at_most_cap (year wage : Nat) : insuredWage year wage ≤ contributionWageCap year :=
  Nat.min_le_right _ _

/-- In 2026 the worker pays 9% and the employer 12% of the insured wage. -/
theorem rates_in_2026 : workerContribution 2026 10000 = 900000 ∧
    employerContribution 2026 10000 = 1200000 := by decide

/-- Take-home pay is never more than the wage. -/
theorem take_home_at_most_wage (year wage : Nat) : takeHome year wage ≤ millimes wage := by
  unfold takeHome; omega

end EgLaw.Payslip
